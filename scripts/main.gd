## Scène principale : carte, état de la partie (or, vies, vagues),
## construction des tours et gestion des ennemis.
extends Node2D

signal state_changed

const GameData := preload("res://scripts/game_data.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const EffectScript := preload("res://scripts/effect.gd")
const HudScript := preload("res://scripts/hud.gd")

const TILE := GameData.TILE
const COLS := 26
const ROWS := 18

## Affiche l'écran titre au lancement (désactivé par les tests automatiques).
var show_intro := true

var gold: int = GameData.START_GOLD
var lives: int = GameData.START_LIVES
var wave_index := 0 ## Nombre de vagues déjà lancées.
var wave_running := false
var game_over := false
var victory := false

var path_points := PackedVector2Array()
var path_tiles := {}
var blocked := {}
var decor: Array = []
var towers := {}
var enemies: Array = []

var build_kind := ""
var selected_tower = null
var hover_tile := Vector2i(-100, -100)

var _spawn_queue: Array = []
var _wave_time := 0.0
var _tower_layer: Node2D
var _enemy_layer: Node2D
var _fx_layer: Node2D
var hud


func _ready() -> void:
	_build_path()
	_place_decor()
	_tower_layer = Node2D.new()
	_enemy_layer = Node2D.new()
	_fx_layer = Node2D.new()
	add_child(_tower_layer)
	add_child(_enemy_layer)
	add_child(_fx_layer)
	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	state_changed.emit()


# --- Carte -----------------------------------------------------------------

func _build_path() -> void:
	var pts: Array = GameData.PATH_TILES
	for i in pts.size():
		path_points.append(tile_center(pts[i]))
		if i == 0:
			continue
		var a: Vector2i = pts[i - 1]
		var b: Vector2i = pts[i]
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var t := a
		while true:
			path_tiles[t] = true
			if t == b:
				break
			t += step
	var c: Rect2i = GameData.CASTLE_RECT
	for x in range(c.position.x, c.end.x):
		for y in range(c.position.y, c.end.y):
			blocked[Vector2i(x, y)] = true


func _place_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	var tries := 0
	while decor.size() < 22 and tries < 400:
		tries += 1
		var t := Vector2i(rng.randi_range(0, COLS - 1), rng.randi_range(0, ROWS - 1))
		if blocked.has(t) or _near_path(t):
			continue
		blocked[t] = true
		decor.append({"tile": t, "rock": rng.randf() < 0.3, "size": rng.randf_range(0.8, 1.15)})


func _near_path(t: Vector2i) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if path_tiles.has(t + Vector2i(dx, dy)):
				return true
	return false


func tile_at(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))


func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + TILE / 2.0, t.y * TILE + TILE / 2.0)


