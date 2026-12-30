## Un villageois : son apparence, sa marche, et l'arbre de comportement LimboAI qui le guide.
extends Node3D

const Figurine := preload("res://scripts/figurine.gd")
const Models := preload("res://scripts/models.gd")
const DangerCheck := preload("res://scripts/villagers/bt_danger.gd")
const PickSpot := preload("res://scripts/villagers/bt_pick_spot.gd")
const Walk := preload("res://scripts/villagers/bt_walk.gd")
const Hide := preload("res://scripts/villagers/bt_hide.gd")

const MODELES := ["paysan", "paysanne", "marchand", "moine", "servant"]
const TAILLE := 1.15
const WALK_SPEED := 0.45
const RUN_SPEED := 1.6

var village
var spot := Vector3.ZERO

var _figure: Figurine
var _path := PackedVector3Array()
var _next := 0
var _immobile := 0.0


func setup(village_node, index: int) -> void:
	village = village_node
	position = village.gate
	_figure = Figurine.creer(self, MODELES[index % MODELES.size()], Vector3.ZERO, 0.0, TAILLE)
	_figure.jouer("repos")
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
	var geste := "fuite" if running else "marche"
	_figure.cadence = (RUN_SPEED if running else WALK_SPEED) / (Figurine.allure(geste) * TAILLE)
	_figure.jouer(geste)
	_immobile = 0.0
	return _next >= _path.size()


## Dès qu'il cesse d'avancer, le villageois reprend une pose tranquille.
func _process(delta: float) -> void:
	_immobile += delta
	if _immobile > 0.1:
		_figure.cadence = 1.0
		_figure.jouer("repos")


func random() -> RandomNumberGenerator:
	return Models.visual_rng
