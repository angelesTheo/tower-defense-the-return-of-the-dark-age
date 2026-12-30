## Construit le décor 3D de chaque niveau : relief, routes, ponts, rivières et lacs (voir
## decor/terrain.gd), herbe et forêt (decor/vegetation.gd), scènes propres au niveau,
## campement ennemi et château.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Levels := preload("res://scripts/levels.gd")
const Props := preload("res://scripts/props.gd")
const Terrain := preload("res://scripts/decor/terrain.gd")
const Paysages := preload("res://scripts/decor/paysages.gd")
const Vegetation := preload("res://scripts/decor/vegetation.gd")
const Scenes := preload("res://scripts/decor/scenes.gd")

## Case voisine dans chaque direction (E, N, W, S).
const OFFSETS := {"E": Vector2i(1, 0), "N": Vector2i(0, -1), "W": Vector2i(-1, 0), "S": Vector2i(0, 1)}

## Étendue du décor autour du plateau de jeu (hors zone constructible).
const RING_MIN := Vector2i(-6, -7)
const RING_MAX := Vector2i(27, 14)

## Paysages sans arbres vivants : souches, rochers et cristaux.
const BARREN := ["ash", "burnt", "citadel"]

## Taille (en cases) de chaque scène du décor.
const FOOT := {"mill": Vector2i(2, 2), "village": Vector2i(3, 2), "field": Vector2i(2, 2), "orchard": Vector2i(3, 2),
	"woodcutters": Vector2i(2, 2), "range": Vector2i(2, 1), "watch": Vector2i(1, 1), "rocks": Vector2i(2, 1),
	"grove": Vector2i(2, 2), "stones": Vector2i(3, 3), "siege": Vector2i(3, 2), "abbey": Vector2i(2, 2),
	"graves": Vector2i(3, 2), "crystals": Vector2i(2, 2), "fair": Vector2i(3, 2), "ruins": Vector2i(3, 2),
	"forge": Vector2i(2, 2), "obsidian": Vector2i(2, 2), "pond": Vector2i(2, 1),
	"stilts": Vector2i(3, 2), "reeds": Vector2i(2, 1), "deadwood": Vector2i(2, 2), "camp": Vector2i(2, 2),
	"warcamp": Vector2i(3, 2), "wreck": Vector2i(3, 2), "boat": Vector2i(3, 2), "lighthouse": Vector2i(1, 1),
	"columns": Vector2i(3, 2), "statue": Vector2i(1, 1), "mausoleum": Vector2i(2, 2)}

## Garnison du château (porte vers -x) : [modèle, place, cap en degrés, geste].
const GARNISON := [
	["garde", Vector3(-1.16, 0.0, -0.30), -90, "garde"], ["garde", Vector3(-1.16, 0.0, 0.30), -90, "garde"],
	["archer", Vector3(-0.72, 0.90, 0.89), -20, "arc_repos"], ["archer", Vector3(-0.80, 0.98, -0.80), -135, "arc_repos"],
	["garde", Vector3(0.34, 0.545, 0.67), 0, "garde"], ["archer", Vector3(-0.16, 0.545, 0.67), 0, "arc_repos"],
	["servant", Vector3(-0.42, 0.02, 0.28), 60, "porte"],
]

## Copies de meshes portant les matériaux recolorés (voir _mesh_with_overrides).
static var _baked_meshes := {}


