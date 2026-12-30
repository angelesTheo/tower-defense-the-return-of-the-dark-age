## Chargement des modèles 3D et de leurs matériaux.
## Presque tout le jeu partage un seul matériau : une planche de matières peintes (bois, pierre,
## chaume…), voir assets/matieres/matiere.gdshader et tools/graphismes/.
extends RefCounted

const FEUILLES := preload("res://assets/matieres/feuilles.png")
const COULEURS := preload("res://assets/matieres/couleurs.png")
const RELIEFS := preload("res://assets/matieres/reliefs.png")

## Matériaux reconnus par leur nom dans les fichiers .glb : [shader, réglages].
const MATERIAUX := {
	"matiere": ["matiere", {}],
	"feuillage": ["feuillage", {}],
	"resineux": ["feuillage", {"persistant": 1.0}],
	"fleuri": ["feuillage", {"fleurs": 1.0}],
	"personnage": ["personnage", {}],
	"spectre": ["spectre", {}],
	# Ombres des chefs vaincus : le même linceul, presque noir, au liseré violet.
	"ombre": ["spectre", {"ombre": 1.0}],
}

## Shaders qui animent des personnages : ils lisent leurs poses dans cette texture (voir figurine.gd).
const GESTES := preload("res://assets/models/personnages/gestes.res")
const ANIMES := ["personnage", "spectre", "fantome", "fantome_fond"]

## Tirages purement visuels (animations décalées, rotations, étincelles) : séparés des
## tirages du jeu (critiques, étourdissements), pour que l'affichage ne change jamais
## le déroulement d'une partie.
static var visual_rng := RandomNumberGenerator.new()
static var _cache := {}
static var _materiaux := {}


## Instancie "td/tile-straight" ou "castle/wall" sous "parent".
static func spawn(parent: Node3D, model: String, pos := Vector3.ZERO, rot_y := 0.0, scale := 1.0) -> Node3D:
	var n: Node3D = scene(model).instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	return n


static func scene(model: String) -> PackedScene:
	if not _cache.has(model):
		var s: PackedScene = load("res://assets/models/%s.glb" % model)
		var racine := s.instantiate()
		habiller(racine)
		racine.free()
		_cache[model] = s
	return _cache[model]


## Donne aux surfaces d'un modèle les matériaux partagés du jeu, d'après leur nom.
static func habiller(racine: Node) -> void:
	var meshes := racine.find_children("*", "MeshInstance3D", true, false)
	if racine is MeshInstance3D:
		meshes.append(racine)
	for mi: MeshInstance3D in meshes:
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and MATERIAUX.has(m.resource_name):
				mi.mesh.surface_set_material(i, materiau(m.resource_name))


static func materiau(nom: String) -> ShaderMaterial:
	if not _materiaux.has(nom):
		var m := _nouveau(MATERIAUX[nom][0])
		if nom == "spectre" or nom == "ombre":
			m = _deux_passages(m)
		m.resource_name = nom
		for cle in MATERIAUX[nom][1]:
			(m.next_pass if m.next_pass else m).set_shader_parameter(cle, MATERIAUX[nom][1][cle])
		_materiaux[nom] = m
	return _materiaux[nom]


## Bulle d'un bouclier de runes.
static func materiau_bulle() -> ShaderMaterial:
	if not _materiaux.has("bulle"):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/matieres/bulle.gdshader")
		m.set_shader_parameter("bruits", load("res://assets/matieres/bruit.png"))
		_materiaux["bulle"] = m
	return _materiaux["bulle"]


## Rend un modèle translucide, dans la teinte demandée : aperçu d'une tour ou d'un objet à poser.
static func fantome(racine: Node, teinte: Color) -> void:
	if not _materiaux.has("fantome"):
		_materiaux["fantome"] = _deux_passages(_nouveau("fantome"))
		_materiaux["fantome_feuilles"] = _nouveau("fantome_feuilles")
	_materiaux["fantome"].next_pass.set_shader_parameter("teinte", teinte)
	_materiaux["fantome_feuilles"].set_shader_parameter("teinte", teinte)
	for mi: MeshInstance3D in racine.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as ShaderMaterial
			var feuilles := m != null and m.shader.resource_path.ends_with("/feuillage.gdshader")
			mi.set_surface_override_material(i, _materiaux["fantome_feuilles" if feuilles else "fantome"])


## Objet translucide : la profondeur d'abord, pour ne pas voir l'intérieur du modèle.
static func _deux_passages(m: ShaderMaterial) -> ShaderMaterial:
	var fond := _nouveau("fantome_fond")
	fond.next_pass = m
	m.render_priority = 1
	return fond


static func _nouveau(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/matieres/%s.gdshader" % shader)
	if shader in ["feuillage", "fantome_feuilles"]:
		m.set_shader_parameter("feuilles", FEUILLES)
	else:
		m.set_shader_parameter("couleurs", COULEURS)
		m.set_shader_parameter("reliefs", RELIEFS)
	if shader in ANIMES:
		m.set_shader_parameter("gestes", GESTES)
	return m
