## Construit le décor 3D : tuiles de terrain, chemin, forêts, rochers,
## campement ennemi et château. Tout vient des packs Kenney.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const GameData := preload("res://scripts/game_data.gd")

## Directions dans le sens antihoraire vu de dessus (une rotation de +90° décale d'un cran).
const DIRS := ["E", "N", "W", "S"]
const OFFSETS := {"E": Vector2i(1, 0), "N": Vector2i(0, -1), "W": Vector2i(-1, 0), "S": Vector2i(0, 1)}
## Tuiles de chemin et leurs connexions sans rotation.
const ROAD_MODELS := [["td/tile-straight", ["N", "S"]], ["td/tile-corner-round", ["E", "S"]],
	["td/tile-end-round", ["S"]], ["td/tile-split", ["E", "S", "W"]], ["td/tile-crossing", ["N", "E", "S", "W"]]]


static func _rotate_dirs(dirs: Array, k: int) -> Array:
	var out := []
	for d in dirs:
		out.append(DIRS[(DIRS.find(d) + k) % 4])
	out.sort()
	return out


## Trouve le modèle et la rotation qui relient exactement les directions voulues.
static func road_for(dirs: Array) -> Array:
	var want := dirs.duplicate()
	want.sort()
	for rm in ROAD_MODELS:
		for k in 4:
			if _rotate_dirs(rm[1], k) == want:
				return [rm[0], k * PI / 2.0]
	return ["td/tile-crossing", 0.0]


static func build(main, world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1347
	var path: Dictionary = main.path_tiles
	# Tuiles du chemin (y compris la case d'apparition hors carte).
	for t in path:
		var dirs := []
		for d in DIRS:
			if path.has(t + OFFSETS[d]):
				dirs.append(d)
		if not main.in_map(t):
			Models.spawn(world, "td/tile-spawn", Vector3(t.x + 0.5, 0, t.y + 0.5), PI / 2.0)
			continue
		if main.blocked.has(t):
			continue
		var r := road_for(dirs)
		Models.spawn(world, r[0], Vector3(t.x + 0.5, 0, t.y + 0.5), r[1])
	# Terrain et décor.
	var decor_tiles := ["td/tile-tree", "td/tile-tree-double", "td/tile-tree-quad", "td/tile-hill", "td/tile-rock", "td/tile-crystal"]
	for x in main.COLS:
		for y in main.ROWS:
			var t := Vector2i(x, y)
			if path.has(t):
				continue
			var pos := Vector3(x + 0.5, 0, y + 0.5)
			var rot := (rng.randi() % 4) * PI / 2.0
			var castle: Rect2i = GameData.CASTLE_RECT
			if castle.has_point(t) or _near(path, t, 1):
				Models.spawn(world, "td/tile", pos)
				continue
			var r := rng.randf()
			if (x <= 1 and y >= 4) or (x >= 13 and y >= 7):
				# Forêts.
				main.blocked[t] = true
				Models.spawn(world, "td/tile-tree-quad" if r < 0.5 else "td/tile-tree-double", pos, rot)
			elif x >= 10 and y <= 1:
				# Collines rocheuses au nord-est.
				main.blocked[t] = true
				Models.spawn(world, ["td/tile-hill", "td/tile-rock", "td/tile-tree", "td/tile-crystal"][rng.randi() % 4], pos, rot)
			elif r < 0.22:
				main.blocked[t] = true
				Models.spawn(world, decor_tiles[rng.randi() % decor_tiles.size()], pos, rot)
			else:
				Models.spawn(world, "td/tile", pos)
				if r > 0.9:
					Models.spawn(world, "td/detail-tree" if r > 0.95 else "td/detail-rocks", pos + Vector3(rng.randf_range(-0.3, 0.3), 0.2, rng.randf_range(-0.3, 0.3)), rot)
	_build_enemy_camp(main, world)
	_build_castle(main, world)


static func _near(path: Dictionary, t: Vector2i, dist: int) -> bool:
	for dx in range(-dist, dist + 1):
		for dy in range(-dist, dist + 1):
			if path.has(t + Vector2i(dx, dy)):
				return true
	return false


## Campement des Ténèbres près de l'entrée : engins de siège et étendards.
static func _build_enemy_camp(main, world: Node3D) -> void:
	var camp := Vector3(0.5, 0.2, 0.5)
	if not main.path_tiles.has(Vector2i(0, 0)):
		main.blocked[Vector2i(0, 0)] = true
		Models.spawn(world, "castle/siege-tower", camp + Vector3(0, 0, 0), 0.3, 0.45)
	if not main.path_tiles.has(Vector2i(0, 4)):
		main.blocked[Vector2i(0, 4)] = true
		Models.spawn(world, "castle/siege-catapult-demolished", Vector3(0.5, 0.2, 4.5), 0.8, 0.5)
	Models.spawn(world, "castle/flag", Vector3(1.3, 0.2, 0.25), 0.0, 0.6)


## Château à défendre : donjon, tours d'angle, murailles, porte côté chemin et drapeaux.
static func _build_castle(main, world: Node3D) -> void:
	var c: Rect2i = GameData.CASTLE_RECT
	var center := Vector3(c.position.x + c.size.x / 2.0, 0.2, c.position.y + c.size.y / 2.0)
	var s := 0.62
	var half := 0.78
	# Murailles.
	for side in [Vector3(0, 0, -half), Vector3(0, 0, half), Vector3(half, 0, 0)]:
		var rot := 0.0 if side.z != 0.0 else PI / 2.0
		Models.spawn(world, "castle/wall", center + side + Vector3(-0.35 if side.z != 0.0 else 0.0, 0, 0), rot, s)
		Models.spawn(world, "castle/wall", center + side + Vector3(0.35 if side.z != 0.0 else 0.0, 0, 0), rot, s)
	# Façade ouest avec la porte, face au chemin.
	Models.spawn(world, "castle/wall-doorway", center + Vector3(-half, 0, 0), 0.0, s)
	Models.spawn(world, "castle/gate", center + Vector3(-half - 0.05, 0, 0), 0.0, s)
	# Tours d'angle.
	for corner in [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(-half, 0, half), Vector3(half, 0, half)]:
		var p: Vector3 = center + corner
		Models.spawn(world, "castle/tower-hexagon-base", p, 0.0, s)
		Models.spawn(world, "castle/tower-hexagon-roof", p + Vector3(0, 1.31 * s, 0), 0.0, s)
	# Donjon central.
	Models.spawn(world, "castle/tower-square-base", center, 0.0, 0.75)
	Models.spawn(world, "castle/tower-square-mid", center + Vector3(0, 1.01 * 0.75, 0), 0.0, 0.75)
	Models.spawn(world, "castle/tower-square-top-roof-high", center + Vector3(0, 2.02 * 0.75, 0), 0.0, 0.75)
	Models.spawn(world, "castle/flag-pennant", center + Vector3(0, 3.0, 0), 0.0, 0.8)
	for corner in [Vector3(-half, 0, -half), Vector3(half, 0, half)]:
		Models.spawn(world, "castle/flag", center + corner + Vector3(0, 1.31 * s + 0.5, 0), 0.0, 0.6)
