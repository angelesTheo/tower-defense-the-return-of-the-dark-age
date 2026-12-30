## Qualité graphique : ombres, lissage, occlusion, halo et densité de l'herbe, en trois crans.
## Tant que le joueur n'a rien choisi, le jeu baisse d'un cran tout seul si l'ordinateur peine.
## Rien ici ne change le déroulement d'une partie.
extends Node

## Le jeu vient de baisser d'un cran tout seul.
signal allege

const Settings := preload("res://scripts/settings.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")

const NOMS := ["Basse", "Moyenne", "Haute"]

## Crans, du plus léger au plus beau : lissage des bords (msaa, ou fxaa plus léger), taille et douceur
## des ombres, occlusion (creux assombris), halo des lumières, part de l'herbe, finesse de la 3D.
## En basse qualité, les ombres ont un bord franc : adoucies avec peu de calculs, elles seraient granuleuses.
const CRANS := [
	{"msaa": Viewport.MSAA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_FXAA, "ombres": 2048,
			"douceur": RenderingServer.SHADOW_QUALITY_HARD, "occlusion": false, "halo": false, "herbe": 0.4,
			"finesse": 0.85},
	{"msaa": Viewport.MSAA_2X, "fxaa": Viewport.SCREEN_SPACE_AA_DISABLED, "ombres": 3072,
			"douceur": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "occlusion": true, "halo": true, "herbe": 0.7,
			"finesse": 1.0},
	{"msaa": Viewport.MSAA_4X, "fxaa": Viewport.SCREEN_SPACE_AA_DISABLED, "ombres": 4096,
			"douceur": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "occlusion": true, "halo": true, "herbe": 1.0,
			"finesse": 1.0},
]

## Surveillance : attente après un chargement, durée d'une mesure (secondes), images par seconde
## au-dessous desquelles on baisse d'un cran.
const REPIT := 4.0
const MESURE := 4.0
const PLANCHER := 38.0

## Cran en cours, et vrai si le joueur l'a choisi lui-même.
static var cran := -1
static var choisi := false

## Les outils de capture coupent la surveillance : sans carte graphique, tout y est lent.
static var surveille := true
static var _ici: Node

var _env: Environment
var _debut := 0
var _images := 0


func setup(env: Environment) -> void:
	_ici = self
	_env = env
	if cran < 0:
		var garde: Array = Settings.load_quality()
		cran = garde[0]
		choisi = garde[1]
	appliquer()


func _exit_tree() -> void:
	if _ici == self:
		_ici = null


func appliquer() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var c: Dictionary = CRANS[cran]
	var vue := get_viewport()
	vue.msaa_3d = c["msaa"]
	vue.screen_space_aa = c["fxaa"]
	# FSR garde des bords nets quand la 3D est calculée en plus petit ; le rendu de secours ne l'a pas.
	var moderne := RenderingServer.get_current_rendering_method() == "forward_plus"
	vue.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if moderne else Viewport.SCALING_3D_MODE_BILINEAR
	vue.scaling_3d_scale = c["finesse"] if moderne else 1.0
	RenderingServer.directional_shadow_atlas_set_size(c["ombres"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(c["douceur"])
	_env.ssao_enabled = c["occlusion"]
	_env.glow_enabled = c["halo"]
	for h: MultiMeshInstance3D in get_tree().get_nodes_in_group("herbe"):
		eclaircir(h.multimesh)
	_debut = 0


## Montre une part de l'herbe seulement (les touffes sont mélangées : elle s'éclaircit partout).
static func eclaircir(mm: MultiMesh) -> void:
	mm.visible_instance_count = int(mm.instance_count * float(CRANS[cran]["herbe"])) if cran >= 0 else -1


static func nom() -> String:
	return "Graphismes : %s" % NOMS[cran].to_lower()


## Bouton des menus : passe au cran suivant à chaque clic.
static func bouton() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = nom()
	b.tooltip_text = "Si le jeu saccade, choisissez une qualité plus basse."
	UiSkin.style_button(b)
	UiSkin.set_icon(b, "reglages")
	b.pressed.connect(func() -> void: choisir((cran + 1) % CRANS.size()))
	# Le même bouton est dans deux menus, et le jeu peut baisser d'un cran tout seul.
	b.draw.connect(func() -> void: b.text = nom())
	return b


static func choisir(n: int) -> void:
	choisi = true
	_changer(n)


static func _changer(n: int) -> void:
	cran = n
	Settings.save_quality(cran, choisi)
	if _ici:
		_ici.appliquer()


## Compte les images pendant la partie seulement (les menus mettent le jeu en pause).
func _process(_delta: float) -> void:
	if choisi or cran == 0 or not surveille or DisplayServer.get_name() == "headless":
		return
	var t := Time.get_ticks_usec()
	if _debut == 0 or not DisplayServer.window_is_focused():
		_debut = t + int(REPIT * 1e6)
		_images = 0
	if t < _debut:
		return
	_images += 1
	var duree := (t - _debut) / 1e6
	if duree < MESURE:
		return
	_debut = t
	if _images / duree < _plancher():
		_changer(cran - 1)
		allege.emit()
	_images = 0


## Un écran lent (30 Hz) ne doit pas faire croire que l'ordinateur peine.
func _plancher() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	return minf(PLANCHER, hz * 0.7) if hz > 0.0 else PLANCHER


func _notification(what: int) -> void:
	# Après une pause, on repart d'une mesure neuve.
	if what == NOTIFICATION_UNPAUSED:
		_debut = 0
