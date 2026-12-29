## Construit le décor 3D de chaque niveau : tuiles de terrain, routes (avec
## croisements, embranchements et ponts), rivières, lacs, scènes propres au
## niveau, campement ennemi, forêt environnante et château. Tout vient des packs Kenney
## (Tower Defense Kit, Castle Kit et Mini Forest).
extends RefCounted

const Models := preload("res://scripts/models.gd")
const GameData := preload("res://scripts/game_data.gd")
const Kit := preload("res://scripts/mesh_kit.gd")
const Levels := preload("res://scripts/levels.gd")
const Props := preload("res://scripts/props.gd")

## Directions dans le sens antihoraire vu de dessus (une rotation de +90° décale d'un cran).
const DIRS := ["E", "N", "W", "S"]
const OFFSETS := {"E": Vector2i(1, 0), "N": Vector2i(0, -1), "W": Vector2i(-1, 0), "S": Vector2i(0, 1)}

## Tuiles de chemin et leurs connexions sans rotation.
const ROAD_MODELS := [["td/tile-straight", ["N", "S"]], ["td/tile-corner-round", ["E", "S"]],
	["td/tile-end-round", ["S"]], ["td/tile-split", ["E", "S", "W"]], ["td/tile-crossing", ["N", "E", "S", "W"]]]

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

## Marais et cimetière : arbres tordus, souches et troncs couchés.
const SWAMP_TREES := [
	["forest/tree-high", 0.4, 0.52], ["td/detail-tree-large", 0.9, 1.15], ["forest/tree", 0.45, 0.58],
	["castle/tree-small", 0.5, 0.62], ["forest/tree-high", 0.36, 0.46], ["forest/tree", 0.4, 0.5],
]

## Cols de Givre : sapins hauts et rochers.
const PINES := [
	["forest/tree-high", 0.45, 0.6], ["forest/tree-high", 0.4, 0.52], ["td/detail-tree-large", 1.0, 1.25],
	["forest/rocks-low", 0.4, 0.55], ["forest/tree-high", 0.5, 0.62],
]

## Eau des lacs et mares selon le paysage : [profonde, claire].
const WATER := {
	"forest": [Color(0.25, 0.42, 0.6), Color(0.42, 0.72, 0.88)],
	"autumn": [Color(0.25, 0.42, 0.6), Color(0.42, 0.72, 0.88)],
	"ash": [Color(0.16, 0.16, 0.22), Color(0.27, 0.26, 0.34)],
	"swamp": [Color(0.17, 0.24, 0.15), Color(0.3, 0.38, 0.24)],
	"snow": [Color(0.55, 0.72, 0.85), Color(0.8, 0.9, 0.96)],
	"coast": [Color(0.12, 0.45, 0.6), Color(0.32, 0.75, 0.8)],
	"ruins": [Color(0.22, 0.45, 0.58), Color(0.42, 0.7, 0.8)],
	"graveyard": [Color(0.12, 0.15, 0.22), Color(0.2, 0.25, 0.32)],
	"burnt": [Color(0.18, 0.13, 0.12), Color(0.3, 0.22, 0.18)],
	"citadel": [Color(0.12, 0.08, 0.16), Color(0.24, 0.16, 0.3)],
}

## Paysages sans arbres vivants : souches, rochers et cristaux.
const BARREN := ["ash", "burnt", "citadel"]

## Terre du chemin assombrie selon le paysage (1 = inchangée).
const DARK_PATH := {"ash": 0.72, "swamp": 0.82, "graveyard": 0.75, "burnt": 0.8, "citadel": 0.6, "snow": 0.85}

## Taille (en cases) de chaque scène du décor.
const FOOT := {"mill": Vector2i(2, 2), "village": Vector2i(3, 2), "field": Vector2i(2, 2), "orchard": Vector2i(3, 2),
	"woodcutters": Vector2i(2, 2), "range": Vector2i(2, 1), "watch": Vector2i(1, 1), "rocks": Vector2i(2, 1),
	"grove": Vector2i(2, 2), "stones": Vector2i(3, 3), "siege": Vector2i(3, 2), "abbey": Vector2i(2, 2),
	"graves": Vector2i(3, 2), "crystals": Vector2i(2, 2), "fair": Vector2i(3, 2), "ruins": Vector2i(3, 2),
	"forge": Vector2i(2, 2), "obsidian": Vector2i(2, 2), "pond": Vector2i(2, 1),
	"stilts": Vector2i(3, 2), "reeds": Vector2i(2, 1), "deadwood": Vector2i(2, 2), "camp": Vector2i(2, 2),
	"warcamp": Vector2i(3, 2), "wreck": Vector2i(3, 2), "boat": Vector2i(3, 2), "lighthouse": Vector2i(1, 1),
	"columns": Vector2i(3, 2), "statue": Vector2i(1, 1), "mausoleum": Vector2i(2, 2)}

const WOOD := Color(0.42, 0.3, 0.19)
const STONE := Color(0.62, 0.6, 0.56)

## Matériaux et palettes recolorés, partagés entre les parties.
static var _recolored := {}

## Copies de meshes portant les matériaux recolorés (voir _mesh_with_overrides).
static var _baked_meshes := {}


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
	rng.seed = main.level["seed"]
	var outside := _outer_tiles(main)
	_build_road(main, world)
	_build_rivers(main, world, outside)
	_build_lakes(main, world)
	_build_decor(main, world, rng)
	var floors := _build_props(main, world, outside)
	_build_ground_and_scatter(main, world, rng, floors)
	_build_surroundings(main, world, rng, outside, floors)
	if is_wild(main):
		_build_enemy_camp(main, world)
	if main.in_map(main.level["castle"].position):
		_build_castle(main, world)
	_apply_palette(world, main.level["theme"])
	_batch_static(main, world)


## Vrai si la nature et le camp ennemi se posent tout seuls autour des routes (campagne).
## Un niveau de joueur part d'une carte vide : c'est à lui de la remplir.
static func is_wild(main) -> bool:
	return main.level.get("nature", true)


## Objets posés un par un par le joueur (voir props.gd). Renvoie les cases dont l'herbe est
## remplacée par un sol choisi.
static func _build_props(main, world: Node3D, outside: Dictionary) -> Dictionary:
	var floors := {}
	for prop in main.level.get("props", []):
		var tiles: Array = Props.tiles(prop)
		if Props.is_ground(prop[0]):
			if tiles.any(func(t): return floors.has(t) or _has_own_floor(main, t, outside)):
				continue
			for t in tiles:
				floors[t] = true
		var node := add_prop(main, world, prop)
		for t in tiles:
			# Un objet posé sur la route est traversé, par les ennemis comme par les villageois.
			if not main.in_map(t) or main.path_tiles.has(t):
				continue
			if not Props.SMALL.has(prop[0]):
				main.blocked[t] = true
			elif not main.editing and not Props.is_ground(prop[0]):
				main.tile_decor.get_or_add(t, []).append(node)
	return floors


static func _has_own_floor(main, t: Vector2i, outside: Dictionary) -> bool:
	if main.path_tiles.has(t) or outside.get(t, "") in ["road", "river"]:
		return true
	return main.level["rivers"].any(func(pts): return Levels.polyline_tiles(pts).has(t))


static func add_prop(main, world: Node3D, prop: Array) -> Node3D:
	# Le feu est animé : il reste à part du décor immobile.
	var node: Node3D = Props.make(main.ambients() if prop[0] == Props.FIRE else world, prop[0])
	Props.place(node, prop)
	return node


## Comme add_prop, sur une carte déjà construite.
static func add_late_prop(main, world: Node3D, prop: Array) -> void:
	var holder := Node3D.new()
	world.add_child(holder)
	add_prop(main, holder, prop)
	_apply_palette(holder, main.level["theme"])