static func build(main, world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = main.level["seed"]
	var outside := _outer_tiles(main)
	main.ponds.clear()
	_build_bridges(main, world)
	_build_decor(main, world, rng)
	var floors := _build_props(main, world, outside)
	var terrain := Terrain.new()
	terrain.preparer(main, outside, _waters(main) + main.ponds, is_wild(main), floors)
	main.terrain = terrain
	_build_scatter(main, world, rng)
	_build_surroundings(main, world, rng, outside)
	if is_wild(main):
		_build_enemy_camp(main, world)
	if main.in_map(main.level["castle"].position):
		_build_castle(main, world)
	_batch_static(main, world)
	_build_ground(main, world, terrain)


## Sol, falaises, eau et herbe : seulement pour les yeux, donc inutile aux tests sans affichage.
static func _build_ground(main, world: Node3D, terrain) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var theme: String = main.level["theme"]
	for zone in main.trodden:
		terrain.fouler(zone[0], zone[1], zone[2])
	terrain.rafraichir()
	var m := Paysages.materiaux_terrain(theme, terrain)
	terrain.batir(world, m[0], m[1], m[2])
	main.grass = Vegetation.semer(main, world, terrain, theme, 1.0)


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
	var node: Node3D = Props.make(main.ambients() if Props.is_alive(prop[0]) else world, prop[0])
	Props.place(node, prop)
	return node


## Comme add_prop, sur une carte déjà construite.
static func add_late_prop(main, world: Node3D, prop: Array) -> void:
	var holder := Node3D.new()
	world.add_child(holder)
	add_prop(main, holder, prop)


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


## Ponts là où la route traverse une rivière (la route elle-même est peinte sur le sol).
static func _build_bridges(main, world: Node3D) -> void:
	var rivers := {}
	for river in main.level["rivers"]:
		for t in _river_tiles(main, river):
			rivers[t] = true
	for t in main.path_tiles:
		if not rivers.has(t):
			continue
		var links: Dictionary = main.path_links.get(t, {})
		var flat: bool = links.has(t + OFFSETS["E"]) or links.has(t + OFFSETS["W"])
		Models.spawn(world, "decor/pont", _c(t), 0.0 if flat else PI / 2.0)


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


## Formes des rivières et des lacs, à creuser dans le terrain (voir Terrain.preparer).
static func _waters(main) -> Array:
	var out := []
	for river in main.level["rivers"]:
		out.append(["ligne", _river_tiles(main, river).map(func(t): return Vector2(t) + Vector2(0.5, 0.5)), 0.42])
	for r in main.level["lakes"]:
		out.append(["ovale", Vector2(r.position) + Vector2(r.size) / 2.0, r.size.x / 2.0 - 0.05, r.size.y / 2.0 - 0.05])
	return out


## Regroupe le décor immobile : toutes les copies d'un même modèle (tuiles, arbres,
## rochers…) deviennent un seul MultiMesh, dessiné en un appel au lieu d'un par copie.
## Restent à part ce qui bouge (ailes de moulin) et les détails d'herbe qui
## disparaissent quand on construit (main.tile_decor).
static func _batch_static(main, world: Node3D) -> void:
	var keep := {}
	for nodes in main.tile_decor.values():
		for n in nodes:
			keep[n] = true
	for n in main.get_tree().get_nodes_in_group("tournants"):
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


## Petits détails sur les cases libres, qui disparaissent quand on y construit.
static func _build_scatter(main, world: Node3D, rng: RandomNumberGenerator) -> void:
	var castle: Rect2i = main.level["castle"]
	for x in main.COLS:
		for y in main.ROWS:
			var t := Vector2i(x, y)
			if main.path_tiles.has(t) or main.blocked.has(t) or castle.has_point(t) or not is_wild(main):
				continue
			if rng.randf() > 0.3:
				continue
			var item: Array = Vegetation.DETAILS[rng.randi() % Vegetation.DETAILS.size()]
			var ang := rng.randf() * TAU
			var off := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.22, 0.38)
			var node := Models.spawn(world, "nature/" + item[0], _c(t) + off, rng.randf() * TAU,
					rng.randf_range(item[1], item[2]))
			main.tile_decor.get_or_add(t, []).append(node)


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
	# [modèle, distance au bord, décalage latéral, rotation, échelle, rayon de terre foulée]
	var items := [
		["tour_siege", 2.3, -1.85, 0.3, 1.0, 0.7], ["catapulte", 1.7, 1.75, 0.8, 1.1, 0.6],
		["trebuchet", 3.7, 2.0, -0.4, 1.15, 0.6],
		["pavillon_sombre", 3.8, -1.7, 0.5, 1.0, 0.7], ["tente_sombre", 2.7, 1.45, -0.3, 1.0, 0.6],
		["etendard_tenebres", 0.85, -0.85, 0.0, 1.0, 0.0], ["etendard_tenebres", 0.85, 0.85, 0.0, 1.0, 0.0],
		["pieux", 1.25, -1.25, 0.2, 1.0, 0.3], ["ratelier", 3.0, -1.1, 0.6, 0.9, 0.3], ["munitions", 1.6, 2.3, 0.2, 0.8, 0.3],
	]
	for it in items:
		var p: Vector2 = f["base"] + f["out"] * it[1] + f["side"] * it[2]
		var y: float = main.terrain.hauteur(p.x, p.y)
		# Les étendards et les râteliers restent tournés vers la caméra.
		var turn: float = 0.0 if it[0] in ["etendard_tenebres", "ratelier"] else f["rot"]
		Models.spawn(world, "decor/" + it[0], Vector3(p.x, y, p.y), it[3] + turn, it[4])
		if it[5] > 0.0:
			main.trodden.append([p, it[5], 0.85])
	var fire: Vector2 = f["base"] + f["out"] * 3.0 + f["side"] * 0.95
	var at := Vector3(fire.x, main.terrain.hauteur(fire.x, fire.y), fire.y)
	main.add_ambient("fire", at)
	main.trodden.append([fire, 0.6, 0.85])
	_garnir_camp(main, f, fire)


