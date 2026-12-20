## Petites animations de décor qui rendent la carte vivante (feu de camp et fumée).
extends Node3D

const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")

var kind := "fire"

var _t := 0.0
var _flames: Array = []
var _light: OmniLight3D
var _smoke: Array = []


func setup(ambient_kind: String) -> void:
	kind = ambient_kind
	_t = Models.visual_rng.randf() * 10.0
	if kind == "fire":
		for k in 3:
			var a := k * TAU / 3.0
			Kit.cyl(self, 0.0, 0.03, 0.12, Vector3(cos(a) * 0.04, 0, sin(a) * 0.04), Color(0.45, 0.28, 0.15), 6,
					Vector3(0, a, deg_to_rad(70)))
		for k in 3:
			var f := Kit.cyl(self, 0.0, 0.06 - k * 0.012, 0.18 - k * 0.03, Vector3((k - 1) * 0.025, 0.01, 0),
					[Color(1.0, 0.45, 0.1), Color(1.0, 0.7, 0.15), Color(1.0, 0.9, 0.5)][k], 6)
			f.material_override = Kit.mat(f.material_override.albedo_color, 2.0)
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_flames.append(f)
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.6, 0.25)
		_light.omni_range = 0.9
		_light.light_energy = 0.4
		_light.position = Vector3(0, 0.25, 0)
		add_child(_light)
		for k in 4:
			var puff := Kit.sphere(self, 0.05, Vector3.ZERO, Color(0.75, 0.75, 0.75, 0.45))
			_smoke.append([puff, k / 4.0])


func _process(delta: float) -> void:
	_t += delta
	for i in _flames.size():
		var f: Node3D = _flames[i]
		var s := 1.0 + 0.18 * sin(_t * (11.0 + i * 3.0) + i)
		f.scale = Vector3(1.0, s, 1.0)
	if _light:
		_light.light_energy = 0.38 + 0.08 * sin(_t * 13.0) + 0.04 * sin(_t * 31.0)
	for p in _smoke:
		var phase: float = fmod(_t * 0.35 + p[1], 1.0)
		var puff: Node3D = p[0]
		puff.position = Vector3(sin(phase * 5.0 + p[1] * 9.0) * 0.06 + phase * 0.12, 0.25 + phase * 0.9, 0)
		puff.scale = Vector3.ONE * (0.6 + phase * 1.8)
		puff.visible = phase < 0.92