## Cases hors du plateau occupées par les routes d'arrivée, les rivières et le camp ennemi :
## la forêt environnante les laisse libres.
static func _outer_tiles(main) -> Dictionary:
	var out := {}
	for lane in main.level["lanes"]:
		for t in _corridor(main, lane[0]):
			out[t] = "road"
	for river in main.level["rivers"]:
		for t in _river_tiles(main, river):
			if not main.in_map(t):
				out[t] = "river"
	var f := _camp_frame(main)
	if not f.is_empty():
		for u in range(1, 5):
			for v in range(-2, 3):
				var p: Vector2 = f["base"] + f["out"] * (u - 0.5) + f["side"] * v
				var t := Vector2i(floori(p.x), floori(p.y))
				if not out.has(t):
					out[t] = "camp"
	return out


## Route d'arrivée : de la case d'entrée vers l'extérieur, jusqu'au bord de la forêt.
static func _corridor(main, entry: Vector2i) -> Array:
	var d: Vector2i = main.entry_dir(entry)
	var out := []
	var t := entry
	while t.x >= RING_MIN.x and t.x < RING_MAX.x and t.y >= RING_MIN.y and t.y < RING_MAX.y:
		out.append(t)
		t += d
	return out


static func _build_road(main, world: Node3D) -> void:
	var rivers := {}
	for river in main.level["rivers"]:
		for t in _river_tiles(main, river):
			rivers[t] = true
	for t in main.path_tiles:
		if not main.in_map(t) or main.blocked.has(t):
			continue
		var dirs := []
		for d in DIRS:
			if main.path_links.get(t, {}).has(t + OFFSETS[d]):
				dirs.append(d)
		if rivers.has(t):
			# Pont : la rivière coule sous la route.
			Models.spawn(world, "td/tile-river-bridge", _c(t, 0.0), 0.0 if dirs.has("E") else PI / 2.0)
			continue
		var r := road_for(dirs)
		Models.spawn(world, r[0], _c(t, 0.0), r[1])
	# Les routes continuent dans la forêt jusqu'aux points d'apparition.
	for lane in main.level["lanes"]:
		var d: Vector2i = main.entry_dir(lane[0])
		for t in _corridor(main, lane[0]):
			Models.spawn(world, "td/tile-straight", _c(t, 0.0), 0.0 if d.x == 0 else PI / 2.0)


## Cases d'une rivière, prolongée aux deux bouts jusqu'au bord de la forêt.
static func _river_tiles(_main, pts: Array) -> Array:
	var tiles: Array = Levels.polyline_tiles(pts)
	# Prolongements hors de la carte.
	var head: Array = []
	var d0: Vector2i = tiles[0] - tiles[1]
	var t0: Vector2i = tiles[0] + d0
	while t0.x >= RING_MIN.x and t0.x < RING_MAX.x and t0.y >= RING_MIN.y and t0.y < RING_MAX.y:
		head.push_front(t0)
		t0 += d0
	var d1: Vector2i = tiles[tiles.size() - 1] - tiles[tiles.size() - 2]
	var t1: Vector2i = tiles[tiles.size() - 1] + d1
	while t1.x >= RING_MIN.x and t1.x < RING_MAX.x and t1.y >= RING_MIN.y and t1.y < RING_MAX.y:
		tiles.append(t1)
		t1 += d1
	return head + tiles


## Rivières : tuiles d'eau droites ou en virage (les ponts sont posés avec la route).
static func _build_rivers(main, world: Node3D, _outside: Dictionary) -> void:
	for river in main.level["rivers"]:
		var tiles := _river_tiles(main, river)
		for k in tiles.size():
			var t: Vector2i = tiles[k]
			if main.path_tiles.has(t):
				continue
			var dirs := []
			for n in [k - 1, k + 1]:
				var u: Vector2i
				if n < 0:
					u = t * 2 - tiles[k + 1]
				elif n >= tiles.size():
					u = t * 2 - tiles[k - 1]
				else:
					u = tiles[n]
				for d in DIRS:
					if t + OFFSETS[d] == u:
						dirs.append(d)
			var r := river_for(dirs)
			Models.spawn(world, r[0], _c(t, 0.0), r[1])


static func river_for(dirs: Array) -> Array:
	var want := dirs.duplicate()
	want.sort()
	for rm in [["td/tile-river-straight", ["N", "S"]], ["td/tile-river-corner", ["E", "S"]]]:
		for k in 4:
			if _rotate_dirs(rm[1], k) == want:
				return [rm[0], k * PI / 2.0]
	return ["td/tile-river-straight", 0.0]


## Lacs : grande étendue d'eau bordée de pierres et de joncs.
static func _build_lakes(main, world: Node3D) -> void:
	for r in main.level["lakes"]:
		var center := Vector3(r.position.x + r.size.x / 2.0, 0.2, r.position.y + r.size.y / 2.0)
		var rx: float = r.size.x / 2.0 - 0.05
		var rz: float = r.size.y / 2.0 - 0.05
		var deep: Color = water_colors(main)[0]
		var shallow: Color = water_colors(main)[1]
		Kit.cyl(world, 1.0, 1.0, 0.012, center + Vector3(0, 0.002, 0), shallow, 32).scale = Vector3(rx, 1.0, rz)
		var depths := Kit.cyl(world, 1.0, 1.0, 0.014, center + Vector3(0, 0.004, 0), deep, 32)
		depths.scale = Vector3(rx * 0.8, 1.0, rz * 0.75)
		_make_water(depths, [deep, shallow])
		var n := int((rx + rz) * 5.0)
		for a in n:
			var ang := a * TAU / n
			var rim := center + Vector3(cos(ang) * rx * 1.02, 0, sin(ang) * rz * 1.02)
			Models.spawn(world, "forest/plant" if a % 3 == 0 else "td/detail-rocks", rim, ang, 0.55)


## Reflets animés (texture Material Maker) sur une étendue d'eau.
static func _make_water(surface: MeshInstance3D, wc: Array) -> void:
	var key := ["eau", wc]
	if not _recolored.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/textures/eau.gdshader")
		m.set_shader_parameter("deep", wc[0])
		m.set_shader_parameter("light", wc[1])
		m.set_shader_parameter("pattern", preload("res://assets/textures/eau.png"))
		_recolored[key] = m
	surface.material_override = _recolored[key]


static func water_colors(main) -> Array:
	return WATER.get(main.level["theme"], WATER["forest"])


## Regroupe le décor immobile : toutes les copies d'un même modèle (tuiles, arbres,
## rochers…) deviennent un seul MultiMesh, dessiné en un appel au lieu d'un par copie.
## Restent à part ce qui bouge (ailes de moulin) et les détails d'herbe qui
## disparaissent quand on construit (main.tile_decor).
static func _batch_static(main, world: Node3D) -> void:
	var keep := {}
	for nodes in main.tile_decor.values():
		for n in nodes:
			keep[n] = true
	for n in main.spinner_nodes():
		keep[n] = true
	var groups := {}
	for mi: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or _has_kept_ancestor(mi, world, keep):
			continue
		var overrides := []
		for i in mi.mesh.get_surface_count():
			overrides.append(mi.get_surface_override_material(i))
		var key := [mi.mesh, mi.material_override, overrides, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(mi)
	var to_local := world.global_transform.affine_inverse()
	for key in groups:
		var items: Array = groups[key]
		if items.size() < 2:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh_with_overrides(key[0], key[2])
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i, to_local * items[i].global_transform)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = key[1]
		mmi.cast_shadow = key[3]
		world.add_child(mmi)
		for mi in items:
			_free_with_empty_parents(mi, world)


