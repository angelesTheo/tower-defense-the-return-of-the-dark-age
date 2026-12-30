## Effets visuels : poussière d'un impact, brume de poison, éclair, pièces gagnées, chantier d'une tour.
extends Node3D

const Models := preload("res://scripts/models.gd")

## Nuages : [teinte, durée, rayon en mètres (0 = rayon de l'effet, donné par "value"), lumière propre,
## force du cercle au sol].
const NUAGES := {
	"blast": [Color(0.74, 0.62, 0.47, 0.75), 0.9, 0.0, 0.0, 0.8],
	"boulet": [Color(0.52, 0.49, 0.47, 0.80), 0.9, 0.0, 0.0, 0.8],
	"poison": [Color(0.46, 0.80, 0.14, 0.66), 1.2, 0.0, 0.35, 1.0],
	"strike": [Color(1.0, 0.92, 0.72, 0.75), 0.35, 0.20, 0.5, 0.0],
	"build": [Color(0.78, 0.68, 0.53, 0.70), 1.0, 0.75, 0.0, 0.0],
	"grave": [Color(0.42, 0.34, 0.26, 0.80), 0.9, 0.42, 0.0, 0.0],
	"mist": [Color(0.72, 0.86, 0.84, 0.75), 1.1, 0.55, 0.25, 0.0],
	"power": [Color(1, 1, 1, 0.22), 0.8, 0.0, 0.6, 1.0],
}

const BOUFFEES := 14

## Demi-largeur du trait de l'éclair, et sa couleur (au-delà de 1 : il rayonne).
const LARGEUR_ECLAIR := 0.016
const COULEUR_ECLAIR := Color(1.5, 2.1, 3.2)

static var _nuage: ArrayMesh
static var _mat_eclair: StandardMaterial3D

var kind := "blast"
var value := 0

## Pouvoir d'un chef : couleur du cercle.
var tint := Color.WHITE
var main

## Éclair : points 3D (dans le repère de la scène) à relier.
var points: Array = []

var _t := 0.0
var _duration := 0.6
var _rayon := 0.0
var _lueur := 0.0
var _cercle := 1.0
var _visuel: Node3D


func _ready() -> void:
	match kind:
		"bolt":
			_duration = 0.22
			_visuel = _mesh(_ruban())
		"coin":
			_duration = 0.8
			_visuel = _gain("+%d" % value, Color(1, 0.85, 0.2))
		"theft":
			_duration = 1.2
			_visuel = _gain("-%d" % value, Color(1, 0.35, 0.2))
		_:
			var n: Array = NUAGES[kind]
			_duration = n[1]
			_rayon = n[2] if n[2] > 0.0 else value / 40.0
			_lueur = n[3]
			_cercle = n[4]
			_visuel = _mesh(_bouffees())
			var teinte: Color = n[0]
			_visuel.set_instance_shader_parameter(&"teinte", Color(tint, teinte.a) if kind == "power" else teinte)
			# Le shader écarte les bouffées du centre : sans cette marge, elles disparaîtraient au bord de l'écran.
			_visuel.extra_cull_margin = 2.0
			_avancer()


func _mesh(forme: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forme
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Un cercle au sol et une poignée de bouffées, que le shader écarte et dissipe.
static func _bouffees() -> ArrayMesh:
	if _nuage == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(-1, BOUFFEES):
			for coin in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_normal(Vector3.UP)
				st.set_uv(coin)
				st.set_uv2(Vector2(fmod(k * 0.618 + 1.0, 1.0), k))
				st.add_vertex(Vector3(coin.x - 0.5, 0.1, coin.y - 0.5))
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/matieres/bouffee.gdshader")
		m.set_shader_parameter("bruits", preload("res://assets/matieres/bruit.png"))
		st.set_material(m)
		_nuage = st.commit()
	return _nuage


## Ligne brisée lumineuse qui zigzague de point en point, tournée vers la caméra.
func _ruban() -> ArrayMesh:
	var rng := Models.visual_rng
	var vue: Vector3 = main.camera.global_basis.z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(1, points.size()):
		var a: Vector3 = points[k - 1]
		var b: Vector3 = points[k]
		var avant := a
		for j in range(1, 7):
			var p := a.lerp(b, j / 6.0)
			if j < 6:
				p += Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.06, 0.06), rng.randf_range(-0.08, 0.08))
			var cote := (p - avant).cross(vue).normalized() * LARGEUR_ECLAIR * (1.0 if k == 1 else 0.7)
			for v in [avant - cote, avant + cote, p + cote, avant - cote, p + cote, p - cote]:
				st.add_vertex(v)
			avant = p
	if _mat_eclair == null:
		_mat_eclair = StandardMaterial3D.new()
		_mat_eclair.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_eclair.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_eclair.albedo_color = COULEUR_ECLAIR
	st.set_material(_mat_eclair)
	return st.commit()


## Or gagné ou volé, qui s'élève au-dessus de l'ennemi.
func _gain(text: String, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 44
	l.outline_size = 12
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_modulate = Color(0.25, 0.15, 0.0)
	l.position.y = 0.7
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta / _duration
	if _t >= 1.0:
		queue_free()
	elif kind == "bolt":
		# L'éclair vacille avant de s'éteindre.
		_visuel.visible = _t < 0.35 or fmod(_t * 9.0, 1.0) > 0.4
	elif kind == "coin" or kind == "theft":
		_visuel.position.y = 0.7 + _t * 0.6
		(_visuel as Label3D).modulate.a = 1.0 - _t
		(_visuel as Label3D).outline_modulate.a = 1.0 - _t
	else:
		_avancer()


func _avancer() -> void:
	var nuage := Vector4(_t, _rayon, _lueur * (1.0 - _t), _cercle)
	(_visuel as MeshInstance3D).set_instance_shader_parameter(&"nuage", nuage)
