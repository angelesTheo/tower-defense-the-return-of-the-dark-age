## Repères tracés au sol : la case visée, la portée d'une tour, et la case conseillée par le tutoriel.
extends Node3D

const COULEUR_PORTEE := Color(1.0, 0.96, 0.80, 0.95)
const COULEUR_CONSEIL := Color(1.0, 0.80, 0.25)

var _case: MeshInstance3D
var _portee: MeshInstance3D
var _conseil: MeshInstance3D
var _t := 0.0


func _init() -> void:
	var carre := PlaneMesh.new()
	carre.size = Vector2.ONE
	carre.material = ShaderMaterial.new()
	carre.material.shader = preload("res://assets/matieres/repere.gdshader")
	_case = _repere(carre, 0.02)
	_portee = _repere(carre, 0.03)
	_portee.set_instance_shader_parameter(&"couleur", COULEUR_PORTEE)
	_conseil = _repere(carre, 0.035)


func _repere(forme: Mesh, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forme
	mi.position.y = y
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le shader agrandit le carré : sans cette marge, un grand cercle disparaîtrait au bord de l'écran.
	mi.extra_cull_margin = 8.0
	add_child(mi)
	return mi


func cacher() -> void:
	_case.visible = false
	_portee.visible = false


## Cadre autour d'une case ("pos" : son centre au niveau du sol).
func viser(pos: Vector3, couleur: Color) -> void:
	_placer(_case, pos)
	_case.set_instance_shader_parameter(&"couleur", couleur)


func portee(pos: Vector3, rayon: float) -> void:
	_placer(_portee, pos)
	_portee.set_instance_shader_parameter(&"forme", Vector2(rayon, 1.0))


## Cadre doré qui clignote (tutoriel).
func conseiller(pos: Vector3, oui: bool) -> void:
	_placer(_conseil, pos)
	_conseil.visible = oui


func _placer(mi: MeshInstance3D, pos: Vector3) -> void:
	mi.position = Vector3(pos.x, mi.position.y, pos.z)
	mi.visible = true


func _process(delta: float) -> void:
	if _conseil.visible:
		_t += delta
		_conseil.set_instance_shader_parameter(&"couleur", Color(COULEUR_CONSEIL, 0.45 + 0.55 * absf(sin(_t * 4.0))))
