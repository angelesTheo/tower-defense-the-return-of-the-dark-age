## Scène principale : carte isométrique, état de la partie (or, vies, vagues),
## construction des tours et gestion des ennemis.
##
## La logique du jeu travaille en « coordonnées monde » (une case = TILE unités,
## vue de dessus). to_screen() convertit vers l'écran en vue isométrique.
extends Node2D

signal state_changed

const GameData := preload("res://scripts/game_data.gd")
const Sprites := preload("res://scripts/sprites.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const EffectScript := preload("res://scripts/effect.gd")
const PropScript := preload("res://scripts/prop.gd")
const HudScript := preload("res://scripts/hud.gd")

const TILE := GameData.TILE
const COLS := 16
const ROWS := 13
## Largeur à l'écran d'une case (losange), en pixels.
const ISO_W := 70.0
## Pixels d'écran par unité monde, sur chaque axe de la grille.
const ISO_K := ISO_W / 2.0 / TILE
## Position à l'écran du coin supérieur de la case (0, 0).
const ORIGIN := Vector2(472, 118)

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
var farm_tiles := {}
## Cases de décor (arbres, rochers) : leur socle est dessiné avec le sol.
var ground_decor := {}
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
	_build_castle()
	_place_decor()
	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	state_changed.emit()


# --- Projection isométrique ------------------------------------------------

func to_screen(w: Vector2) -> Vector2:
	return ORIGIN + Vector2((w.x - w.y) * ISO_K, (w.x + w.y) * ISO_K * 0.5)


func to_world(s: Vector2) -> Vector2:
	var d := s - ORIGIN
	var u := d.x / ISO_K
	var v := d.y / (ISO_K * 0.5)
	return Vector2((u + v) * 0.5, (v - u) * 0.5)


## Rayon horizontal à l'écran d'un cercle de rayon r dans le monde.
func screen_radius(r: float) -> float:
	return r * ISO_K * sqrt(2.0)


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


func _add_prop(t: Vector2i, parts: Array, offset := Vector2.ZERO, stack_scale := 1.0) -> void:
	var p = PropScript.new()
	p.parts = parts
	p.stack_scale = stack_scale
	p.position = tile_screen(t) + offset
	_objects.add_child(p)


func _build_castle() -> void:
	var c: Rect2i = GameData.CASTLE_RECT
	var x0 := c.position.x
	var y0 := c.position.y
	var x1 := c.end.x - 1
	var y1 := c.end.y - 1
	var corner := [["tower_grey_01", Vector2.ZERO, true], ["tower_grey_25", Vector2.ZERO, true],
		["tower_grey_22", Vector2.ZERO, true], ["tower_grey_51", Vector2.ZERO, true]]
	for t in [Vector2i(x0, y0), Vector2i(x1, y0), Vector2i(x0, y1), Vector2i(x1, y1)]:
		_add_prop(t, corner, Vector2.ZERO, 1.5)
	# Murailles entre les tours d'angle (l'entrée côté chemin reste ouverte).
	var wall := [["tower_grey_07", Vector2.ZERO, true], ["tower_grey_36", Vector2.ZERO, true]]
	for t in [Vector2i(x0 + 1, y0), Vector2i(x0 + 1, y1), Vector2i(x1, y0 + 1)]:
		_add_prop(t, wall, Vector2.ZERO, 1.5)
	_add_prop(Vector2i(x0 + 1, y0 + 1), [["tower_grey_01", Vector2.ZERO, true], ["tower_grey_22", Vector2.ZERO, true],
		["tower_grey_25", Vector2.ZERO, true], ["tower_grey_30", Vector2.ZERO, true], ["tower_grey_46", Vector2.ZERO, true]],
		Vector2.ZERO, 1.7)


func _add_tile_decor(t: Vector2i, sprite: String) -> void:
	ground_decor[t] = sprite
	_add_prop(t, [[sprite, Vector2.ZERO, false, true]])


func _near_path(t: Vector2i, dist := 1) -> bool:
	for dx in range(-dist, dist + 1):
		for dy in range(-dist, dist + 1):
			if path_tiles.has(t + Vector2i(dx, dy)):
				return true
	return false


func _place_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	var trees := ["decor_trees_1", "decor_trees_2", "decor_trees_3", "decor_trees_4", "decor_trees_5",
		"decor_trees_6", "decor_trees_7", "decor_trees_8", "decor_trees_9", "decor_trees_10", "decor_trees_11", "decor_trees_12"]
	var rocks := ["decor_rocks_1", "decor_rocks_2", "decor_rocks_3", "decor_rocks_4", "decor_rocks_5", "decor_rocks_6"]
	var crystals := ["decor_crystals_1", "decor_crystals_2", "decor_crystals_3", "decor_crystals_4"]
	for x in COLS:
		for y in ROWS:
			var t := Vector2i(x, y)
			if blocked.has(t) or _near_path(t):
				continue
			var r := rng.randf()
			if x <= 3 and y >= 8:
				# Ferme : champs de maïs, foin et clôture.
				blocked[t] = true
				if x == 3:
					farm_tiles[t] = false
					_add_prop(t, [["farm_fenceLow_E", Vector2.ZERO]])
					if y == 10:
						_add_prop(t, [["farm_hayBalesStacked_S", Vector2.ZERO]])
				elif y == 8:
					farm_tiles[t] = false
					_add_prop(t, [["farm_hayBales_S" if x == 1 else "farm_sacksCrate_S", Vector2.ZERO]])
				else:
					farm_tiles[t] = true
					_add_prop(t, [["farm_cornDouble_S" if r < 0.6 else "farm_corn_S", Vector2.ZERO]])
			elif x >= 12 and y <= 4:
				# Forêt au nord-est.
				if r < 0.75:
					blocked[t] = true
					_add_tile_decor(t, trees[rng.randi() % trees.size()])
			elif x >= 13 and y >= 11:
				# Réserve du château : tonneaux et caisses.
				blocked[t] = true
				var items := ["dungeon_barrels_S", "dungeon_woodenCrates_S", "dungeon_barrelsStacked_S", "dungeon_woodenPile_S"]
				_add_prop(t, [[items[(x + y) % items.size()], Vector2.ZERO]])
			elif r < 0.16:
				blocked[t] = true
				var pool: Array = trees if r < 0.09 else (rocks if r < 0.14 else crystals)
				_add_tile_decor(t, pool[rng.randi() % pool.size()])
	# Ruines près de l'entrée des ennemis.
	for t in [Vector2i(0, 4), Vector2i(0, 5)]:
		if not blocked.has(t) and not path_tiles.has(t):
			blocked[t] = true
			_add_prop(t, [["dungeon_stoneWallBroken_S", Vector2.ZERO]])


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

## Case visée par la souris. Un clic sur le haut d'une tour sélectionne cette tour.
func _tile_under_mouse() -> Vector2i:
	var t := tile_at(to_world(get_global_mouse_position()))
	if towers.has(t):
		return t
	for k in range(1, 3):
		var below := t + Vector2i(k, k)
		if towers.has(below):
			return below
	return t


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

func _diamond(t: Vector2i, grow := 0.0) -> PackedVector2Array:
	var c := tile_screen(t)
	var hw := ISO_W / 2.0 + grow
	var hh := ISO_W / 4.0 + grow * 0.5
	return PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)])


