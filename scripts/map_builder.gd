## Construit le décor 3D : tuiles de terrain, chemin, forêts, rochers,
## campement ennemi, forêt environnante et château. Tout vient des packs Kenney
## (Tower Defense Kit, Castle Kit et Mini Forest).
extends RefCounted

const Models := preload("res://scripts/models.gd")
const GameData := preload("res://scripts/game_data.gd")
const Kit := preload("res://scripts/mesh_kit.gd")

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


## Étendue du décor autour du plateau de jeu (hors zone constructible).
const RING_MIN := Vector2i(-6, -7)
const RING_MAX := Vector2i(27, 14)
## Petits détails posés sur les cases libres (modèle, échelle min, échelle max).
const SCATTER := [
	["forest/plant", 0.5, 0.65], ["td/detail-rocks", 0.8, 1.0], ["forest/patch-grass", 0.35, 0.45],
	["td/detail-tree", 0.8, 1.0], ["forest/stones", 0.25, 0.3], ["forest/plant", 0.5, 0.65],
]
## Arbres de forêt (modèle, échelle min, échelle max).
const TREES := [
	["forest/tree", 0.5, 0.68], ["forest/tree-high", 0.42, 0.55], ["castle/tree-large", 0.5, 0.66],
	["castle/tree-small", 0.55, 0.7], ["td/detail-tree-large", 1.0, 1.3], ["forest/tree", 0.45, 0.6],
]


## Terres de Cendre : souches, troncs couchés, rochers et cristaux.
const DEAD_TREES := [
	["castle/tree-trunk", 1.0, 1.4], ["castle/tree-log", 0.8, 1.0], ["forest/rocks-low", 0.4, 0.6],
	["castle/tree-small", 0.5, 0.62], ["td/detail-crystal", 0.8, 1.1], ["forest/stones", 0.4, 0.55],
	["td/detail-rocks-large", 0.8, 1.0], ["forest/tree-high", 0.38, 0.5],
]

## Matériaux et palettes recolorés, partagés entre les parties.
static var _recolored := {}


