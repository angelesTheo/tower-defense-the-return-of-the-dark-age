## Petite boîte à outils pour construire des modèles low-poly en code
## (couleurs unies, sans texture : l'image reste nette à toutes les tailles).
extends RefCounted

static var _mats := {}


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


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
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
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, m, pos, c, rot)


## Cylindre (ou cône si r_top = 0) posé par sa base à "pos".
static func cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, pos: Vector3, c: Color, sides := 12, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	var mi := _add(parent, m, pos, c, rot)
	if rot == Vector3.ZERO:
		mi.position.y += h / 2.0
	return mi


static func sphere(parent: Node3D, r: float, pos: Vector3, c: Color, squash := Vector3.ONE, emission := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 6
	var mi := _add(parent, m, pos, c, Vector3.ZERO, emission)
	mi.scale = squash
	return mi


## Toit à deux pans (prisme) posé par sa base à "pos".
static func roof(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot_y := 0.0) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return _add(parent, m, pos + Vector3(0, size.y / 2.0, 0), c, Vector3(0, rot_y, 0))


## Ombre "pastille" sous un objet : un disque sombre translucide, net et sans
## artefacts (les ombres temps réel produisent du grain sur certaines cartes).
static func blob(parent: Node3D, radius: float, pos := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = 0.005
	m.radial_segments = 20
	m.rings = 1
	return _add(parent, m, pos + Vector3(0, 0.012, 0), Color(0.05, 0.08, 0.05, 0.32))
