## Effets visuels : onde d'impact du rocher, pièces gagnées, poussière de construction.
extends Node3D

const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")

var kind := "blast"
var value := 0
var main

## Éclair : points 3D (dans le repère de la scène) à relier.
var points: Array = []

var _t := 0.0
var _duration := 0.6
var _node: Node3D
var _mat: StandardMaterial3D


func _ready() -> void:
	match kind:
		"bolt":
			_duration = 0.22
			var im := ImmediateMesh.new()
			_mat = StandardMaterial3D.new()
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mat.albedo_color = Color(0.7, 0.9, 1.0, 1.0)
			_mat.emission_enabled = true
			_mat.emission = Color(0.5, 0.8, 1.0)
			# Ligne brisée qui zigzague entre chaque point, tracée deux fois
			# (légèrement décalée) pour paraître plus épaisse.
			im.surface_begin(Mesh.PRIMITIVE_LINES, _mat)
			for pass_i in 2:
				for k in range(1, points.size()):
					var a: Vector3 = points[k - 1]
					var b: Vector3 = points[k]
					var prev := a
					for j in range(1, 6):
						var p := a.lerp(b, j / 5.0)
						if j < 5:
							var rng := Models.visual_rng
							p += Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.06, 0.06), rng.randf_range(-0.08, 0.08))
						var off := Vector3(0, 0.015 * pass_i, 0)
						im.surface_add_vertex(prev + off)
						im.surface_add_vertex(p + off)
						prev = p
			im.surface_end()
			var mi := MeshInstance3D.new()
			mi.mesh = im
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_node = mi
		"coin":
			var l := Label3D.new()
			l.text = "+%d" % value
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.font_size = 44
			l.outline_size = 12
			l.pixel_size = 0.006
			l.modulate = Color(1, 0.85, 0.2)
			l.outline_modulate = Color(0.25, 0.15, 0.0)
			l.position.y = 0.7
			add_child(l)
			_node = l
			_duration = 0.8
		_:
			var m := CylinderMesh.new()
			m.top_radius = 1.0
			m.bottom_radius = 1.0
			m.height = 0.04
			m.radial_segments = 32
			var mi := MeshInstance3D.new()
			mi.mesh = m
			_mat = StandardMaterial3D.new()
			_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.albedo_color = {"blast": Color(0.85, 0.7, 0.5, 0.5), "poison": Color(0.45, 0.95, 0.3, 0.55),
					"strike": Color(1.0, 0.95, 0.7, 0.8)}.get(kind, Color(1, 1, 1, 0.5))
			mi.material_override = _mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position.y = 0.05
			add_child(mi)
			_node = mi
			if kind == "strike":
				_duration = 0.25
				mi.position.y = 0.3


func _process(delta: float) -> void:
	_t += delta / _duration
	if _t >= 1.0:
		queue_free()
		return
	var a := 1.0 - _t
	if kind == "bolt":
		_mat.albedo_color.a = a
		return
	if kind == "coin":
		_node.position.y = 0.7 + _t * 0.6
		(_node as Label3D).modulate.a = a
		(_node as Label3D).outline_modulate.a = a
	else:
		var size := 0.6
		if kind == "blast" or kind == "poison":
			size = float(value) / 40.0
		elif kind == "strike":
			size = 0.3
		var r := size * (0.3 + 0.7 * _t)
		_node.scale = Vector3(r, 1, r)
		_mat.albedo_color.a = 0.5 * a