static func build(main, world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = main.level["seed"]
	_build_road(main, world)
	_build_landmarks(main, world, rng)
	_build_ground_and_scatter(main, world, rng)
	_build_surroundings(main, world, rng)
	_build_enemy_camp(main, world)
	_build_castle(main, world)
	_apply_palette(world, main.level["chapter"])


## Change la saison du décor : on recolore uniquement les verts des palettes
## (colormap) des packs Kenney. Feuillages roux en automne, gris-violet sur les
## Terres de Cendre ; le chemin, les pierres et le château gardent leurs couleurs.
static func _apply_palette(world: Node3D, chapter: int) -> void:
	if chapter == 0:
		return
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(i)
			if src == null:
				src = mi.material_override if mi.material_override else mesh.surface_get_material(i)
			if not (src is BaseMaterial3D and src.albedo_texture):
				continue
			var key := [src, chapter]
			if not _recolored.has(key):
				var m: BaseMaterial3D = src.duplicate()
				m.albedo_texture = _season_texture(src.albedo_texture, chapter)
				_recolored[key] = m
			if mi.material_override:
				mi.material_override = _recolored[key]
				break
			mi.set_surface_override_material(i, _recolored[key])


static func _season_texture(tex: Texture2D, chapter: int) -> Texture2D:
	var key := [tex, chapter]
	if _recolored.has(key):
		return _recolored[key]
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	# Le feuillage des arbres change franchement, l'herbe du sol plus doucement.
	var foliage := tex.resource_path.contains("forest") or tex.resource_path.contains("castle")
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if chapter == 2 and not foliage and c.h < 0.12 and c.s > 0.3:
				# Terre du chemin plus sombre et plus terne sur les Terres de Cendre.
				img.set_pixel(x, y, Color.from_hsv(c.h, c.s * 0.65, c.v * 0.72, c.a))
				continue
			if c.h < 0.16 or c.h > 0.5 or c.s < 0.15:
				continue
			var k := (c.h - 0.16) / 0.34 # 0 = vert-jaune, 1 = vert-bleu
			if chapter == 1:
				if foliage:
					c = Color.from_hsv(lerpf(0.11, 0.015, k), minf(c.s * 1.15, 1.0), c.v * 1.05, c.a)
				else:
					c = Color.from_hsv(lerpf(0.2, 0.16, k), c.s * 0.7, c.v * 0.88, c.a)
			else:
				if foliage:
					c = Color.from_hsv(0.78, c.s * 0.35, c.v * 0.62, c.a)
				else:
					c = Color.from_hsv(0.72, c.s * 0.14, c.v * 0.58, c.a)
			img.set_pixel(x, y, c)
	var out := ImageTexture.create_from_image(img)
	_recolored[key] = out
	return out


static func _build_road(main, world: Node3D) -> void:
	var path: Dictionary = main.path_tiles
	for t in path:
		var dirs := []
		for d in DIRS:
			if path.has(t + OFFSETS[d]):
				dirs.append(d)
		if not main.in_map(t):
			# Simple route : l'apparition se fait hors de l'écran.
			Models.spawn(world, "td/tile-straight", _c(t, 0.0), PI / 2.0)
			continue
		if main.blocked.has(t):
			continue
		var r := road_for(dirs)
		Models.spawn(world, r[0], _c(t, 0.0), r[1])
	# La route continue dans la forêt vers le camp ennemi.
	var first: Vector2i = main.level["path"][0]
	for x in range(RING_MIN.x, first.x):
		Models.spawn(world, "td/tile-straight", _c(Vector2i(x, first.y), 0.0), PI / 2.0)


## Centre d'une case, à la hauteur voulue.
static func _c(t: Vector2i, y := 0.2) -> Vector3:
	return Vector3(t.x + 0.5, y, t.y + 0.5)


static func _put(world: Node3D, model: String, pos: Vector3, rot := 0.0, scale := 1.0) -> Node3D:
	return Models.spawn(world, model, pos, rot, scale)


static func _block(main, t: Vector2i) -> void:
	main.blocked[t] = true


## Réserve des cases pour une petite scène, si aucune n'est sur le chemin,
## au château ou déjà prise. Sinon la scène n'est pas posée sur cette carte.
static func _claim(main, tiles: Array) -> bool:
	var castle: Rect2i = main.level["castle"]
	for t in tiles:
		if main.path_tiles.has(t) or main.blocked.has(t) or castle.grow(1).has_point(t) or not main.in_map(t):
			return false
	for t in tiles:
		main.blocked[t] = true
	return true


## Arbres selon le chapitre : forêt verte, automne, ou arbres morts et rochers.
static func _trees(main) -> Array:
	if main.level["chapter"] == 2:
		return DEAD_TREES
	return TREES


## Petites scènes posées à la main : elles racontent quelque chose et
## laissent de larges clairières constructibles le long du chemin.
static func _build_landmarks(main, world: Node3D, rng: RandomNumberGenerator) -> void:
	var p := Vector3.ZERO
	var trees := _trees(main)
	# Nord-ouest : rochers et bosquet.
	if _claim(main, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(3, 0)]):
		_put(world, "castle/rocks-large", _c(Vector2i(0, 0)) + Vector3(-0.05, 0, 0.05), 0.4, 0.75)
		_put(world, "forest/tree", _c(Vector2i(0, 0)) + Vector3(0.25, 0, -0.3), 0.0, 0.55)
		_put(world, "forest/tree-high", _c(Vector2i(1, 0)) + Vector3(0.0, 0, -0.1), 1.0, 0.48)
		_put(world, "forest/plant", _c(Vector2i(1, 0)) + Vector3(0.25, 0, 0.3), 0.0, 0.5)
		_put(world, "forest/tree", _c(Vector2i(3, 0)) + Vector3(-0.2, 0, -0.1), 2.0, 0.6)
		_put(world, "castle/tree-small", _c(Vector2i(3, 0)) + Vector3(0.28, 0, 0.15), 0.5, 0.55)

	# Ouest : petit bois entre la route et le bord.
	if _claim(main, [Vector2i(0, 5), Vector2i(0, 6), Vector2i(0, 7)]):
		_put(world, "forest/tree-high", _c(Vector2i(0, 5)) + Vector3(-0.1, 0, 0.1), 0.3, 0.5)
		_put(world, "castle/tree-large", _c(Vector2i(0, 6)) + Vector3(0.15, 0, -0.05), 1.2, 0.55)
		_put(world, "forest/tree", _c(Vector2i(0, 7)) + Vector3(-0.15, 0, 0.0), 0.7, 0.55)
		_put(world, "td/detail-tree-large", _c(Vector2i(0, 6)) + Vector3(-0.32, 0, 0.42), 0.0, 1.0)

	# Sud-ouest : campement de bûcherons (tente, feu de camp, bois coupé).
	if _claim(main, [Vector2i(0, 9), Vector2i(0, 10), Vector2i(1, 10)]):
		_put(world, "forest/tent", _c(Vector2i(0, 9)) + Vector3(0.0, 0, -0.05), 0.35, 0.55)
		main.add_ambient("fire", _c(Vector2i(0, 10)) + Vector3(0.3, 0, 0.05))
		for a in 6:
			var ang := a * TAU / 6.0
			_put(world, "castle/rocks-small", _c(Vector2i(0, 10)) + Vector3(0.3 + cos(ang) * 0.17, 0, 0.05 + sin(ang) * 0.17), ang, 0.09)
		for k in 3:
			_put(world, "castle/tree-log", _c(Vector2i(1, 10)) + Vector3(-0.1 + k * 0.12, 0, 0.0), PI / 2.0, 0.55)
		_put(world, "castle/tree-log", _c(Vector2i(1, 10)) + Vector3(0.02, 0.13, 0.0), PI / 2.0, 0.55)
		_put(world, "castle/tree-trunk", _c(Vector2i(1, 10)) + Vector3(0.3, 0, 0.3), 0.0, 0.7)

	# Sud : champ de tir à l'arc (cibles et archer qui s'entraîne).
	if _claim(main, [Vector2i(6, 10), Vector2i(7, 10)]):
		_put(world, "forest/target", _c(Vector2i(6, 10)) + Vector3(0.1, 0, -0.2), 0.0, 0.75)
		_put(world, "forest/target", _c(Vector2i(7, 10)) + Vector3(0.0, 0, -0.2), 0.0, 0.75)
		_put(world, "forest/character-archer", _c(Vector2i(6, 10)) + Vector3(0.5, 0, 0.3), PI, 0.6)
		_put(world, "forest/flag", _c(Vector2i(7, 10)) + Vector3(0.38, 0, 0.2), 0.0, 0.55)
		for k in 2:
			_put(world, "forest/fence", _c(Vector2i(6 + k, 10)) + Vector3(0, 0, -0.42), 0.0, 0.85)

	# Sud : petite mare bordée de pierres et de joncs.
	if _claim(main, [Vector2i(3, 10), Vector2i(4, 10)]):
		var pond := Vector3(4.0, 0.2, 10.5)
		Kit.cyl(world, 0.72, 0.72, 0.012, pond + Vector3(0, 0.002, 0), Color(0.32, 0.6, 0.78), 24).scale = Vector3(1.0, 1.0, 0.55)
		Kit.cyl(world, 0.6, 0.6, 0.014, pond + Vector3(0, 0.004, 0), Color(0.42, 0.72, 0.88), 24).scale = Vector3(1.0, 1.0, 0.45)
		for a in 9:
			var ang := a * TAU / 9.0 + 0.3
			var rim := pond + Vector3(cos(ang) * 0.78, 0, sin(ang) * 0.45)
			if a % 3 == 0:
				_put(world, "forest/plant", rim, ang, 0.55)
			else:
				_put(world, "td/detail-rocks", rim, ang, 0.5)

	# Nord : cabane de guet sur pilotis.
	if _claim(main, [Vector2i(10, 0)]):
		p = _c(Vector2i(10, 0)) + Vector3(0, 0, -0.05)
		_put(world, "forest/building-structure", p, 0.0, 0.55)
		_put(world, "forest/building-platform", p + Vector3(0, 0.3, 0), 0.0, 0.48)
		_put(world, "forest/building-roof", p + Vector3(0, 0.55, 0), 0.0, 0.48)
		_put(world, "forest/ladder", p + Vector3(-0.1, 0, 0.32), 0.0, 0.5)

	# Nord-est : éperon rocheux et cristaux.
	if _claim(main, [Vector2i(13, 0), Vector2i(14, 0), Vector2i(15, 0), Vector2i(15, 1), Vector2i(12, 0)]):
		_put(world, "forest/tree-high", _c(Vector2i(12, 0)) + Vector3(0, 0, -0.1), 0.6, 0.5)
		_put(world, "forest/rocks-low", _c(Vector2i(13, 0)), 0.0, 0.8)
		_put(world, "forest/rocks-high", _c(Vector2i(14, 0)) + Vector3(0, 0.4, 0), 0.0, 0.8)
		_put(world, "forest/rocks-high", _c(Vector2i(15, 0)) + Vector3(0, 0.5, -0.1), PI / 2.0, 1.0)
		_put(world, "forest/rocks-ramp", _c(Vector2i(15, 1)), PI, 0.85)
		_put(world, "td/detail-crystal-large", _c(Vector2i(14, 0)) + Vector3(0.0, 0, 0.4), 0.3, 0.8)
		_put(world, "td/detail-crystal", _c(Vector2i(15, 1)) + Vector3(-0.3, 0, 0.3), 0.0, 0.9)

	# Sud-est : forêt dense au pied du château.
	var grove := [Vector2i(14, 8), Vector2i(15, 8), Vector2i(13, 9), Vector2i(14, 9), Vector2i(15, 9),
		Vector2i(13, 10), Vector2i(14, 10), Vector2i(15, 10)]
	for t in grove:
		if not _claim(main, [t]):
			continue
		var tree: Array = trees[rng.randi() % trees.size()]
		var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		_put(world, tree[0], _c(t) + off, rng.randf() * TAU, rng.randf_range(tree[1], tree[2]) * (0.85 if t.y == 10 else 1.0))
		if rng.randf() < 0.6:
			_put(world, "forest/plant", _c(t) + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), rng.randf() * TAU, 0.5)

	# Bannières près de la porte du château.
	var c: Rect2i = main.level["castle"]
	var gate := Vector2i(c.position.x - 1, c.end.y)
	if not main.path_tiles.has(gate) and main.in_map(gate):
		_put(world, "castle/flag-banner-short", _c(gate) + Vector3(0.3, 0, -0.35), 0.0, 0.5)


