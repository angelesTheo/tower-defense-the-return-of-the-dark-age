## Petites animations de décor qui rendent la carte vivante : feu de camp, fumée, lueur d'un foyer.
extends Node3D

const Models := preload("res://scripts/models.gd")

## Bouffées d'une colonne de fumée.
const BOUFFEES := 9

static var _colonne: ArrayMesh
static var _fumees := {}

var kind := "fire"

var _t := 0.0
var _light: OmniLight3D
var _force := 0.0


func setup(ambient_kind: String) -> void:
	kind = ambient_kind
	_t = Models.visual_rng.randf() * 10.0
	match kind:
		"fire":
			Models.spawn(self, "decor/feu_de_camp")
			var f := Models.spawn(self, "decor/flammes")
			for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_eclairer(1.7, 1.1, 0.3)
			fumee(self, Vector3(0, 0.2, 0), 0.75, Color(0.66, 0.64, 0.62, 0.30))
		"glow":
			_eclairer(2.0, 1.3, 0.1)
		"smoke":
			fumee(self, Vector3.ZERO, 1.25, Color(0.30, 0.28, 0.29, 0.50))


func _eclairer(portee: float, force: float, y: float) -> void:
	_force = force
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.56, 0.22)
	_light.omni_range = portee
	_light.light_energy = force
	_light.light_specular = 0.2
	_light.position.y = y
	add_child(_light)


## Fumée animée par la carte graphique seule. "reglages" : autres valeurs de assets/matieres/fumee.gdshader.
static func fumee(parent: Node3D, pos: Vector3, taille: float, couleur: Color, reglages := {}) -> MeshInstance3D:
	var cle := [couleur, reglages]
	if not _fumees.has(cle):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/matieres/fumee.gdshader")
		m.set_shader_parameter("bruits", preload("res://assets/matieres/bruit.png"))
		m.set_shader_parameter("couleur", couleur)
		for r in reglages:
			m.set_shader_parameter(r, reglages[r])
		_fumees[cle] = m
	var mi := MeshInstance3D.new()
	mi.mesh = _bouffees()
	mi.material_override = _fumees[cle]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3.ONE * taille
	parent.add_child(mi)
	return mi


static func _bouffees() -> ArrayMesh:
	if _colonne == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in BOUFFEES:
			for coin in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_normal(Vector3.UP)
				st.set_uv(coin)
				st.set_uv2(Vector2(float(k) / BOUFFEES, k))
				st.add_vertex(Vector3(coin.x - 0.5, 0, coin.y - 0.5) * 0.1)
		_colonne = st.commit()
		# Le shader déplace les bouffées : sans ce volume, elles disparaîtraient au bord de l'écran.
		_colonne.custom_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2.4, 2.4, 2))
	return _colonne


func _process(delta: float) -> void:
	if _light == null:
		return
	_t += delta
	_light.light_energy = _force * (0.92 + 0.13 * sin(_t * 13.0) + 0.08 * sin(_t * 31.0))