static func _has_kept_ancestor(n: Node, world: Node3D, keep: Dictionary) -> bool:
	while n != world:
		if keep.has(n):
			return true
		n = n.get_parent()
	return false


## Un MultiMesh n'accepte pas de matériau par surface : on les inscrit dans une copie du mesh.
static func _mesh_with_overrides(mesh: Mesh, overrides: Array) -> Mesh:
	if overrides.all(func(m): return m == null):
		return mesh
	var key := [mesh, overrides]
	if not _baked_meshes.has(key):
		var copy: Mesh = mesh.duplicate()
		for i in overrides.size():
			if overrides[i] != null:
				copy.surface_set_material(i, overrides[i])
		_baked_meshes[key] = copy
	return _baked_meshes[key]


## Retire un mesh regroupé, puis les nœuds vides qui le portaient (racines des modèles Kenney).
static func _free_with_empty_parents(mi: Node, world: Node3D) -> void:
	var parent := mi.get_parent()
	parent.remove_child(mi)
	mi.free()
	while parent != world and parent.get_child_count() == 0:
		var up := parent.get_parent()
		up.remove_child(parent)
		parent.free()
		parent = up


## Change le paysage du décor : on recolore uniquement les verts des palettes
## (colormap) des packs Kenney. Feuillages roux en automne, gris-violet sur les
## Terres de Cendre, neige sur les cols… ; le chemin, les pierres et le château
## gardent leurs couleurs.
static func _apply_palette(world: Node3D, theme: String) -> void:
	if theme == "forest":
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
			var key := [src, theme]
			if not _recolored.has(key):
				var m: BaseMaterial3D = src.duplicate()
				m.albedo_texture = _season_texture(src.albedo_texture, theme)
				_recolored[key] = m
			if mi.material_override:
				mi.material_override = _recolored[key]
				break
			mi.set_surface_override_material(i, _recolored[key])


static func _season_texture(tex: Texture2D, theme: String) -> Texture2D:
	var key := [tex, theme]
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
			if not foliage and c.h < 0.12 and c.s > 0.3 and DARK_PATH.has(theme):
				# Terre du chemin plus sombre et plus terne.
				var dp: float = DARK_PATH[theme]
				img.set_pixel(x, y, Color.from_hsv(c.h, c.s * (0.4 + 0.35 * dp), c.v * dp, c.a))
				continue
			# Rivières gelées sur les cols : eau pâle et grise.
			if theme == "snow" and not foliage and c.h > 0.5 and c.h < 0.62 and c.s > 0.3:
				img.set_pixel(x, y, Color.from_hsv(0.56, c.s * 0.35, minf(1.0, c.v * 1.12), c.a))
				continue
			if c.h < 0.16 or c.h > 0.5 or c.s < 0.15:
				continue
			var k := (c.h - 0.16) / 0.34 # 0 = vert-jaune, 1 = vert-bleu
			img.set_pixel(x, y, _recolor(theme, foliage, c, k))
	var out := ImageTexture.create_from_image(img)
	_recolored[key] = out
	return out


## Nouvelle couleur d'un vert de la palette ; k : 0 = vert-jaune, 1 = vert-bleu.
static func _recolor(theme: String, foliage: bool, c: Color, k: float) -> Color:
	return _recolor_foliage(theme, c, k) if foliage else _recolor_ground(theme, c, k)


## Feuillages (k : voir _recolor).
static func _recolor_foliage(theme: String, c: Color, k: float) -> Color:
	match theme:
		"autumn":
			return Color.from_hsv(lerpf(0.11, 0.015, k), minf(c.s * 1.15, 1.0), c.v * 1.05, c.a)
		"ash":
			return Color.from_hsv(0.78, c.s * 0.35, c.v * 0.62, c.a)
		"swamp":
			return Color.from_hsv(lerpf(0.2, 0.25, k), c.s * 0.75, c.v * 0.66, c.a)
		"snow":
			return Color.from_hsv(lerpf(0.38, 0.46, k), c.s * 0.55, c.v * 0.7, c.a)
		"coast":
			return Color.from_hsv(lerpf(0.21, 0.3, k), minf(c.s * 1.05, 1.0), minf(c.v * 1.05, 1.0), c.a)
		"ruins":
			return Color.from_hsv(lerpf(0.14, 0.2, k), c.s * 0.8, c.v * 0.95, c.a)
		"graveyard":
			return Color.from_hsv(0.36, c.s * 0.35, c.v * 0.5, c.a)
		"burnt":
			return Color.from_hsv(0.06, c.s * 0.4, c.v * 0.4, c.a)
		"citadel":
			return Color.from_hsv(0.8, c.s * 0.3, c.v * 0.4, c.a)
	return c


## Herbe et sol.
static func _recolor_ground(theme: String, c: Color, k: float) -> Color:
	match theme:
		"autumn":
			return Color.from_hsv(lerpf(0.2, 0.16, k), c.s * 0.7, c.v * 0.88, c.a)
		"ash":
			return Color.from_hsv(0.72, c.s * 0.14, c.v * 0.58, c.a)
		"swamp":
			return Color.from_hsv(0.19, c.s * 0.55, c.v * 0.7, c.a)
		"snow":
			return Color.from_hsv(0.58, 0.07, minf(1.0, 0.8 + c.v * 0.2), c.a)
		"coast":
			return Color.from_hsv(0.18, c.s * 0.55, minf(c.v * 1.02, 1.0), c.a)
		"ruins":
			return Color.from_hsv(0.165, c.s * 0.48, c.v * 0.9, c.a)
		"graveyard":
			return Color.from_hsv(0.32, c.s * 0.3, c.v * 0.55, c.a)
		"burnt":
			return Color.from_hsv(0.06, c.s * 0.18, c.v * 0.3, c.a)
		"citadel":
			return Color.from_hsv(0.75, c.s * 0.18, c.v * 0.4, c.a)
	return c


## Centre d'une case, à la hauteur voulue.
static func _c(t: Vector2i, y := 0.2) -> Vector3:
	return Vector3(t.x + 0.5, y, t.y + 0.5)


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


## Arbres selon le paysage : forêt verte (recolorée), ou arbres morts et rochers.
static func _trees(main) -> Array:
	var theme: String = main.level["theme"]
	if BARREN.has(theme):
		return DEAD_TREES
	if theme == "swamp" or theme == "graveyard":
		return SWAMP_TREES
	if theme == "snow":
		return PINES
	return TREES


## Herbe des cases libres, avec quelques détails qui disparaissent quand on construit.
static func _build_ground_and_scatter(main, world: Node3D, rng: RandomNumberGenerator,
		floors: Dictionary) -> void:
	var castle: Rect2i = main.level["castle"]
	var rivers := {}
	for river in main.level["rivers"]:
		for t in _river_tiles(main, river):
			rivers[t] = true
	for x in main.COLS:
		for y in main.ROWS:
			var t := Vector2i(x, y)
			if main.path_tiles.has(t) or rivers.has(t):
				continue
			if not floors.has(t):
				Models.spawn(world, "td/tile", _c(t, 0.0))
			if main.blocked.has(t) or castle.has_point(t) or not is_wild(main):
				continue
			if rng.randf() > 0.3:
				continue
			var nodes := []
			for k in 1:
				var item: Array = SCATTER[rng.randi() % SCATTER.size()]
				var ang := rng.randf() * TAU
				var off := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.22, 0.38)
				nodes.append(Models.spawn(world, item[0], _c(t) + off, rng.randf() * TAU,
						rng.randf_range(item[1], item[2])))
			main.tile_decor.get_or_add(t, []).append_array(nodes)


