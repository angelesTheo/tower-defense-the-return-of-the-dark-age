## Villageois qui flânent près du château pendant la préparation, courent s'y abriter quand une
## vague arrive, puis ressortent. Décor vivant, sans effet sur la partie.
## Leurs décisions sont un arbre de comportement LimboAI ; leurs trajets suivent un maillage de
## navigation calculé par Recast (intégré à Godot), qui contourne tours, eau et décor.
extends Node3D

const VillagerScript := preload("res://scripts/villagers/villager.gd")
const COUNT := 5

## Distance maximale de promenade autour de la porte du château, en cases.
const STROLL := 4
const CELL := 0.05
const AGENT_RADIUS := 0.15

var main
var gate := Vector3.ZERO

var _map := RID()
var _region := RID()
var _mesh: NavigationMesh
var _known_towers := -1


static func available() -> bool:
	return ClassDB.class_exists("BTPlayer")


func setup(main_node) -> void:
	main = main_node
	var gate_tile := _gate_tile()
	if gate_tile.x < 0:
		return
	gate = main.tile_3d(gate_tile)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, CELL)
	NavigationServer3D.map_set_cell_height(_map, CELL)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	_mesh = NavigationMesh.new()
	_mesh.cell_size = CELL
	_mesh.cell_height = CELL
	_mesh.agent_radius = AGENT_RADIUS
	_mesh.agent_height = 0.5
	_mesh.agent_max_climb = CELL
	rebake()
	main.state_changed.connect(_on_state_changed)
	for i in COUNT:
		var v = VillagerScript.new()
		add_child(v)
		v.setup(self, i)


func _exit_tree() -> void:
	for rid in [_region, _map]:
		if rid.is_valid():
			NavigationServer3D.free_rid(rid)


func danger() -> bool:
	return main.wave_running or main.game_over


## Case libre au hasard près de la porte, ou la porte s'il n'y en a pas.
func random_spot(rng: RandomNumberGenerator) -> Vector3:
	var home := Vector2i(floori(gate.x), floori(gate.z))
	var free := []
	for x in range(home.x - STROLL, home.x + STROLL + 1):
		for y in range(home.y - STROLL, home.y + STROLL + 1):
			var t := Vector2i(x, y)
			if _walkable(t) and not main.path_tiles.has(t):
				free.append(t)
	if free.is_empty():
		return gate
	return main.tile_3d(free[rng.randi() % free.size()]) \
			+ Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))


func path_to(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_map, from, to, true)


## Recalcule les zones où l'on peut marcher (au départ, puis à chaque tour posée ou vendue).
func rebake() -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	var faces := PackedVector3Array()
	for x in main.COLS:
		for y in main.ROWS:
			if not _walkable(Vector2i(x, y)):
				continue
			var a := Vector3(x, main.GROUND_Y, y)
			var b := a + Vector3(1, 0, 0)
			var c := a + Vector3(1, 0, 1)
			var d := a + Vector3(0, 0, 1)
			faces.append_array([a, b, c, a, c, d])
	source.add_faces(faces, Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(_mesh, source)
	NavigationServer3D.region_set_navigation_mesh(_region, _mesh)


func _walkable(t: Vector2i) -> bool:
	return main.in_map(t) and not main.blocked.has(t) and not main.towers.has(t)


## Dernière case de route avant le château.
func _gate_tile() -> Vector2i:
	if main.level["lanes"].is_empty():
		return Vector2i(-1, -1)
	var tiles: Array = main.Levels.polyline_tiles(main.level["lanes"][0])
	for i in range(tiles.size() - 1, -1, -1):
		if main.in_map(tiles[i]) and not main.blocked.has(tiles[i]):
			return tiles[i]
	return Vector2i(-1, -1)


func _on_state_changed() -> void:
	if main.towers.size() != _known_towers:
		_known_towers = main.towers.size()
		rebake()
