## Scène principale : carte vue de dessus, état de la partie (or, vies, vagues),
## construction des tours et gestion des ennemis.
##
## La logique du jeu travaille en « coordonnées monde » (une case = TILE unités).
## to_screen() convertit vers l'écran, où une case mesure CELL pixels.
extends Node2D

signal state_changed

const GameData := preload("res://scripts/game_data.gd")
const Sprites := preload("res://scripts/sprites.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const EffectScript := preload("res://scripts/effect.gd")
const DecorScript := preload("res://scripts/decor.gd")
const HudScript := preload("res://scripts/hud.gd")

const TILE := GameData.TILE
const COLS := 16
const ROWS := 11
## Taille d'une case à l'écran, en pixels.
const CELL := 64.0
const ZOOM := CELL / TILE
## Position à l'écran du coin supérieur gauche de la carte.
const ORIGIN := Vector2(8, 8)

## Tuile de route selon ses connexions (N, E, S, O).
const ROAD_TILES := {
	"NS": "tile_03", "EW": "tile_04", "NESW": "tile_05", "ESW": "tile_06", "NEW": "tile_07",
	"ES": "tile_17", "SW": "tile_18", "W": "tile_19", "NSW": "tile_20", "NES": "tile_21",
	"NE": "tile_31", "NW": "tile_32", "E": "tile_33", "N": "tile_34", "S": "tile_35",
}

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
## Tuile de sol choisie pour chaque case (herbe, route, forêt, eau…).
var ground := {}
var towers := {}
var enemies: Array = []

var build_kind := ""
var selected_tower = null
var hover_tile := Vector2i(-100, -100)

var _spawn_queue: Array = []
var _wave_time := 0.0
var _objects: Node2D
var _fx_layer: Node2D
var hud


func _ready() -> void:
	_objects = Node2D.new()
	_objects.y_sort_enabled = true
	_fx_layer = Node2D.new()
	add_child(_objects)
	add_child(_fx_layer)
	_build_path()
	_place_decor()
	_build_castle()
	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	state_changed.emit()


# --- Projection monde -> écran ------------------------------------------

func to_screen(w: Vector2) -> Vector2:
	return ORIGIN + w * ZOOM


func to_world(sc: Vector2) -> Vector2:
	return (sc - ORIGIN) / ZOOM


## Rayon à l'écran d'un cercle de rayon r dans le monde.
func screen_radius(r: float) -> float:
	return r * ZOOM


func tile_at(world: Vector2) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.y / TILE))


func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + TILE / 2.0, t.y * TILE + TILE / 2.0)


func tile_screen(t: Vector2i) -> Vector2:
	return to_screen(tile_center(t))