## Repère du camp ennemi, à l'entrée de la première voie : "base" sur le bord du
## plateau, "out" vers l'extérieur, "side" le long du bord. Vide pour une entrée
## au sud (premier plan de la caméra) : pas de camp.
static func _camp_frame(main) -> Dictionary:
	if main.level["lanes"].is_empty():
		return {}
	var entry: Vector2i = main.level["lanes"][0][0]
	var d: Vector2i = main.entry_dir(entry)
	if d.y > 0:
		return {}
	var base := Vector2(0.0, entry.y + 0.5)
	if d.y < 0:
		base = Vector2(entry.x + 0.5, 0.0)
	return {"base": base, "out": Vector2(d), "side": Vector2(absi(d.y), absi(d.x)),
		"rot": atan2(float(d.y), float(-d.x))}


## Camp des Ténèbres près de l'entrée : engins de siège, tentes et feu.
static func _build_enemy_camp(main, world: Node3D) -> void:
	var f := _camp_frame(main)
	if f.is_empty():
		return
	# [modèle, distance au bord, décalage latéral, rotation, échelle]
	var items := [
		["castle/siege-tower", 2.3, -1.8, 0.3, 0.45], ["castle/siege-catapult-demolished", 1.6, 1.7, 0.8, 0.5],
		["castle/siege-trebuchet", 3.6, 1.9, -0.4, 0.4], ["forest/tent", 3.7, -1.6, 0.5, 0.55],
		["forest/tent", 2.6, 1.5, -0.3, 0.5], ["castle/flag", 1.4, -1.2, 0.0, 0.6], ["castle/flag", 1.4, 1.2, 0.0, 0.6],
	]
	for it in items:
		var p: Vector2 = f["base"] + f["out"] * it[1] + f["side"] * it[2]
		Models.spawn(world, it[0], Vector3(p.x, 0.2, p.y), it[3] + f["rot"], it[4])
	var fire: Vector2 = f["base"] + f["out"] * 3.0 + f["side"] * 0.8
	main.add_ambient("fire", Vector3(fire.x, 0.2, fire.y))


## Forêt autour du plateau : dense sur les bords, avec des clairières
## (bruit de Perlin), basse au premier plan pour ne rien masquer.
static func _build_surroundings(main, world: Node3D, rng: RandomNumberGenerator, outside: Dictionary,
		floors: Dictionary) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = main.level["seed"]
	noise.frequency = 0.18
	var trees := _trees(main)
	for x in range(RING_MIN.x, RING_MAX.x):
		for y in range(RING_MIN.y, RING_MAX.y):
			var t := Vector2i(x, y)
			if main.in_map(t):
				continue
			var what: String = outside.get(t, "")
			if what == "road" or what == "river":
				continue
			if not floors.has(t):
				Models.spawn(world, "td/tile", _c(t, 0.0))
			if what == "camp" or not is_wild(main):
				continue
			# Une case d'écart le long des routes et des rivières.
			var near := false
			for d in OFFSETS.values():
				if outside.get(t + d, "") in ["road", "river"]:
					near = true
			var dist: int = maxi(maxi(-x, x - (main.COLS - 1)), maxi(-y, y - (main.ROWS - 1)))
			var density := clampf(0.6 + 0.2 * dist + noise.get_noise_2d(x, y) * 0.7, 0.0, 1.0)
			if near:
				density *= 0.35
			var front: bool = y >= main.ROWS
			var count := 0
			if rng.randf() < density:
				count = 1 if rng.randf() < 0.4 else (2 if rng.randf() < 0.7 else 3)
			for k in count:
				var off := Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
				if front and y == main.ROWS:
					# Premier plan : seulement des buissons bas.
					Models.spawn(world, "td/detail-tree", _c(t) + off, rng.randf() * TAU, rng.randf_range(0.8, 1.0))
					continue
				var tree: Array = trees[rng.randi() % trees.size()]
				var sc := rng.randf_range(tree[1], tree[2]) * (0.85 if front else 1.0)
				Models.spawn(world, tree[0], _c(t) + off, rng.randf() * TAU, sc)
			if count == 0 and rng.randf() < 0.25:
				var item: Array = SCATTER[rng.randi() % SCATTER.size()]
				Models.spawn(world, item[0], _c(t) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)),
						rng.randf() * TAU, rng.randf_range(item[1], item[2]))


## Château à défendre : donjon, tours d'angle, murailles et porte tournée vers le chemin.
static func _build_castle(main, world: Node3D) -> void:
	var c: Rect2i = main.level["castle"]
	var pivot := Node3D.new()
	var shift: Vector2 = main.castle_shift()
	pivot.position = Vector3(c.position.x + c.size.x / 2.0 + shift.x, 0.2, c.position.y + c.size.y / 2.0 + shift.y)
	# Sens d'arrivée de la première voie : la porte lui fait face.
	var d := Vector2i(1, 0)
	if not main.level["lanes"].is_empty():
		var lane: Array = main.level["lanes"][0]
		d = (lane[lane.size() - 1] - lane[lane.size() - 2]).sign()
	pivot.rotation.y = atan2(float(-d.y), float(d.x))
	world.add_child(pivot)
	var center := Vector3.ZERO
	var s := 0.62
	var half := 0.78
	# Murailles.
	for side in [Vector3(0, 0, -half), Vector3(0, 0, half), Vector3(half, 0, 0)]:
		var rot := 0.0 if side.z != 0.0 else PI / 2.0
		Models.spawn(pivot, "castle/wall", center + side + Vector3(-0.35 if side.z != 0.0 else 0.0, 0, 0), rot, s)
		Models.spawn(pivot, "castle/wall", center + side + Vector3(0.35 if side.z != 0.0 else 0.0, 0, 0), rot, s)
	# Façade avec la porte, face au chemin.
	Models.spawn(pivot, "castle/wall-doorway", center + Vector3(-half, 0, 0), 0.0, s)
	Models.spawn(pivot, "castle/gate", center + Vector3(-half - 0.05, 0, 0), 0.0, s)
	Models.spawn(pivot, "castle/flag-banner-short", center + Vector3(-half - 0.3, 0, -0.55), 0.0, 0.5)
	Models.spawn(pivot, "castle/flag-banner-short", center + Vector3(-half - 0.3, 0, 0.55), 0.0, 0.5)
	# Tours d'angle.
	for corner in [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(-half, 0, half), Vector3(half, 0, half)]:
		var p: Vector3 = center + corner
		Models.spawn(pivot, "castle/tower-hexagon-base", p, 0.0, s)
		Models.spawn(pivot, "castle/tower-hexagon-roof", p + Vector3(0, 1.31 * s, 0), 0.0, s)
	# Donjon central.
	Models.spawn(pivot, "castle/tower-square-base", center, 0.0, 0.75)
	Models.spawn(pivot, "castle/tower-square-mid", center + Vector3(0, 1.01 * 0.75, 0), 0.0, 0.75)
	Models.spawn(pivot, "castle/tower-square-top-roof-high", center + Vector3(0, 2.02 * 0.75, 0), 0.0, 0.75)
	Models.spawn(pivot, "castle/flag-pennant", center + Vector3(0, 3.0, 0), 0.0, 0.8)
	for corner in [Vector3(-half, 0, -half), Vector3(half, 0, half)]:
		Models.spawn(pivot, "castle/flag", center + corner + Vector3(0, 1.31 * s + 0.5, 0), 0.0, 0.6)


## Scènes du décor propres au niveau (voir levels.gd, "decor") : elles racontent
## l'histoire du niveau et laissent les meilleures cases à tours libres.
static func _build_decor(main, world: Node3D, rng: RandomNumberGenerator) -> void:
	for item in main.level["decor"]:
		var kind: String = item[0]
		var o: Vector2i = item[1]
		var tiles := []
		for i in FOOT[kind].x:
			for j in FOOT[kind].y:
				tiles.append(o + Vector2i(i, j))
		if not _claim(main, tiles):
			continue
		build_scene(main, world, kind, o, rng)