## Herbe des cases libres, avec quelques détails qui disparaissent quand on construit.
static func _build_ground_and_scatter(main, world: Node3D, rng: RandomNumberGenerator) -> void:
	var castle: Rect2i = main.level["castle"]
	for x in main.COLS:
		for y in main.ROWS:
			var t := Vector2i(x, y)
			if main.path_tiles.has(t):
				continue
			Models.spawn(world, "td/tile", _c(t, 0.0))
			if main.blocked.has(t) or castle.has_point(t):
				continue
			if rng.randf() > 0.3:
				continue
			var nodes := []
			for k in 1:
				var item: Array = SCATTER[rng.randi() % SCATTER.size()]
				var ang := rng.randf() * TAU
				var off := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.22, 0.38)
				nodes.append(_put(world, item[0], _c(t) + off, rng.randf() * TAU, rng.randf_range(item[1], item[2])))
			main.tile_decor[t] = nodes


## Forêt autour du plateau : dense sur les bords, avec des clairières
## (bruit de Perlin), basse au premier plan pour ne rien masquer.
static func _build_surroundings(main, world: Node3D, rng: RandomNumberGenerator) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.18
	var first: Vector2i = main.level["path"][0]
	var trees := _trees(main)
	for x in range(RING_MIN.x, RING_MAX.x):
		for y in range(RING_MIN.y, RING_MAX.y):
			var t := Vector2i(x, y)
			if main.in_map(t):
				continue
			if y == first.y and x < 0:
				continue # route
			Models.spawn(world, "td/tile", _c(t, 0.0))
			# Clairière du camp ennemi, à l'ouest le long de la route.
			if x < 0 and x >= -4 and absi(y - first.y) <= 2:
				continue
			var dist: int = maxi(maxi(-x, x - (main.COLS - 1)), maxi(-y, y - (main.ROWS - 1)))
			var density := clampf(0.6 + 0.2 * dist + noise.get_noise_2d(x, y) * 0.7, 0.0, 1.0)
			var front: bool = y >= main.ROWS
			var count := 0
			if rng.randf() < density:
				count = 1 if rng.randf() < 0.4 else (2 if rng.randf() < 0.7 else 3)
			for k in count:
				var off := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
				if front and y == main.ROWS:
					# Premier plan : seulement des buissons bas.
					_put(world, "td/detail-tree", _c(t) + off, rng.randf() * TAU, rng.randf_range(0.8, 1.0))
					continue
				var tree: Array = trees[rng.randi() % trees.size()]
				var sc := rng.randf_range(tree[1], tree[2]) * (0.85 if front else 1.0)
				_put(world, tree[0], _c(t) + off, rng.randf() * TAU, sc)
			if count == 0 and rng.randf() < 0.25:
				var item: Array = SCATTER[rng.randi() % SCATTER.size()]
				_put(world, item[0], _c(t) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), rng.randf() * TAU, rng.randf_range(item[1], item[2]))


