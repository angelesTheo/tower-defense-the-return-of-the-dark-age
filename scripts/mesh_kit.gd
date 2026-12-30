## Formes simples en couleur unie : bulles du chaudron, repères de l'éditeur.
extends RefCounted

static var _mats := {}

## Formes partagées : deux appels avec les mêmes dimensions réutilisent le même mesh
## (moins de mémoire, et le décor fixe peut être regroupé, voir MapBuilder._batch_static).
static var _meshes := {}


static func mat(c: Color, emission := 0.0) -> StandardMaterial3D:
	var key := "%s/%s" % [c.to_html(), emission]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.85
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = emission
		_mats[key] = m
	return _mats[key]


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot := Vector3.ZERO,
		emission := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c, emission)
	mi.position = pos
	mi.rotation = rot
	if c.a < 1.0:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var key := ["box", size]
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _add(parent, _meshes[key], pos, c, rot)


static func sphere(parent: Node3D, r: float, pos: Vector3, c: Color, squash := Vector3.ONE,
		emission := 0.0) -> MeshInstance3D:
	var key := ["sphere", r]
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 10
		m.rings = 6
		_meshes[key] = m
	var mi := _add(parent, _meshes[key], pos, c, Vector3.ZERO, emission)
	mi.scale = squash
	return mi