## Une scène toute faite, dont "o" est la case en haut à gauche.
static func build_scene(main, world: Node3D, kind: String, o: Vector2i, rng: RandomNumberGenerator) -> void:
	match kind:
		"mill": _piece_mill(main, world, o, rng)
		"village": _piece_village(main, world, o, rng)
		"field": _piece_field(main, world, o, rng)
		"orchard": _piece_orchard(main, world, o, rng)
		"woodcutters": _piece_woodcutters(main, world, o, rng)
		"range": _piece_range(main, world, o, rng)
		"watch": _piece_watch(main, world, o, rng)
		"rocks": _piece_rocks(main, world, o, rng)
		"grove": _piece_grove(main, world, o, rng)
		"stones": _piece_stones(main, world, o, rng)
		"siege": _piece_siege(main, world, o, rng)
		"abbey": _piece_abbey(main, world, o, rng)
		"graves": _piece_graves(main, world, o, rng)
		"crystals": _piece_crystals(main, world, o, rng)
		"fair": _piece_fair(main, world, o, rng)
		"ruins": _piece_ruins(main, world, o, rng)
		"forge": _piece_forge(main, world, o, rng)
		"obsidian": _piece_obsidian(main, world, o, rng)
		"pond": _piece_pond(main, world, o, rng)
		"stilts": _piece_stilts(main, world, o, rng)
		"reeds": _piece_reeds(main, world, o, rng)
		"deadwood": _piece_deadwood(main, world, o, rng)
		"camp": _piece_camp(main, world, o, rng)
		"warcamp": _piece_warcamp(main, world, o, rng)
		"wreck": _piece_wreck(main, world, o, rng)
		"boat": _piece_boat(main, world, o, rng)
		"lighthouse": _piece_lighthouse(main, world, o, rng)
		"columns": _piece_columns(main, world, o, rng)
		"statue": _piece_statue(main, world, o, rng)
		"mausoleum": _piece_mausoleum(main, world, o, rng)


## Position dans une scène, en cases depuis son coin haut-gauche.
static func _at(o: Vector2i, fx: float, fz: float) -> Vector3:
	return Vector3(o.x + fx, 0.2, o.y + fz)


static func _piece_mill(main, world: Node3D, o: Vector2i, _rng) -> void:
	var p := _at(o, 1.0, 0.9)
	var s := 0.5
	Models.spawn(world, "castle/tower-square-base", p, 0.0, s)
	Models.spawn(world, "castle/tower-square-mid-windows", p + Vector3(0, 1.01 * s, 0), 0.0, s)
	Models.spawn(world, "castle/tower-square-top-roof", p + Vector3(0, 2.02 * s, 0), 0.0, s)
	# Ailes du moulin, qui tournent face à la caméra.
	var hub := Node3D.new()
	hub.position = p + Vector3(0, 1.55 * s * 2.0 * 0.62, 0.3)
	world.add_child(hub)
	Kit.sphere(hub, 0.05, Vector3.ZERO, Color(0.4, 0.28, 0.16))
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI / 2.0
		hub.add_child(arm)
		Kit.box(arm, Vector3(0.05, 0.6, 0.02), Vector3(0, 0.3, 0), Color(0.45, 0.3, 0.17))
		Kit.box(arm, Vector3(0.14, 0.45, 0.01), Vector3(0.09, 0.36, 0.01), Color(0.92, 0.88, 0.78))
	main.add_spinner(hub, Vector3(0, 0, 1), 0.8)
	Models.spawn(world, "forest/fence", _at(o, 0.3, 1.8), 0.0, 0.8)
	Models.spawn(world, "forest/patch-dirt", _at(o, 0.4, 1.6), 0.0, 0.5)


static func _house(world: Node3D, p: Vector3, rot: float, s: float) -> void:
	Models.spawn(world, "castle/tower-square-base", p, rot, s)
	Models.spawn(world, "castle/tower-square-top-roof", p + Vector3(0, 1.01 * s, 0), rot, s)


static func _piece_village(main, world: Node3D, o: Vector2i, rng) -> void:
	_house(world, _at(o, 0.5, 0.55), 0.0, 0.42)
	_house(world, _at(o, 1.55, 0.45), 0.0, 0.38)
	_house(world, _at(o, 2.5, 1.35), PI / 2.0, 0.42)
	Models.spawn(world, "forest/tent", _at(o, 0.6, 1.5), 0.3, 0.45)
	main.add_ambient("fire", _at(o, 1.5, 1.4))
	for k in 3:
		Models.spawn(world, "forest/fence", _at(o, 0.5 + k * 0.9, 1.95), 0.0, 0.8)
	Models.spawn(world, "castle/tree-small", _at(o, 1.6, 1.0) + Vector3(rng.randf_range(-0.1, 0.1), 0, 0), 0.0, 0.45)


static func _piece_field(_main, world: Node3D, o: Vector2i, rng) -> void:
	Models.spawn(world, "forest/patch-dirt", _at(o, 1.0, 1.0), 0.0, 0.9)
	for r in 4:
		for k in 5:
			Models.spawn(world, "forest/plant", _at(o, 0.3 + k * 0.35, 0.4 + r * 0.38), rng.randf() * TAU, 0.35)
	for k in 2:
		Models.spawn(world, "forest/fence", _at(o, 0.5 + k, 1.95), 0.0, 0.85)


static func _piece_orchard(_main, world: Node3D, o: Vector2i, rng) -> void:
	for i in 3:
		for j in 2:
			Models.spawn(world, "castle/tree-small", _at(o, 0.5 + i, 0.5 + j), rng.randf() * TAU,
					rng.randf_range(0.5, 0.6))
			Models.spawn(world, "forest/patch-grass", _at(o, 0.5 + i, 0.5 + j) + Vector3(0.25, 0, 0.2), 0.0, 0.35)


static func _piece_woodcutters(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "forest/tent", _at(o, 0.5, 0.45), 0.35, 0.55)
	main.add_ambient("fire", _at(o, 0.8, 1.5))
	for a in 6:
		var ang := a * TAU / 6.0
		Models.spawn(world, "castle/rocks-small", _at(o, 0.8, 1.5) + Vector3(cos(ang) * 0.17, 0, sin(ang) * 0.17), ang,
				0.09)
	for k in 3:
		Models.spawn(world, "castle/tree-log", _at(o, 1.4 + k * 0.12, 0.6), PI / 2.0, 0.55)
	Models.spawn(world, "castle/tree-log", _at(o, 1.52, 0.6) + Vector3(0, 0.13, 0), PI / 2.0, 0.55)
	Models.spawn(world, "castle/tree-trunk", _at(o, 1.6, 1.4), 0.0, 0.7)


static func _piece_range(_main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "forest/target", _at(o, 0.6, 0.3), 0.0, 0.75)
	Models.spawn(world, "forest/target", _at(o, 1.5, 0.3), 0.0, 0.75)
	Models.spawn(world, "forest/character-archer", _at(o, 1.0, 0.85), PI, 0.6)
	Models.spawn(world, "forest/flag", _at(o, 1.88, 0.7), 0.0, 0.55)


static func _piece_watch(_main, world: Node3D, o: Vector2i, _rng) -> void:
	var p := _at(o, 0.5, 0.45)
	Models.spawn(world, "forest/building-structure", p, 0.0, 0.55)
	Models.spawn(world, "forest/building-platform", p + Vector3(0, 0.3, 0), 0.0, 0.48)
	Models.spawn(world, "forest/building-roof", p + Vector3(0, 0.55, 0), 0.0, 0.48)
	Models.spawn(world, "forest/ladder", p + Vector3(-0.1, 0, 0.32), 0.0, 0.5)


