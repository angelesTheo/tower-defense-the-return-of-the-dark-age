## Apparence d'un ennemi : personnage, bête ou machine, avec ses gestes et ce qui l'enveloppe
## (halo d'un chef, brume du poison, bouclier de runes, voile). La logique est dans enemy.gd.
extends Node3D

const GameData := preload("res://scripts/game_data.gd")
const Ambient := preload("res://scripts/ambient.gd")
const Models := preload("res://scripts/models.gd")
const Figurine := preload("res://scripts/figurine.gd")

## Personnages et bêtes : modèles au choix (assets/models/personnages), taille, geste de marche et
## hauteur de la barre de vie. Facultatif : "mort" (geste de la chute), "vol" (altitude).
const SKINS := {
	"peasant": {"modeles": ["pillard_1", "pillard_2", "pillard_3"], "taille": 1.52, "marche": "charge", "haut": 0.74},
	"soldier": {"modeles": ["homme_armes_1", "homme_armes_2"], "taille": 1.54, "marche": "trot_bouclier", "haut": 0.74},
	"rider": {"modeles": ["eclaireur"], "taille": 1.5, "marche": "course", "haut": 0.74},
	"knight": {"modeles": ["chevalier_noir"], "taille": 1.7, "marche": "marche_bouclier", "haut": 0.82},
	"champion": {"modeles": ["champion"], "taille": 1.88, "marche": "marche_epaule", "haut": 0.92},
	"spectre": {"modeles": ["spectre"], "taille": 1.55, "marche": "flotte", "haut": 0.74},
	"necromancer": {"modeles": ["necromancien"], "taille": 1.7, "marche": "marche_baton", "haut": 0.82},

	"wolf": {"modeles": ["loup_1", "loup_2"], "taille": 1.55, "marche": "galop_loup", "mort": "mort_loup", "haut": 0.52},
	"boar": {"modeles": ["sanglier"], "taille": 1.62, "marche": "trot_sanglier", "mort": "mort_sanglier", "haut": 0.6},
	"scarecrow": {"modeles": ["epouvantail"], "taille": 1.62, "marche": "raide", "haut": 0.84},
	"drummer": {"modeles": ["tambour"], "taille": 1.62, "marche": "tambourine", "haut": 0.80},
	"burned": {"modeles": ["brule_1", "brule_2"], "taille": 1.55, "marche": "charge", "haut": 0.74},
	"royal_guard": {"modeles": ["garde_royal"], "taille": 1.68, "marche": "marche_bouclier", "haut": 0.84},
	"wisp": {"modeles": ["feu_follet"], "taille": 1.35, "marche": "danse_feu", "vol": 0.1, "haut": 0.78},
	"mudman": {"modeles": ["bourbeux"], "taille": 1.78, "marche": "titube", "haut": 0.86},
	"frozen": {"modeles": ["gele_1", "gele_2"], "taille": 1.55, "marche": "charge", "haut": 0.76},
	"bear": {"modeles": ["ours"], "taille": 1.6, "marche": "pas_ours", "mort": "mort_ours", "haut": 0.72},
	"drowned": {"modeles": ["noye_1", "noye_2"], "taille": 1.56, "marche": "titube", "haut": 0.76},
	"crab": {"modeles": ["crabe"], "taille": 1.75, "marche": "marche_crabe", "mort": "mort_crabe", "haut": 0.44},
	"gargoyle": {"modeles": ["gargouille"], "taille": 1.6, "marche": "vole", "vol": 0.26, "haut": 1.02},
	"statue": {"modeles": ["statue_vivante"], "taille": 1.95, "marche": "pas_lourd", "haut": 0.98},
	"ghoul": {"modeles": ["goule_1", "goule_2"], "taille": 1.6, "marche": "rampe", "haut": 0.66},
	"coffin_bearer": {"modeles": ["porteur_cercueil"], "taille": 1.86, "marche": "marche_charge", "haut": 0.96},
	"horseman": {"modeles": ["cavalier_noir"], "taille": 1.12, "marche": "galop_cheval", "mort": "mort_cheval",
			"haut": 0.86},
	"pavisier": {"modeles": ["pavoisier"], "taille": 1.72, "marche": "marche_bouclier", "haut": 0.90},
	"obsidian_guard": {"modeles": ["garde_obsidienne"], "taille": 1.80, "marche": "marche_epaule", "haut": 0.92},
	"acolyte": {"modeles": ["acolyte"], "taille": 1.64, "marche": "marche_encensoir", "haut": 0.80},

	"grimoald": {"modeles": ["grimoald"], "taille": 2.05, "marche": "marche_baton", "haut": 1.02},
	"roderic": {"modeles": ["roderic"], "taille": 2.0, "marche": "marche_bouclier", "haut": 1.0},
	"aldemar": {"modeles": ["aldemar"], "taille": 2.05, "marche": "marche_bouclier", "haut": 1.04},
	"ferryman": {"modeles": ["passeur"], "taille": 2.05, "marche": "marche_baton", "haut": 1.02},
	"skarn": {"modeles": ["skarn"], "taille": 2.15, "marche": "marche_epaule", "haut": 1.08},
	"morgane": {"modeles": ["morgane"], "taille": 1.95, "marche": "marche_epaule", "haut": 0.98},
	"octave": {"modeles": ["octave"], "taille": 2.05, "marche": "marche_baton", "haut": 1.04},
	"weeper": {"modeles": ["pleureuse"], "taille": 2.05, "marche": "flotte", "haut": 1.02},
	"harduin": {"modeles": ["harduin"], "taille": 1.36, "marche": "galop_cheval", "mort": "mort_cheval", "haut": 1.06},
	"constable": {"modeles": ["connetable"], "taille": 2.15, "marche": "marche_epaule", "haut": 1.08},

	"malgrave": {"modeles": ["malgrave"], "taille": 2.3, "marche": "marche_baton", "haut": 1.14},
	"malgrave_risen": {"modeles": ["malgrave_releve"], "taille": 2.35, "marche": "marche_baton", "haut": 1.16},
	"warlord": {"modeles": ["seigneur"], "taille": 2.45, "marche": "marche_epaule", "haut": 1.2},
	"mist_queen": {"modeles": ["reine_brumes"], "taille": 2.35, "marche": "flotte", "haut": 1.2},
	"vorgrim": {"modeles": ["vorgrim"], "taille": 2.3, "marche": "marche_epaule", "haut": 1.14},
	"drowned_admiral": {"modeles": ["amiral"], "taille": 2.3, "marche": "marche_epaule", "haut": 1.16},
	"champion_king": {"modeles": ["champion_roi"], "taille": 2.4, "marche": "marche_epaule", "haut": 1.2},
	"gravedigger": {"modeles": ["fossoyeur"], "taille": 2.35, "marche": "marche_epaule", "haut": 1.16},
	"herald": {"modeles": ["heraut"], "taille": 2.35, "marche": "marche_baton", "haut": 1.18},
}