func _draw() -> void:
	# Cases du fond vers l'avant pour que les bords se recouvrent correctement.
	for s in COLS + ROWS - 1:
		for x in range(max(0, s - ROWS + 1), min(COLS, s + 1)):
			var t := Vector2i(x, s - x)
			var dirt: bool = path_tiles.has(t) or farm_tiles.get(t, false)
			var ground: String = ground_decor.get(t, "ground_dirt" if dirt else "ground_grass")
			Sprites.draw(self, ground, tile_screen(t))
	# Sillons des champs.
	for t in farm_tiles:
		if farm_tiles[t]:
			var c := tile_screen(t)
			for i in range(-1, 2):
				var o := Vector2(i * 9, i * 4.5)
				draw_line(c + o + Vector2(-14, -7), c + o + Vector2(14, 7) - Vector2(0, 0), Color(0.45, 0.32, 0.18, 0.6), 2)
	# Aperçu de construction.
	if build_kind != "" and in_map(hover_tile):
		var ok := can_build(hover_tile) and gold >= int(GameData.TOWERS[build_kind]["cost"])
		var col := Color(0.3, 1.0, 0.3, 0.4) if ok else Color(1.0, 0.2, 0.2, 0.4)
		draw_colored_polygon(_diamond(hover_tile), col)
		_draw_range(tile_screen(hover_tile), GameData.TOWERS[build_kind]["levels"][0]["range"], Color(1, 1, 1))
	elif in_map(hover_tile) and not game_over:
		var outline := _diamond(hover_tile)
		outline.append(outline[0])
		draw_polyline(outline, Color(1, 1, 1, 0.35), 1.5)
	if is_instance_valid(selected_tower):
		draw_colored_polygon(_diamond(selected_tower.tile), Color(1, 0.9, 0.4, 0.35))
		_draw_range(tile_screen(selected_tower.tile), selected_tower.stats()["range"], Color(1, 0.95, 0.6))


## Portée : cercle dans le monde, ellipse à l'écran.
func _draw_range(center: Vector2, r: float, col: Color) -> void:
	var rx := screen_radius(r)
	draw_set_transform(center, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, rx, Color(col, 0.10))
	draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, Color(col, 0.7), 2.0)
	draw_set_transform(Vector2.ZERO)