## Soldats des Ténèbres au campement : trois autour du feu, deux sentinelles près des étendards.
static func _garnir_camp(main, f: Dictionary, fire: Vector2) -> void:
	for k in 3:
		var a := 0.6 + k * 2.0
		var p := fire + Vector2(cos(a), sin(a)) * 0.42
		main.add_figurant(["pillard_1", "homme_armes_2", "pillard_3"][k], Vector3(p.x, main.terrain.hauteur(p.x, p.y), p.y),
				atan2(fire.x - p.x, fire.y - p.y), ["parle", "bras_croises", "repos"][k], 1.4)
	for s in [-1.0, 1.0]:
		var p: Vector2 = f["base"] + f["out"] * 1.05 + f["side"] * 0.72 * s
		main.add_figurant("homme_armes_1", Vector3(p.x, main.terrain.hauteur(p.x, p.y), p.y),
				atan2(-f["out"].x, -f["out"].y), "repos", 1.45)


## Forêt autour du plateau : dense sur les bords, avec des clairières
## (bruit de Perlin), basse au premier plan pour ne rien masquer.
static func _build_surroundings(main, world: Node3D, rng: RandomNumberGenerator, outside: Dictionary) -> void:
	if not is_wild(main):
		return
	var noise := FastNoiseLite.new()
	noise.seed = main.level["seed"]
	noise.frequency = 0.18
	var theme: String = main.level["theme"]
	for x in range(RING_MIN.x, RING_MAX.x):
		for y in range(RING_MIN.y + 1, RING_MAX.y):
			var t := Vector2i(x, y)
			if main.in_map(t) or outside.has(t):
				continue
			# Une case d'écart le long des routes et des rivières.
			var near := false
			for d in OFFSETS.values():
				if outside.get(t + d, "") in ["road", "river"]:
					near = true
			var dist: int = maxi(maxi(-x, x - (main.COLS - 1)), maxi(-y, y - (main.ROWS - 1)))
			var density := clampf(0.5 + 0.2 * dist + noise.get_noise_2d(x, y) * 0.8, 0.0, 1.0)
			if near:
				density *= 0.4
			var front: bool = y >= main.ROWS
			for k in 2:
				if rng.randf() > density * (1.0 if k == 0 else 0.55):
					continue
				var p := Vector2(x + rng.randf_range(0.15, 0.85), y + rng.randf_range(0.15, 0.85))
				var kind := Vegetation.buisson(theme) if front and y == main.ROWS else Vegetation.essence(theme, rng)
				if not main.terrain.est_plat(p.x, p.y, 0.14):
					continue
				Vegetation.planter(world, kind, Vector3(p.x, main.terrain.hauteur(p.x, p.y), p.y), rng,
						0.78 if front else 1.0)


## Château à défendre, porte tournée vers le chemin.
static func _build_castle(main, world: Node3D) -> void:
	var c: Rect2i = main.level["castle"]
	var shift: Vector2 = main.castle_shift()
	var p := Vector2(c.position) + Vector2(c.size) / 2.0 + shift
	# Sens d'arrivée de la première voie : la porte lui fait face.
	var d := Vector2i(1, 0)
	if not main.level["lanes"].is_empty():
		var lane: Array = main.level["lanes"][0]
		d = (lane[lane.size() - 1] - lane[lane.size() - 2]).sign()
	var rot := atan2(float(-d.y), float(d.x))
	Models.spawn(world, "decor/chateau", Vector3(p.x, 0.2, p.y), rot)
	for g in GARNISON:
		var place: Vector3 = Vector3(p.x, 0.2, p.y) + Basis(Vector3.UP, rot) * g[1]
		main.add_figurant(g[0], place, rot + deg_to_rad(g[2]), g[3], 1.22)
	main.trodden.append([p, 1.65, 0.9])
	main.trodden.append([p - Vector2(d) * 1.2, 0.8, 1.0])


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


## Une scène toute faite, dont "o" est la case en haut à gauche (voir decor/scenes.gd).
static func build_scene(main, world: Node3D, kind: String, o: Vector2i, rng: RandomNumberGenerator) -> void:
	Scenes.batir(main, world, kind, o, rng)