## Machines : modèle, taille, hauteur de la barre de vie, cadence des pousseurs et leur place
## (x vers l'avant, z).
const MACHINES := {
	"ram": {"modele": "decor/belier", "taille": 1.0, "haut": 0.75, "cadence": 1.7, "pousseurs":
			[Vector2(-0.80, -0.13), Vector2(-0.80, 0.13), Vector2(-0.22, 0.36), Vector2(-0.22, -0.36)]},
	"siege_tower": {"modele": "decor/tour_siege", "taille": 0.92, "haut": 1.0, "cadence": 1.2, "pousseurs":
			[Vector2(-0.62, -0.2), Vector2(-0.66, 0.0), Vector2(-0.62, 0.2)]},
	"vorgrim_tower": {"modele": "decor/tour_vorgrim", "taille": 1.0, "haut": 1.55, "cadence": 1.2, "pousseurs":
			[Vector2(-0.80, -0.26), Vector2(-0.84, 0.0), Vector2(-0.80, 0.26)]},
}

## Lumière que portent les chefs et les lanceurs de sorts : couleur et portée.
const HALOS := {
	"necromancer": [Color(0.35, 1.0, 0.3), 0.9], "wisp": [Color(0.35, 0.95, 0.75), 0.8],
	"burned": [Color(1.0, 0.42, 0.10), 0.6], "acolyte": [Color(0.80, 0.25, 0.90), 0.8],
	"grimoald": [Color(0.35, 1.0, 0.75), 1.2], "ferryman": [Color(0.55, 1.0, 0.70), 1.2],
	"skarn": [Color(0.45, 0.80, 1.0), 1.2], "weeper": [Color(0.75, 0.95, 0.90), 1.2],
	"constable": [Color(0.70, 0.30, 1.0), 1.1], "malgrave": [Color(0.35, 1.0, 0.3), 1.5],
	"malgrave_risen": [Color(0.55, 1.0, 0.2), 1.6], "warlord": [Color(0.66, 0.25, 1.0), 1.5],
	"mist_queen": [Color(0.45, 0.85, 1.0), 1.6], "drowned_admiral": [Color(0.25, 0.95, 0.80), 1.4],
	"champion_king": [Color(1.0, 0.78, 0.30), 1.4], "gravedigger": [Color(1.0, 0.70, 0.25), 1.4],
	"herald": [Color(1.0, 0.40, 0.15), 1.4],
}