static func _piece_rocks(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "forest/rocks-high", _at(o, 0.5, 0.5) + Vector3(0, 0.3, 0), 0.0, 0.7)
	Models.spawn(world, "forest/rocks-low", _at(o, 1.5, 0.5), 0.6, 0.75)
	Models.spawn(world, "castle/rocks-large", _at(o, 1.0, 0.75), 0.4, 0.5)
	if BARREN.has(main.level["theme"]):
		Models.spawn(world, "td/detail-crystal", _at(o, 1.6, 0.8), 0.0, 0.8)
	else:
		Models.spawn(world, "forest/tree", _at(o, 0.2, 0.3), 0.0, 0.5)


static func _piece_grove(main, world: Node3D, o: Vector2i, rng) -> void:
	var trees := _trees(main)
	for i in 2:
		for j in 2:
			var tree: Array = trees[rng.randi() % trees.size()]
			var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			Models.spawn(world, tree[0], _at(o, 0.5 + i, 0.5 + j) + off, rng.randf() * TAU,
					rng.randf_range(tree[1], tree[2]))
			if rng.randf() < 0.6:
				Models.spawn(world, "forest/plant", _at(o, 0.2 + i, 0.8 + j), rng.randf() * TAU, 0.5)


## Cercle de pierres levées autour d'un cristal.
static func _piece_stones(_main, world: Node3D, o: Vector2i, _rng) -> void:
	var c := _at(o, 1.5, 1.5)
	for k in 8:
		var a := k * TAU / 8.0
		Kit.box(world, Vector3(0.18, 0.55, 0.12), c + Vector3(cos(a) * 1.05, 0.27, sin(a) * 1.05),
				Color(0.55, 0.55, 0.6), Vector3(0, -a, 0))
	Kit.box(world, Vector3(0.7, 0.1, 0.4), c + Vector3(0, 0.12, 0), Color(0.5, 0.5, 0.55))
	Models.spawn(world, "td/detail-crystal-large", c + Vector3(0, 0.15, 0), 0.0, 0.7)


static func _piece_siege(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "castle/siege-ram", _at(o, 0.6, 0.6), 0.4, 0.45)
	Models.spawn(world, "castle/siege-catapult", _at(o, 1.6, 0.5), -0.3, 0.45)
	Models.spawn(world, "castle/siege-trebuchet", _at(o, 2.4, 1.2), 0.2, 0.4)
	Models.spawn(world, "forest/tent", _at(o, 1.0, 1.5), 0.6, 0.45)
	Models.spawn(world, "castle/flag-wide", _at(o, 2.7, 0.3), 0.0, 0.5)
	main.add_ambient("fire", _at(o, 1.8, 1.55))


static func _piece_abbey(_main, world: Node3D, o: Vector2i, _rng) -> void:
	var s := 0.5
	var p := _at(o, 0.55, 0.6)
	Models.spawn(world, "castle/tower-square-base", p, 0.0, s)
	Models.spawn(world, "castle/tower-square-mid-windows", p + Vector3(0, 1.01 * s, 0), 0.0, s)
	Models.spawn(world, "castle/tower-square-top-roof-high-windows", p + Vector3(0, 2.02 * s, 0), 0.0, s)
	Models.spawn(world, "castle/tower-square-base-color", _at(o, 1.4, 0.6), 0.0, 0.48)
	Models.spawn(world, "castle/tower-square-top-roof", _at(o, 1.4, 0.6) + Vector3(0, 1.01 * 0.48, 0), 0.0, 0.48)
	Models.spawn(world, "castle/wall-half", _at(o, 1.0, 1.55), 0.0, 0.45)
	Models.spawn(world, "castle/stairs-stone", _at(o, 0.55, 1.2), 0.0, 0.35)
	Models.spawn(world, "forest/patch-grass", _at(o, 1.5, 1.6), 0.0, 0.4)


## Cimetière : rangées de pierres tombales, croix et arbre mort.
static func _piece_graves(_main, world: Node3D, o: Vector2i, rng) -> void:
	for i in 4:
		for j in 2:
			var p := _at(o, 0.45 + i * 0.7, 0.55 + j * 0.85) + Vector3(rng.randf_range(-0.05, 0.05), 0, 0)
			var tilt: float = rng.randf_range(-0.15, 0.15)
			if (i + j) % 3 == 0:
				Kit.box(world, Vector3(0.05, 0.34, 0.05), p + Vector3(0, 0.17, 0), Color(0.5, 0.5, 0.52),
						Vector3(0, 0, tilt))
				Kit.box(world, Vector3(0.2, 0.05, 0.05), p + Vector3(0, 0.25, 0), Color(0.5, 0.5, 0.52),
						Vector3(0, 0, tilt))
			else:
				Kit.box(world, Vector3(0.2, 0.26, 0.06), p + Vector3(0, 0.13, 0), Color(0.58, 0.58, 0.62),
						Vector3(tilt, 0, tilt))
			Kit.box(world, Vector3(0.22, 0.02, 0.36), p + Vector3(0, 0.01, 0.2), Color(0.36, 0.3, 0.24))
	Models.spawn(world, "castle/tree-trunk", _at(o, 2.7, 0.3), 0.0, 0.8)
	for k in 3:
		Models.spawn(world, "forest/fence", _at(o, 0.5 + k, 1.95), 0.0, 0.85)


static func _piece_crystals(_main, world: Node3D, o: Vector2i, rng) -> void:
	Models.spawn(world, "td/detail-crystal-large", _at(o, 0.7, 0.7), rng.randf() * TAU, 1.0)
	Models.spawn(world, "td/detail-crystal-large", _at(o, 1.4, 1.3), rng.randf() * TAU, 0.8)
	for k in 4:
		Models.spawn(world, "td/detail-crystal", _at(o, 0.3 + k * 0.45, 1.6 - (k % 2) * 1.1), rng.randf() * TAU, 0.9)
	Models.spawn(world, "forest/rocks-low", _at(o, 1.5, 0.4), 0.3, 0.5)


## Foire : tentes, étendards et étals.
static func _piece_fair(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "forest/tent", _at(o, 0.5, 0.5), 0.2, 0.55)
	Models.spawn(world, "forest/tent", _at(o, 1.6, 0.45), -0.2, 0.5)
	Models.spawn(world, "forest/tent", _at(o, 2.5, 1.3), 1.4, 0.55)
	Models.spawn(world, "castle/flag-banner-long", _at(o, 1.1, 1.3), 0.0, 0.5)
	Models.spawn(world, "castle/flag-pennant", _at(o, 2.6, 0.3), 0.0, 0.6)
	Models.spawn(world, "td/wood-structure", _at(o, 0.6, 1.5), 0.0, 0.5)
	main.add_ambient("fire", _at(o, 1.7, 1.5))


static func _piece_ruins(_main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "castle/tower-base", _at(o, 0.6, 0.6), 0.0, 0.5)
	Models.spawn(world, "castle/wall-half", _at(o, 1.4, 0.5), 0.0, 0.5)
	Models.spawn(world, "castle/wall-corner-half", _at(o, 2.3, 0.5), 0.0, 0.5)
	Models.spawn(world, "castle/wall-half", _at(o, 2.5, 1.3), PI / 2.0, 0.5)
	Models.spawn(world, "castle/rocks-small", _at(o, 1.3, 1.4), 0.4, 0.4)
	Models.spawn(world, "castle/siege-tower-demolished", _at(o, 0.6, 1.5), 0.6, 0.35)


