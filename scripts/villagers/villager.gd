## Un villageois : son apparence, sa marche, et l'arbre de comportement LimboAI qui le guide.
extends Node3D

const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")
const DangerCheck := preload("res://scripts/villagers/bt_danger.gd")
const PickSpot := preload("res://scripts/villagers/bt_pick_spot.gd")
const Walk := preload("res://scripts/villagers/bt_walk.gd")
const Hide := preload("res://scripts/villagers/bt_hide.gd")

const TUNICS := [Color(0.62, 0.42, 0.24), Color(0.45, 0.52, 0.3), Color(0.7, 0.58, 0.36)]
const WALK_SPEED := 0.45
const RUN_SPEED := 1.6

var village
var spot := Vector3.ZERO

var _body: Node3D
var _path := PackedVector3Array()
var _next := 0
var _t := 0.0


func setup(village_node, index: int) -> void:
	village = village_node
	position = village.gate
	_build_look(TUNICS[index % TUNICS.size()])
	var player := BTPlayer.new()
	player.set_scene_root_hint(self)
	player.behavior_tree = _build_tree()
	add_child(player)


## Danger : courir à la porte et se cacher. Sinon : choisir un coin, y aller, souffler.
func _build_tree() -> BehaviorTree:
	var flee := BTSequence.new()
	flee.add_child(DangerCheck.new())
	flee.add_child(Walk.new(true))
	flee.add_child(Hide.new())
	var stroll := BTSequence.new()
	stroll.add_child(PickSpot.new())
	stroll.add_child(Walk.new(false))
	var pause := BTRandomWait.new()
	pause.min_duration = 1.0
	pause.max_duration = 4.0
	stroll.add_child(pause)
	var root := BTDynamicSelector.new()
	root.add_child(flee)
	root.add_child(stroll)
	var tree := BehaviorTree.new()
	tree.set_root_task(root)
	return tree


func _build_look(tunic: Color) -> void:
	Kit.blob(self, 0.1)
	_body = Node3D.new()
	_body.scale = Vector3.ONE * 0.8
	add_child(_body)
	Kit.box(_body, Vector3(0.09, 0.14, 0.07), Vector3(0, 0.07, 0), Color(0.33, 0.25, 0.18))
	Kit.box(_body, Vector3(0.17, 0.2, 0.12), Vector3(0, 0.23, 0), tunic)
	Kit.sphere(_body, 0.075, Vector3(0, 0.4, 0), Color(0.93, 0.76, 0.6))
	# Chapeau de paille : on ne les confond ni avec les soldats ni avec les squelettes.
	Kit.cyl(_body, 0.13, 0.13, 0.015, Vector3(0, 0.44, 0), Color(0.9, 0.78, 0.42))
	Kit.cyl(_body, 0.05, 0.075, 0.06, Vector3(0, 0.455, 0), Color(0.86, 0.72, 0.36))


func go_to(target: Vector3) -> bool:
	_path = village.path_to(position, target)
	_next = 1
	return _path.size() > 1


## Avance le long du trajet ; vrai une fois arrivé.
func advance(delta: float, running: bool) -> bool:
	var move := (RUN_SPEED if running else WALK_SPEED) * delta
	while move > 0.0 and _next < _path.size():
		var to := Vector3(_path[_next].x, position.y, _path[_next].z)
		var gap := to - position
		if gap.length() <= move:
			move -= gap.length()
			position = to
			_next += 1
		else:
			position += gap.normalized() * move
			rotation.y = lerp_angle(rotation.y, atan2(gap.x, gap.z), minf(1.0, delta * 10.0))
			move = 0.0
	# Petits pas sautillants, plus vifs en courant.
	_t += delta * (16.0 if running else 8.0)
	_body.position.y = absf(sin(_t)) * (0.04 if running else 0.02)
	return _next >= _path.size()


func random() -> RandomNumberGenerator:
	return Models.visual_rng