## Trop nombreux pour porter chacun une vraie lumière : leur matière luit, cela suffit.
const SANS_LUMIERE := ["wisp", "burned"]

## Brume qui suit un ennemi empoisonné (voir fumee.gdshader).
const BRUME := Color(0.46, 0.80, 0.14, 0.50)
const REGLAGES_BRUME := {"hauteur": 0.55, "taille": 0.42, "duree": 1.5, "lueur": 0.45, "mobile": 1.0}

## Durée de l'éclair quand un coup porte (secondes).
const FLASH := 0.1

var kind := ""

## Direction que regarde le modèle : les machines sont dessinées vers +X, les personnages vers +Z.
var cap := 0.0

var _personnages: Array = []
var _cadence := 1.0
var _flash := 0.0
var _t := 0.0
var _vol := 0.0
var _poison: MeshInstance3D
var _bouclier: MeshInstance3D
var _voile := false
var _ombre := false


## "ombre" : apparition sombre et translucide d'un chef déjà vaincu.
func batir(enemy_kind: String, speed: float, ombre := false) -> void:
	kind = enemy_kind
	_ombre = ombre
	_t = Models.visual_rng.randf() * 10.0
	if MACHINES.has(kind):
		cap = -PI / 2.0
		_batir_machine()
	else:
		_batir_personnage(speed)
	for f in _personnages:
		f.cadence = _cadence
	if HALOS.has(kind) and not kind in SANS_LUMIERE:
		var halo := OmniLight3D.new()
		halo.name = "Halo"
		halo.light_color = HALOS[kind][0]
		halo.omni_range = HALOS[kind][1]
		halo.light_energy = 1.6
		halo.light_specular = 0.2
		halo.position.y = 0.45
		add_child(halo)
	if ombre:
		_matiere("ombre")


func _batir_machine() -> void:
	var m: Dictionary = MACHINES[kind]
	Models.spawn(self, m["modele"], Vector3.ZERO, 0.0, m["taille"])
	_cadence = m["cadence"]
	for i in m["pousseurs"].size():
		var place: Vector2 = m["pousseurs"][i]
		var pousseur = Figurine.creer(self, "homme_armes_1" if i % 2 else "pillard_3", Vector3(place.x, 0, place.y),
				PI / 2.0, 1.32)
		pousseur.jouer("pousse")
		_personnages.append(pousseur)


func _batir_personnage(speed: float) -> void:
	var skin: Dictionary = SKINS[kind]
	var modeles: Array = skin["modeles"]
	var f = Figurine.creer(self, modeles[Models.visual_rng.randi() % modeles.size()], Vector3.ZERO, 0.0, skin["taille"])
	f.jouer(skin["marche"])
	_personnages.append(f)
	_vol = skin.get("vol", 0.0)
	position.y = _vol
	# Cadence des pas proportionnelle à la vitesse : les pieds ne glissent pas sur la route.
	var allure: float = Figurine.allure(skin["marche"]) * skin["taille"]
	if allure > 0.0:
		_cadence = clampf(speed / GameData.TILE / allure, 0.6, 2.2)