## Forge des Ombres : tour à cheminée, feu, boulets et râtelier.
static func _piece_forge(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "castle/tower-square-base-color", _at(o, 0.6, 0.6), 0.0, 0.55)
	Models.spawn(world, "castle/tower-square-top", _at(o, 0.6, 0.6) + Vector3(0, 1.01 * 0.55, 0), 0.0, 0.55)
	main.add_ambient("fire", _at(o, 1.5, 0.7))
	main.add_ambient("fire", _at(o, 0.6, 0.6) + Vector3(0, 1.1, 0))
	Models.spawn(world, "td/weapon-ammo-cannonball", _at(o, 1.3, 1.5), 0.0, 1.0)
	Models.spawn(world, "td/weapon-ammo-cannonball", _at(o, 1.5, 1.6), 0.0, 1.0)
	Models.spawn(world, "td/wood-structure", _at(o, 0.5, 1.5), 0.0, 0.5)
	Kit.box(world, Vector3(0.3, 0.18, 0.16), _at(o, 1.7, 1.1) + Vector3(0, 0.09, 0), Color(0.25, 0.25, 0.28))


## Portes d'Obsidienne : deux piliers sombres et une grille.
static func _piece_obsidian(_main, world: Node3D, o: Vector2i, _rng) -> void:
	for x in [0.45, 1.55]:
		var p := _at(o, x, 0.7)
		Models.spawn(world, "castle/tower-hexagon-base", p, 0.0, 0.5)
		Models.spawn(world, "castle/tower-hexagon-mid", p + Vector3(0, 1.31 * 0.5, 0), 0.0, 0.5)
		Models.spawn(world, "castle/tower-hexagon-top", p + Vector3(0, 2.62 * 0.5, 0), 0.0, 0.5)
	Models.spawn(world, "castle/metal-gate", _at(o, 1.0, 0.7), 0.0, 0.5)
	Models.spawn(world, "td/detail-crystal-large", _at(o, 1.0, 1.5), 0.0, 0.8)


static func _piece_pond(main, world: Node3D, o: Vector2i, _rng) -> void:
	var pond := _at(o, 1.0, 0.5)
	var wc := water_colors(main)
	var water := Kit.cyl(world, 0.72, 0.72, 0.012, pond + Vector3(0, 0.002, 0), wc[0].lerp(wc[1], 0.4), 24)
	water.scale = Vector3(1.0, 1.0, 0.55)
	Kit.cyl(world, 0.6, 0.6, 0.014, pond + Vector3(0, 0.004, 0), wc[1], 24).scale = Vector3(1.0, 1.0, 0.45)
	for a in 9:
		var ang := a * TAU / 9.0 + 0.3
		var rim := pond + Vector3(cos(ang) * 0.78, 0, sin(ang) * 0.45)
		Models.spawn(world, "forest/plant" if a % 3 == 0 else "td/detail-rocks", rim, ang, 0.55 if a % 3 == 0 else 0.5)


## Village sur pilotis : deux maisons sur pieux au-dessus d'une mare, et une passerelle.
static func _piece_stilts(main, world: Node3D, o: Vector2i, rng) -> void:
	var wc := water_colors(main)
	Kit.cyl(world, 1.0, 1.0, 0.012, _at(o, 1.5, 1.0) + Vector3(0, 0.002, 0), wc[0].lerp(wc[1], 0.4),
			24).scale = Vector3(1.35, 1.0, 0.8)
	for hx in [0.6, 2.3]:
		var p := _at(o, hx, 0.75)
		for dx in [-0.18, 0.18]:
			for dz in [-0.16, 0.16]:
				Kit.box(world, Vector3(0.05, 0.3, 0.05), p + Vector3(dx, 0.15, dz), WOOD)
		Kit.box(world, Vector3(0.5, 0.04, 0.44), p + Vector3(0, 0.3, 0), WOOD.darkened(0.15))
		_house(world, p + Vector3(0, 0.32, 0), 0.0 if hx < 1.0 else PI / 2.0, 0.34)
	# Passerelle de planches entre les deux maisons.
	for k in 7:
		Kit.box(world, Vector3(0.09, 0.025, 0.26), _at(o, 0.95 + k * 0.17, 0.95) + Vector3(0, 0.12, 0),
				WOOD.lightened(0.05 * (k % 2)))
	_reed_clump(world, _at(o, 0.3, 1.6), rng)
	_reed_clump(world, _at(o, 2.7, 1.7), rng)
	main.add_ambient("fire", _at(o, 1.5, 1.6))


static func _reed_clump(world: Node3D, p: Vector3, rng) -> void:
	for k in 7:
		var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.14, 0.14))
		var h: float = rng.randf_range(0.28, 0.45)
		var tilt := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
		Kit.box(world, Vector3(0.022, h, 0.022), p + off + Vector3(0, h / 2.0, 0), Color(0.42, 0.48, 0.24), tilt)
		if k % 2 == 0:
			Kit.box(world, Vector3(0.045, 0.09, 0.045), p + off + Vector3(0, h - 0.02, 0), Color(0.36, 0.22, 0.12),
					tilt)


## Roseaux au bord de l'eau.
static func _piece_reeds(main, world: Node3D, o: Vector2i, rng) -> void:
	var wc := water_colors(main)
	Kit.cyl(world, 0.7, 0.7, 0.012, _at(o, 1.0, 0.5) + Vector3(0, 0.002, 0), wc[0].lerp(wc[1], 0.5),
			20).scale = Vector3(1.0, 1.0, 0.5)
	for k in 4:
		_reed_clump(world, _at(o, 0.3 + k * 0.48, 0.3 + (k % 2) * 0.4), rng)


## Bois mort : souches, troncs couchés et champignons.
static func _piece_deadwood(_main, world: Node3D, o: Vector2i, rng) -> void:
	Models.spawn(world, "castle/tree-trunk", _at(o, 0.5, 0.5), rng.randf() * TAU, 1.2)
	Models.spawn(world, "castle/tree-log", _at(o, 1.3, 0.7), 0.6, 0.9)
	Models.spawn(world, "castle/tree-log", _at(o, 0.9, 1.5), -0.3, 0.8)
	Models.spawn(world, "castle/tree-trunk", _at(o, 1.6, 1.5), rng.randf() * TAU, 0.9)
	Models.spawn(world, "forest/rocks-low", _at(o, 0.4, 1.4), 0.2, 0.4)
	for k in 4:
		var p := _at(o, 0.7 + k * 0.25, 1.1 + (k % 2) * 0.15)
		Kit.cyl(world, 0.012, 0.012, 0.06, p + Vector3(0, 0.03, 0), Color(0.9, 0.86, 0.76), 6)
		Kit.sphere(world, 0.04, p + Vector3(0, 0.065, 0), Color(0.75, 0.3, 0.22), Vector3(1, 0.5, 1))


## Campement : deux tentes, un feu et des bûches pour s'asseoir.
static func _piece_camp(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "forest/tent", _at(o, 0.5, 0.5), 0.4, 0.5)
	Models.spawn(world, "forest/tent", _at(o, 1.5, 0.45), -0.3, 0.48)
	main.add_ambient("fire", _at(o, 1.0, 1.3))
	for a in 3:
		var ang := 0.4 + a * TAU / 3.0
		Models.spawn(world, "castle/tree-log", _at(o, 1.0, 1.3) + Vector3(cos(ang) * 0.38, 0, sin(ang) * 0.3),
				ang + PI / 2.0, 0.45)
	Models.spawn(world, "castle/flag-pennant", _at(o, 1.85, 1.6), 0.0, 0.5)