func in_map(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < COLS and t.y < ROWS


func can_build(t: Vector2i) -> bool:
	return in_map(t) and not path_tiles.has(t) and not blocked.has(t) and not towers.has(t)


# --- Tours -------------------------------------------------------------------

func select_build(kind: String) -> void:
	if game_over:
		return
	build_kind = "" if build_kind == kind else kind
	_set_selected(null)
	state_changed.emit()
	queue_redraw()


func cancel_actions() -> void:
	build_kind = ""
	_set_selected(null)
	state_changed.emit()
	queue_redraw()


func try_build(t: Vector2i, kind: String) -> bool:
	var cost: int = GameData.TOWERS[kind]["cost"]
	if not can_build(t):
		hud.flash("Impossible de construire ici.")
		return false
	if gold < cost:
		hud.flash("Pas assez d'or.")
		return false
	gold -= cost
	var tw = TowerScript.new()
	tw.setup(kind, self, t)
	tw.position = tile_center(t)
	_tower_layer.add_child(tw)
	towers[t] = tw
	state_changed.emit()
	return true


func _set_selected(tw) -> void:
	if is_instance_valid(selected_tower):
		selected_tower.set_selected(false)
	selected_tower = tw
	if tw != null:
		tw.set_selected(true)


func select_tower(tw) -> void:
	build_kind = ""
	_set_selected(tw)
	state_changed.emit()
	queue_redraw()


func upgrade_selected() -> void:
	var tw = selected_tower
	if game_over or not is_instance_valid(tw) or not tw.can_upgrade():
		return
	var cost: int = tw.upgrade_cost()
	if gold < cost:
		hud.flash("Pas assez d'or.")
		return
	gold -= cost
	tw.upgrade(cost)
	state_changed.emit()


func sell_selected() -> void:
	var tw = selected_tower
	if game_over or not is_instance_valid(tw):
		return
	gold += tw.sell_value()
	towers.erase(tw.tile)
	_set_selected(null)
	tw.queue_free()
	state_changed.emit()


# --- Vagues ------------------------------------------------------------------

func total_waves() -> int:
	return GameData.WAVES.size()


func can_start_wave() -> bool:
	return not wave_running and not game_over and wave_index < total_waves()


func start_next_wave() -> void:
	if not can_start_wave():
		return
	_spawn_queue.clear()
	for group in GameData.WAVES[wave_index]:
		for i in int(group["count"]):
			_spawn_queue.append({"time": group["delay"] + i * group["interval"], "type": group["type"]})
	_spawn_queue.sort_custom(func(a, b): return a["time"] < b["time"])
	_wave_time = 0.0
	wave_index += 1
	wave_running = true
	hud.flash("Vague %d en approche !" % wave_index)
	state_changed.emit()


func _process(delta: float) -> void:
	var t := tile_at(get_global_mouse_position())
	if t != hover_tile:
		hover_tile = t
		queue_redraw()
	if not wave_running:
		return
	_wave_time += delta
	while not _spawn_queue.is_empty() and _spawn_queue[0]["time"] <= _wave_time:
		_spawn_enemy(_spawn_queue.pop_front()["type"])
	if _spawn_queue.is_empty() and enemies.is_empty():
		_end_wave()


func _spawn_enemy(kind: String) -> void:
	var e = EnemyScript.new()
	var hp_mult := 1.0 + GameData.HP_GROWTH_PER_WAVE * (wave_index - 1)
	e.setup(kind, hp_mult, path_points)
	e.died.connect(_on_enemy_died)
	e.reached_end.connect(_on_enemy_escaped)
	_enemy_layer.add_child(e)
	enemies.append(e)


func _end_wave() -> void:
	wave_running = false
	if wave_index >= total_waves():
		_finish(true)
		return
	var bonus := 20 + 5 * wave_index
	gold += bonus
	hud.flash("Vague %d repoussée ! +%d or" % [wave_index, bonus])
	state_changed.emit()


func _on_enemy_died(e) -> void:
	enemies.erase(e)
	gold += e.reward
	spawn_effect("coin", e.position, e.reward)
	state_changed.emit()


func _on_enemy_escaped(e) -> void:
	enemies.erase(e)
	if game_over:
		return
	lives = max(0, lives - e.lives_cost)
	hud.flash("Le château est touché ! -%d" % e.lives_cost)
	state_changed.emit()
	if lives <= 0:
		_finish(false)


func _finish(won: bool) -> void:
	game_over = true
	victory = won
	wave_running = false
	build_kind = ""
	_set_selected(null)
	Engine.time_scale = 1.0
	get_tree().paused = true
	hud.show_end(won)
	state_changed.emit()


func restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


# --- Ciblage et projectiles ------------------------------------------------

func enemies_in_range(pos: Vector2, radius: float) -> Array:
	var out: Array = []
	var r2 := radius * radius
	for e in enemies:
		if is_instance_valid(e) and e.alive and e.position.distance_squared_to(pos) <= r2:
			out.append(e)
	return out


## Renvoie l'ennemi le plus avancé sur le chemin à portée, ou null.
func first_enemy_in_range(pos: Vector2, radius: float):
	var best = null
	for e in enemies_in_range(pos, radius):
		if best == null or e.progress > best.progress:
			best = e
	return best


func spawn_projectile(kind: String, from: Vector2, target, damage: float, pierce: float, splash: float) -> void:
	var p = ProjectileScript.new()
	p.setup(kind, self, from, target, damage, pierce, splash)
	_fx_layer.add_child(p)


func spawn_effect(kind: String, pos: Vector2, value := 0) -> void:
	var fx = EffectScript.new()
	fx.kind = kind
	fx.value = value
	fx.position = pos
	_fx_layer.add_child(fx)


# --- Entrées -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if event is InputEventMouseButton and event.pressed:
		var t := tile_at(get_global_mouse_position())
		if event.button_index == MOUSE_BUTTON_LEFT:
			if not in_map(t):
				return
			if build_kind != "":
				# Maj enfoncée : on garde le mode construction pour poser plusieurs tours.
				if try_build(t, build_kind) and not event.shift_pressed:
					build_kind = ""
			elif towers.has(t):
				_set_selected(towers[t])
			else:
				_set_selected(null)
			state_changed.emit()
			queue_redraw()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_actions()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				select_build("archer")
			KEY_2:
				select_build("catapult")
			KEY_3:
				select_build("pikemen")
			KEY_ESCAPE:
				cancel_actions()
			KEY_SPACE:
				start_next_wave()
			KEY_U:
				upgrade_selected()
			KEY_DELETE, KEY_BACKSPACE:
				sell_selected()


# --- Dessin de la carte ----------------------------------------------------

func _draw() -> void:
	# Herbe en damier léger.
	for x in COLS:
		for y in ROWS:
			var shade := 0.02 * float((x * 7 + y * 13) % 3)
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), Color(0.30 + shade, 0.45 + shade, 0.22))
	# Chemin de terre : bordure sombre puis surface claire, case par case.
	for t in path_tiles:
		draw_rect(Rect2(t * TILE, Vector2(TILE, TILE)).grow(2), Color(0.36, 0.26, 0.16))
	for t in path_tiles:
		draw_rect(Rect2(t * TILE, Vector2(TILE, TILE)), Color(0.62, 0.48, 0.30))
	# Quelques cailloux sur le chemin pour casser l'aspect uniforme.
	for t in path_tiles:
		var h := absi(t.x * 31 + t.y * 17)
		draw_circle(tile_center(t) + Vector2(h % 13 - 6, h % 11 - 5), 2.0, Color(0.52, 0.40, 0.25))
	# Décor : arbres et rochers.
	for d in decor:
		var c := tile_center(d["tile"])
		var s: float = d["size"]
		if d["rock"]:
			draw_circle(c + Vector2(2, 3), 12 * s, Color(0, 0, 0, 0.2))
			draw_circle(c, 12 * s, Color(0.45, 0.45, 0.42))
			draw_circle(c + Vector2(-3, -3), 6 * s, Color(0.58, 0.58, 0.55))
		else:
			draw_circle(c + Vector2(3, 4), 15 * s, Color(0, 0, 0, 0.2))
			draw_circle(c, 15 * s, Color(0.13, 0.32, 0.14))
			draw_circle(c + Vector2(-4, -4), 9 * s, Color(0.18, 0.42, 0.18))
	_draw_castle()
	# Aperçu de construction.
	if build_kind != "" and in_map(hover_tile):
		var ok := can_build(hover_tile) and gold >= int(GameData.TOWERS[build_kind]["cost"])
		var col := Color(0.3, 1.0, 0.3, 0.35) if ok else Color(1.0, 0.2, 0.2, 0.35)
		draw_rect(Rect2(hover_tile * TILE, Vector2(TILE, TILE)), col)
		var r: float = GameData.TOWERS[build_kind]["levels"][0]["range"]
		draw_circle(tile_center(hover_tile), r, Color(1, 1, 1, 0.08))
		draw_arc(tile_center(hover_tile), r, 0, TAU, 64, Color(1, 1, 1, 0.5), 1.5)


func _draw_castle() -> void:
	var c: Rect2i = GameData.CASTLE_RECT
	var r := Rect2(c.position * TILE, c.size * TILE).grow(-4)
	var stone := Color(0.55, 0.53, 0.50)
	var dark := Color(0.38, 0.36, 0.34)
	draw_rect(r, stone)
	draw_rect(r, dark, false, 3.0)
	# Créneaux.
	var n := 5
	var w := r.size.x / (n * 2 - 1)
	for i in n:
		draw_rect(Rect2(r.position.x + i * 2 * w, r.position.y - 8, w, 10), stone)
	# Tours d'angle.
	for corner in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		draw_circle(corner, 12, dark)
		draw_circle(corner, 9, stone)
	# Porte et drapeau.
	var gate_c := tile_center(GameData.PATH_TILES[-1])
	draw_rect(Rect2(r.position.x - 2, gate_c.y - 14, 14, 28), Color(0.30, 0.20, 0.12))
	var mid := Vector2(r.get_center().x, r.position.y + 30)
	draw_line(mid, mid + Vector2(0, -48), Color(0.25, 0.2, 0.15), 3)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -48), mid + Vector2(22, -40), mid + Vector2(0, -32)]), Color(0.15, 0.3, 0.75))