func hauteur() -> float:
	return MACHINES[kind]["haut"] if MACHINES.has(kind) else SKINS[kind]["haut"]


## À chaque image : "allure" = part de la vitesse normale (0 : immobilisé).
func animer(delta: float, allure: float) -> void:
	_t += delta
	if _vol > 0.0:
		position.y = _vol + 0.03 * sin(_t * 3.1)
	elif kind == "ram":
		# Le bélier n'a pas d'animation : léger cahot sur la route.
		position.y = absf(sin(_t * 2.2)) * 0.02
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		scale = Vector3.ONE * (1.0 + 0.6 * _flash)
	for f in _personnages:
		f.cadence = _cadence * allure
		f.eclair = _flash / FLASH


## Petit sursaut quand un coup porte.
func toucher() -> void:
	_flash = FLASH


## Geste d'un chef qui use de son pouvoir.
func incanter() -> void:
	if not MACHINES.has(kind) and Figurine.connait("incante"):
		_personnages[0].jouer("incante", SKINS[kind]["marche"])


func empoisonner(oui: bool) -> void:
	if oui and _poison == null:
		var taille := 1.7 if MACHINES.has(kind) or GameData.ENEMIES[kind].has("chief") else 1.0
		_poison = Ambient.fumee(self, Vector3(0, 0.02, 0), taille, BRUME, REGLAGES_BRUME)
	if _poison:
		_poison.visible = oui


## Bouclier de runes : une bulle qui s'éteint avec lui.
func proteger(oui: bool) -> void:
	if oui and _bouclier == null:
		_bouclier = MeshInstance3D.new()
		var bulle := SphereMesh.new()
		bulle.radius = 0.5
		bulle.height = 1.0
		bulle.material = Models.materiau_bulle()
		_bouclier.mesh = bulle
		_bouclier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bouclier.scale = Vector3(1.0, 1.15, 1.0) * hauteur()
		_bouclier.position.y = hauteur() * 0.46
		add_child(_bouclier)
	if _bouclier:
		_bouclier.visible = oui


## Voile de la Reine des Brumes : l'ennemi prend l'aspect d'un spectre.
func voiler(oui: bool) -> void:
	if oui != _voile and not _ombre:
		_voile = oui
		_matiere("spectre" if oui else "")


## Liseré coloré d'un ennemi sous l'influence d'un chef ou d'un porteur d'aura.
func liserer(couleur: Color) -> void:
	for f in _personnages:
		f.lisere = couleur


func _matiere(nom: String) -> void:
	for f: MeshInstance3D in _personnages:
		f.set_surface_override_material(0, Models.materiau(nom) if nom != "" else null)


## Chute. "definitive" : l'ennemi ne se relèvera pas.
func tomber(definitive: bool) -> void:
	scale = Vector3.ONE
	_flash = 0.0
	empoisonner(false)
	proteger(false)
	liserer(Color(0, 0, 0, 0))
	var halo := get_node_or_null("Halo")
	if halo and definitive:
		halo.queue_free()
	var geste: String = "mort" if MACHINES.has(kind) else SKINS[kind].get("mort", "mort")
	for f in _personnages:
		f.eclair = 0.0
		f.cadence = 1.0
		f.jouer(geste)


func se_relever() -> void:
	_personnages[0].jouer(SKINS[kind]["marche"])


## Fin d'un ennemi vaincu : il s'enfonce dans le sol, ou se dissipe s'il n'a pas de corps.
func disparaitre() -> Tween:
	var t := create_tween()
	if kind == "spectre" or kind == "wisp" or _ombre:
		t.tween_property(self, "scale", Vector3(0.15, 1.7, 0.15), 0.45)
		return t
	if _vol > 0.0:
		t.tween_property(self, "position:y", 0.0, 0.25)
	t.tween_interval(1.1)
	t.tween_property(self, "position:y", -0.35, 0.6)
	return t
