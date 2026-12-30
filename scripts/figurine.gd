## Personnage animé : soldat, ennemi ou villageois.
## Pas de squelette Godot : le shader lit la pose dans une texture (assets/models/personnages/gestes.res,
## voir tools/graphismes/gestes.py). Ici, on choisit seulement le geste et l'image à montrer.
extends MeshInstance3D

const Models := preload("res://scripts/models.gd")
const GESTES := preload("res://assets/models/personnages/gestes.res")

## Durée du passage d'un geste à l'autre (secondes).
const FONDU := 0.18

## Silhouette élargie : vus de haut, des gens aux proportions réelles seraient des allumettes.
const CARRURE := 1.12

static var _meshes := {}
static var _catalogue := {}

## Vitesse de lecture (1 = naturelle) : suit la marche, le ralentissement, l'étourdissement.
var cadence := 1.0

## Éclair (0 à 1) quand un coup porte.
var eclair := 0.0

## Liseré coloré d'un personnage sous influence (transparent : aucun).
var lisere := Color(0, 0, 0, 0):
	set(couleur):
		if couleur != lisere:
			lisere = couleur
			set_instance_shader_parameter(&"lisere", couleur)

var _nom := ""
var _geste: Dictionary
var _t := 0.0
var _suite := ""
var _avant := 0.0
var _fondu := 0.0


## Crée "modele" (nom d'un fichier de assets/models/personnages) sous "parent".
static func creer(parent: Node3D, modele: String, pos := Vector3.ZERO, rot_y := 0.0, taille := 1.0):
	var f := new()
	f.mesh = _maillage(modele)
	f.position = pos
	f.rotation.y = rot_y
	f.scale = Vector3(CARRURE, 1.0, CARRURE) * taille
	# Les bras levés, les piques et les capes débordent du modèle au repos.
	f.extra_cull_margin = 0.4
	parent.add_child(f)
	return f


## Vitesse de marche (m/s) pour laquelle les pieds ne glissent pas, à la taille 1.
static func allure(geste: String) -> float:
	return _gestes()[geste]["vitesse"]


static func connait(geste: String) -> bool:
	return _gestes().has(geste)


static func _gestes() -> Dictionary:
	if _catalogue.is_empty():
		_catalogue = GESTES.get_meta("gestes")
	return _catalogue


static func _maillage(modele: String) -> Mesh:
	if not _meshes.has(modele):
		var racine := Models.scene("personnages/" + modele).instantiate()
		var mi: MeshInstance3D = racine.find_children("*", "MeshInstance3D", true, false)[0]
		_meshes[modele] = mi.mesh
		racine.free()
	return _meshes[modele]


## Lance un geste. "suite" : geste qui prend le relais quand celui-ci est fini.
func jouer(geste: String, suite := "", depart := -1.0) -> void:
	if geste == _nom and _geste["boucle"]:
		return
	if _nom != "":
		_avant = _ligne()
		_fondu = 1.0
	_nom = geste
	_geste = _gestes()[geste]
	_suite = suite
	# Les gestes en boucle partent d'un instant au hasard : les soldats ne marchent pas d'un même pas.
	_t = depart if depart >= 0.0 else (Models.visual_rng.randf() * _geste["duree"] if _geste["boucle"] else 0.0)
	_montrer()


func _ligne() -> float:
	var k: float = _t / _geste["duree"]
	k = fposmod(k, 1.0) if _geste["boucle"] else clampf(k, 0.0, 0.9999)
	return _geste["ligne"] + k * _geste["images"]


func _process(delta: float) -> void:
	if _nom == "":
		return
	_t += delta * cadence
	if _fondu > 0.0:
		_fondu = maxf(0.0, _fondu - delta / FONDU)
	if _suite != "" and _t >= _geste["duree"]:
		jouer(_suite)
	_montrer()


func _montrer() -> void:
	set_instance_shader_parameter(&"pose", Vector4(_ligne(), _avant, _fondu, eclair))