## Camp des Ténèbres dans la clairière à l'ouest : engins de siège, tentes et feu.
static func _build_enemy_camp(main, world: Node3D) -> void:
	# Positions données pour une route sur la ligne 2, décalées selon la route du niveau.
	var dz: float = main.level["path"][0].y - 2
	_put(world, "castle/siege-tower", Vector3(-2.3, 0.2, 0.7 + dz), 0.3, 0.45)
	_put(world, "castle/siege-catapult-demolished", Vector3(-1.6, 0.2, 4.2 + dz), 0.8, 0.5)
	_put(world, "castle/siege-trebuchet", Vector3(-3.6, 0.2, 4.4 + dz), -0.4, 0.4)
	_put(world, "forest/tent", Vector3(-3.7, 0.2, 0.9 + dz), 0.5, 0.55)
	_put(world, "forest/tent", Vector3(-2.6, 0.2, 4.0 + dz), -0.3, 0.5)
	_put(world, "castle/flag", Vector3(-1.4, 0.2, 1.3 + dz), 0.0, 0.6)
	_put(world, "castle/flag", Vector3(-1.4, 0.2, 3.7 + dz), 0.0, 0.6)
	main.add_ambient("fire", Vector3(-3.0, 0.2, 3.3 + dz))


## Château à défendre : donjon, tours d'angle, murailles, porte côté chemin et drapeaux.
static func _build_castle(main, world: Node3D) -> void:
	var c: Rect2i = main.level["castle"]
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