## Camp de guerre : tentes, étendards, râteliers d'armes et feux.
static func _piece_warcamp(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "forest/tent", _at(o, 0.5, 0.5), 0.2, 0.52)
	Models.spawn(world, "forest/tent", _at(o, 1.5, 0.45), 0.0, 0.52)
	Models.spawn(world, "forest/tent", _at(o, 2.5, 0.5), -0.2, 0.52)
	Models.spawn(world, "castle/flag-banner-long", _at(o, 1.0, 1.4), 0.0, 0.5)
	Models.spawn(world, "castle/flag-wide", _at(o, 2.7, 1.5), 0.0, 0.5)
	Models.spawn(world, "td/wood-structure", _at(o, 1.9, 1.5), 0.0, 0.45)
	for k in 4:
		Kit.box(world, Vector3(0.018, 0.5, 0.018), _at(o, 1.75 + k * 0.1, 1.35) + Vector3(0, 0.25, 0),
				Color(0.5, 0.5, 0.55), Vector3(0.25, 0, 0))
	main.add_ambient("fire", _at(o, 0.45, 1.5))


## Machines de siège brisées, encore fumantes.
static func _piece_wreck(main, world: Node3D, o: Vector2i, _rng) -> void:
	Models.spawn(world, "castle/siege-catapult-demolished", _at(o, 0.6, 0.6), 0.5, 0.45)
	Models.spawn(world, "castle/siege-ram-demolished", _at(o, 1.7, 1.3), -0.4, 0.45)
	Models.spawn(world, "castle/siege-ballista-demolished", _at(o, 2.5, 0.5), 0.9, 0.45)
	Models.spawn(world, "castle/rocks-small", _at(o, 1.4, 0.5), 0.3, 0.35)
	Models.spawn(world, "td/weapon-ammo-boulder", _at(o, 0.5, 1.5), 0.0, 1.0)
	main.add_ambient("fire", _at(o, 2.6, 1.5))


## Barque amarrée à un ponton, dans une anse.
static func _piece_boat(main, world: Node3D, o: Vector2i, _rng) -> void:
	var wc := water_colors(main)
	Kit.cyl(world, 1.0, 1.0, 0.012, _at(o, 1.6, 1.0) + Vector3(0, 0.002, 0), wc[0].lerp(wc[1], 0.35),
			28).scale = Vector3(1.35, 1.0, 0.85)
	Kit.cyl(world, 1.0, 1.0, 0.014, _at(o, 1.7, 1.0) + Vector3(0, 0.004, 0), wc[0], 28).scale = Vector3(0.9, 1.0, 0.5)
	# Ponton de planches.
	for k in 6:
		Kit.box(world, Vector3(0.14, 0.03, 0.3), _at(o, 0.25 + k * 0.17, 1.0) + Vector3(0, 0.1, 0),
				WOOD.lightened(0.06 * (k % 2)))
	for k in 3:
		Kit.box(world, Vector3(0.04, 0.2, 0.04), _at(o, 0.3 + k * 0.4, 1.17) + Vector3(0, 0.05, 0), WOOD.darkened(0.2))
	# Barque : coque, mât et voile.
	var b := Node3D.new()
	b.position = _at(o, 2.0, 1.0) + Vector3(0, 0.06, 0)
	b.rotation.y = 0.15
	world.add_child(b)
	Kit.box(b, Vector3(0.9, 0.12, 0.32), Vector3(0, 0.04, 0), Color(0.45, 0.28, 0.16))
	Kit.box(b, Vector3(0.8, 0.04, 0.24), Vector3(0, 0.11, 0), Color(0.6, 0.42, 0.25))
	Kit.cyl(b, 0.02, 0.02, 0.75, Vector3(0.05, 0.45, 0), WOOD)
	Kit.box(b, Vector3(0.02, 0.45, 0.4), Vector3(0.1, 0.5, 0), Color(0.92, 0.88, 0.78))
	Models.spawn(world, "castle/rocks-small", _at(o, 2.8, 0.4), 0.2, 0.35)


## Phare de la côte : tour de pierre et feu au sommet.
static func _piece_lighthouse(main, world: Node3D, o: Vector2i, _rng) -> void:
	var p := _at(o, 0.5, 0.5)
	var s := 0.36
	Models.spawn(world, "castle/tower-hexagon-base", p, 0.0, s)
	Models.spawn(world, "castle/tower-hexagon-mid", p + Vector3(0, 1.31 * s, 0), 0.0, s)
	Models.spawn(world, "castle/tower-hexagon-top", p + Vector3(0, 2.62 * s, 0), 0.0, s)
	Kit.sphere(world, 0.09, p + Vector3(0, 3.1 * s, 0), Color(1.0, 0.85, 0.45), Vector3.ONE, 2.5)
	main.add_ambient("fire", p + Vector3(0, 3.0 * s, 0))


## Colonnade de l'Ancien Royaume : colonnes debout, brisées et couchées.
static func _piece_columns(_main, world: Node3D, o: Vector2i, rng) -> void:
	for k in 4:
		var p := _at(o, 0.4 + k * 0.75, 0.45)
		var h: float = 0.75 if k % 3 != 1 else rng.randf_range(0.25, 0.4)
		Kit.box(world, Vector3(0.26, 0.06, 0.26), p + Vector3(0, 0.03, 0), STONE.darkened(0.1))
		Kit.cyl(world, 0.09, 0.1, h, p + Vector3(0, 0.06 + h / 2.0, 0), STONE, 10)
		if h > 0.5:
			Kit.box(world, Vector3(0.24, 0.06, 0.24), p + Vector3(0, 0.06 + h + 0.03, 0), STONE.darkened(0.05))
	Kit.cyl(world, 0.09, 0.09, 0.7, _at(o, 1.3, 1.45) + Vector3(0, 0.09, 0), STONE.darkened(0.05), 10,
			Vector3(0, 0.3, PI / 2.0))
	Models.spawn(world, "castle/rocks-small", _at(o, 2.4, 1.4), 0.5, 0.35)
	Models.spawn(world, "forest/patch-grass", _at(o, 0.5, 1.5), 0.0, 0.4)


## Statue d'un ancien roi sur son socle.
static func _piece_statue(_main, world: Node3D, o: Vector2i, _rng) -> void:
	var p := _at(o, 0.5, 0.5)
	var st := STONE.lightened(0.08)
	Kit.box(world, Vector3(0.42, 0.2, 0.42), p + Vector3(0, 0.1, 0), STONE.darkened(0.12))
	Kit.cyl(world, 0.08, 0.12, 0.32, p + Vector3(0, 0.36, 0), st, 8)
	Kit.sphere(world, 0.075, p + Vector3(0, 0.58, 0), st)
	Kit.cyl(world, 0.08, 0.06, 0.06, p + Vector3(0, 0.66, 0), Color(0.78, 0.66, 0.3), 6)
	Kit.box(world, Vector3(0.03, 0.42, 0.03), p + Vector3(0.14, 0.38, 0.04), st, Vector3(0, 0, -0.15))
	Kit.box(world, Vector3(0.12, 0.025, 0.03), p + Vector3(0.12, 0.47, 0.04), st)


## Mausolée : petite chapelle funéraire entourée de tombes.
static func _piece_mausoleum(_main, world: Node3D, o: Vector2i, rng) -> void:
	var p := _at(o, 1.0, 0.65)
	Models.spawn(world, "castle/tower-square-base-color", p, 0.0, 0.5)
	Models.spawn(world, "castle/tower-square-roof", p + Vector3(0, 1.01 * 0.5, 0), 0.0, 0.5)
	Models.spawn(world, "castle/stairs-stone", p + Vector3(0, 0, 0.45), 0.0, 0.3)
	for k in 3:
		var g := _at(o, 0.35 + k * 0.65, 1.6) + Vector3(rng.randf_range(-0.05, 0.05), 0, 0)
		Kit.box(world, Vector3(0.18, 0.24, 0.05), g + Vector3(0, 0.12, 0), STONE,
				Vector3(0, 0, rng.randf_range(-0.12, 0.12)))
	Models.spawn(world, "castle/tree-trunk", _at(o, 0.25, 0.3), 0.0, 0.8)