func in_map(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < COLS and t.y < ROWS


func can_build(t: Vector2i) -> bool:
	return in_map(t) and not path_tiles.has(t) and not blocked.has(t) and not towers.has(t)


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


func _add_decor(pos: Vector2, sprite: String, scale := Sprites.BASE_SCALE, spin := "") -> void:
	var d = DecorScript.new()
	d.sprite = sprite
	d.sprite_scale = scale
	d.spin_sprite = spin
	d.position = pos
	_objects.add_child(d)


func _build_castle() -> void:
	var c: Rect2i = GameData.CASTLE_RECT
	var center := to_screen(Vector2(c.position) * TILE + Vector2(c.size) * TILE / 2.0)
	_add_decor(center, "str_06", 1.0)


func _near_path(t: Vector2i, dist := 1) -> bool:
	for dx in range(-dist, dist + 1):
		for dy in range(-dist, dist + 1):
			if path_tiles.has(t + Vector2i(dx, dy)):
				return true
	return false


func _road_tile(t: Vector2i) -> String:
	var mask := ""
	for d in [["N", Vector2i(0, -1)], ["E", Vector2i(1, 0)], ["S", Vector2i(0, 1)], ["W", Vector2i(-1, 0)]]:
		if path_tiles.has(t + d[1]):
			mask += d[0]
	return ROAD_TILES.get(mask, "tile_05")


func _place_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	var houses := ["str_16", "str_17", "str_18", "str_20", "str_21", "str_09", "str_10", "str_04", "str_11", "str_03"]
	var trees := ["env_01", "env_02", "env_03", "env_04"]
	var rocks := ["env_07", "env_08", "env_09", "env_14", "env_15", "env_16", "env_13", "env_20", "env_05", "env_06"]
	var house_i := 0
	for x in COLS:
		for y in ROWS:
			var t := Vector2i(x, y)
			ground[t] = "tile_57" if (x * 7 + y * 3) % 5 else "tile_58"
			if path_tiles.has(t):
				ground[t] = _road_tile(t)
				continue
			if blocked.has(t) or _near_path(t):
				continue
			var c := tile_screen(t)
			var r := rng.randf()
			if x >= 10 and y <= 1:
				# Village au nord-est : maisons, moulin, marché.
				blocked[t] = true
				if t == Vector2i(12, 0):
					_add_decor(c, "str_19")
					_add_decor(c + Vector2(0, 1), "str_14", 0.5, "spin")
				elif t == Vector2i(14, 1):
					_add_decor(c, "str_07")
				elif t == Vector2i(15, 1):
					_add_decor(c, "str_12")
				else:
					_add_decor(c, houses[house_i % houses.size()])
					house_i += 1
			elif (x <= 1 and y >= 4) or (x >= 13 and y >= 7):
				# Forêts.
				if r < 0.8:
					blocked[t] = true
					ground[t] = "tile_%d" % [41 + rng.randi() % 8]
			elif y == 10 or x == 15:
				if r < 0.45:
					blocked[t] = true
					ground[t] = "tile_%d" % [49 + rng.randi() % 4]
			elif r < 0.24:
				blocked[t] = true
				var pool: Array = trees if r < 0.12 else rocks
				_add_decor(c, pool[rng.randi() % pool.size()])
	# Tentes de campement près de l'arrivée des ennemis.
	for t in [Vector2i(0, 0)]:
		if not path_tiles.has(t):
			blocked[t] = true
			_add_decor(tile_screen(t), "str_23")
	if not blocked.has(Vector2i(0, 4)):
		blocked[Vector2i(0, 4)] = true
		_add_decor(tile_screen(Vector2i(0, 4)), "env_21", 0.5, "flicker")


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
	_objects.add_child(tw)
	towers[t] = tw
	state_changed.emit()
	queue_redraw()
	return true


func _set_selected(tw) -> void:
	selected_tower = tw
	queue_redraw()


func select_tower(tw) -> void:
	build_kind = ""
	_set_selected(tw)
	state_changed.emit()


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
	queue_redraw()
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
	var t := tile_at(to_world(get_global_mouse_position()))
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
	e.setup(kind, hp_mult, path_points, self)
	e.died.connect(_on_enemy_died)
	e.reached_end.connect(_on_enemy_escaped)
	_objects.add_child(e)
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
	spawn_effect("coin", e.wpos, e.reward)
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
		if is_instance_valid(e) and e.alive and e.wpos.distance_squared_to(pos) <= r2:
			out.append(e)
	return out


## Renvoie l'ennemi le plus avancé sur le chemin à portée, ou null.
func first_enemy_in_range(pos: Vector2, radius: float):
	var best = null
	for e in enemies_in_range(pos, radius):
		if best == null or e.progress > best.progress:
			best = e
	return best


func spawn_projectile(kind: String, from: Vector2, from_height: float, target, damage: float, pierce: float, splash: float) -> void:
	var p = ProjectileScript.new()
	p.setup(kind, self, from, from_height, target, damage, pierce, splash)
	_fx_layer.add_child(p)


func spawn_effect(kind: String, world_pos: Vector2, value := 0) -> void:
	var fx = EffectScript.new()
	fx.kind = kind
	fx.value = value
	fx.main = self
	fx.position = to_screen(world_pos)
	_fx_layer.add_child(fx)


# --- Entrées -----------------------------------------------------------------

func _tile_under_mouse() -> Vector2i:
	return tile_at(to_world(get_global_mouse_position()))


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if build_kind != "":
				var t := tile_at(to_world(get_global_mouse_position()))
				if not in_map(t):
					return
				# Maj enfoncée : on garde le mode construction pour poser plusieurs tours.
				if try_build(t, build_kind) and not event.shift_pressed:
					build_kind = ""
			else:
				var t := _tile_under_mouse()
				_set_selected(towers.get(t))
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


# --- Dessin du sol ---------------------------------------------------------

func _tile_rect(t: Vector2i) -> Rect2:
	return Rect2(to_screen(Vector2(t) * TILE), Vector2(CELL, CELL))


func _draw() -> void:
	draw_rect(Rect2(ORIGIN - Vector2(4, 4), Vector2(COLS, ROWS) * CELL + Vector2(8, 8)), Color(0.2, 0.32, 0.18))
	for t in ground:
		Sprites.draw(self, ground[t], tile_screen(t))
	# Aperçu de construction.
	if build_kind != "" and in_map(hover_tile):
		var ok := can_build(hover_tile) and gold >= int(GameData.TOWERS[build_kind]["cost"])
		var col := Color(0.3, 1.0, 0.3, 0.35) if ok else Color(1.0, 0.2, 0.2, 0.35)
		draw_rect(_tile_rect(hover_tile), col)
		_draw_range(tile_screen(hover_tile), GameData.TOWERS[build_kind]["levels"][0]["range"], Color(1, 1, 1))
	elif in_map(hover_tile) and not game_over:
		draw_rect(_tile_rect(hover_tile).grow(-1), Color(1, 1, 1, 0.35), false, 2.0)
	if is_instance_valid(selected_tower):
		draw_rect(_tile_rect(selected_tower.tile), Color(1, 0.9, 0.4, 0.3))
		_draw_range(tile_screen(selected_tower.tile), selected_tower.stats()["range"], Color(1, 0.95, 0.6))


func _draw_range(center: Vector2, r: float, col: Color) -> void:
	var rr := screen_radius(r)
	draw_circle(center, rr, Color(col, 0.10))
	draw_arc(center, rr, 0.0, TAU, 72, Color(col, 0.7), 2.0)
