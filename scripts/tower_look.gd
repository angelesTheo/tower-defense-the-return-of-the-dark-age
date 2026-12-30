## Apparence d'une tour : son bâtiment, l'arme ou les soldats postés dessus, et leurs gestes.
## Rien ici ne compte pour la partie : dégâts, portée et vol des projectiles sont dans tower.gd.
extends Node3D

const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")
const Figurine := preload("res://scripts/figurine.gd")
const Ambient := preload("res://scripts/ambient.gd")

## Hauteur du plancher de chaque niveau (PLATEAUX de tools/graphismes/tours.py).
const PLATEAUX := {
	"archer": [0.43, 0.86, 1.22], "catapult": [0.36, 0.72, 1.08], "pikemen": [0.10, 0.12, 0.15],
	"poison": [0.36, 0.72, 1.08], "mage": [0.40, 0.84, 1.22], "bombard": [0.36, 0.72, 1.08],
	"trebuchet": [0.12, 0.30, 0.36], "banner": [0.15, 0.15, 0.2],
}

## Engins : [châssis, pièce mobile, son pivot, place du rocher sur la pièce, taille du rocher].
const ENGINS := {
	"catapult": ["catapulte_chassis", "catapulte_bras", Vector3(0, 0.12, 0.02), Vector3(0, 0.08, -0.33), 0.55],
	"trebuchet": ["trebuchet_chassis", "trebuchet_verge", Vector3(0, 0.53, 0), Vector3(0, -0.45, -0.334), 0.53],
}

## Lancer d'un engin : angle du bras (degrés), durée du lancer, attente, retour au repos (secondes).
const LANCERS := {"catapult": [102.0, 0.13, 0.25, 0.8], "trebuchet": [142.0, 0.34, 0.3, 1.5]}

## Gens postés sur la tour à chaque niveau : [x, z, cap au repos en degrés].
const POSTES := {
	"archer": [[[0.0, 0.02, 0]], [[-0.15, 0.06, -25], [0.15, 0.06, 25]],
			[[0.0, 0.17, 0], [-0.18, -0.09, -70], [0.18, -0.09, 70]]],
	"pikemen": [[[-0.17, 0.12, -40], [0.17, 0.12, 40]], [[0.0, 0.20, 0], [-0.19, -0.08, -100], [0.19, -0.08, 100]],
			[[-0.15, 0.17, -35], [0.15, 0.17, 35], [-0.17, -0.12, -125], [0.17, -0.12, 125]]],
	"banner": [[[-0.18, 0.13, -15]], [[-0.18, 0.13, -15], [0.18, 0.13, 15]], [[-0.16, 0.12, -15], [0.16, 0.12, 15]]],
}

## Servant de chaque engin (il tourne avec lui) : [modèle, x, z, cap en degrés, geste].
const SERVANTS := {
	"catapult": ["servant", 0.27, -0.25, -95, "treuil"], "trebuchet": ["servant", 0.27, -0.16, -95, "treuil"],
	"bombard": ["artilleur", 0.23, -0.20, 0, "meche"], "poison": ["alchimiste", 0.0, -0.27, 0, "touille"],
}

const SOLDATS := {"archer": "archer", "pikemen": "piquier", "banner": "garde"}
const REPOS := {"archer": "arc_repos", "pikemen": "pique_repos", "banner": "garde"}

## Taille des gens de la tour, un peu plus grands que nature pour qu'on les distingue.
const CARRURE := 1.28

## Temps sans tirer au bout duquel les soldats relâchent leur garde (secondes).
const VEILLE := 2.0

## Vitesse à laquelle une arme se tourne vers sa cible.
const VIRAGE := 14.0

## Ce qui recouvre une tour bloquée par un chef : modèle posé dessus, ou fumée qui l'enveloppe.
const ENTRAVES := {"glace": "decor/entrave_glace", "rocher": "decor/entrave_gravats"}
## Pastille au cadenas, au-dessus d'une tour bloquée : on la voit même au milieu de la bataille.
const PASTILLE := "res://assets/ui/bloquee.svg"

const REGLAGES_ENTRAVE := {"hauteur": 0.8, "taille": 0.75, "duree": 1.8, "lueur": 0.35, "mobile": 1.0}

var kind := ""

## Temps écoulé depuis le dernier tir.
var _tir := 100.0
var _t := 0.0
var _cap := 0.0
var _arme: Node3D
var _mobile: Node3D
var _rocher: Node3D
var _bulles: Array = []
var _eclats: Array = []

## Soldats en poste, avec leur cap au repos, et celui dont c'est le tour de tirer.
var _gens: Array = []
var _caps: Array = []
var _tour := 0
var _servant: Figurine
var _entrave: Node3D

## Hauteur du plancher.
var _haut := 0.0


func batir(tower_kind: String, level: int) -> void:
	kind = tower_kind
	_t = Models.visual_rng.randf() * 10.0
	Models.spawn(self, "tours/%s_%d" % [kind, level + 1])
	_arme = Node3D.new()
	_haut = PLATEAUX[kind][level]
	_arme.position.y = _haut
	add_child(_arme)
	match kind:
		"catapult", "trebuchet":
			var e: Array = ENGINS[kind]
			Models.spawn(_arme, "tours/" + e[0])
			_mobile = Models.spawn(_arme, "tours/" + e[1], e[2])
			_rocher = Models.spawn(_mobile, "tours/rocher", e[3], 0.0, e[4])
		"bombard":
			_mobile = Models.spawn(_arme, "tours/bombarde")
		"poison":
			_chaudron()
		"mage":
			Models.spawn(_arme, "tours/cristal", Vector3.ZERO, 0.0, 0.9 + 0.12 * level)
			for k in level + 2:
				_eclats.append(Models.spawn(_arme, "tours/eclat", Vector3.ZERO, 0.0, 0.8 + 0.15 * level))
	_poster(level)


## Place les soldats sur le plateau, et le servant près de son engin.
func _poster(level: int) -> void:
	for p in POSTES.get(kind, [[], [], []])[level]:
		var g: Figurine = Figurine.creer(_arme, SOLDATS[kind], Vector3(p[0], 0, p[1]), deg_to_rad(p[2]), CARRURE)
		g.jouer(REPOS[kind])
		_gens.append(g)
		_caps.append(deg_to_rad(p[2]))
	if SERVANTS.has(kind):
		var s: Array = SERVANTS[kind]
		_servant = Figurine.creer(_arme, s[0], Vector3(s[1], 0, s[2]), deg_to_rad(s[3]), CARRURE)
		_servant.jouer(s[4])


## Chaudron où bouillonne un poison vert.
func _chaudron() -> void:
	Models.spawn(_arme, "tours/chaudron")
	for k in 4:
		var b := Kit.sphere(_arme, 0.03, Vector3.ZERO, Color(0.6, 1.0, 0.4), Vector3.ONE, 0.8)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bulles.append(b)


## Cap de l'arme, repris d'un niveau à l'autre quand la tour grandit.
func cap() -> float:
	return _cap


func reprendre(cap_avant: float) -> void:
	_cap = cap_avant
	if _gens.is_empty():
		_arme.rotation.y = _cap


## Tourne l'arme vers un point du champ de bataille (en coordonnées monde, depuis la tour).
func viser(d: Vector2) -> void:
	if kind != "banner" and kind != "mage":
		_cap = atan2(d.x, d.y)


func tirer() -> void:
	_tir = 0.0
	match kind:
		"archer":
			# Chacun son tour : les autres gardent la corde tendue.
			for i in _gens.size():
				if i == _tour % _gens.size():
					_gens[i].jouer("arc_tir", "arc_vise")
				else:
					_gens[i].jouer("arc_vise")
			_tour += 1
		"pikemen":
			for g in _gens:
				g.jouer("pique_estoc", "pique_repos")
		"poison":
			_servant.jouer("lancer", "touille")


## La tour est figée par un chef : plus rien ne bouge dessus, et on voit ce qui la retient.
func entraver(style: String, couleur: Color) -> void:
	liberer()
	if ENTRAVES.has(style):
		_entrave = Models.spawn(self, ENTRAVES[style], Vector3.ZERO, Models.visual_rng.randf() * TAU, 1.22)
	else:
		var sombre := Color(couleur * 0.35, 0.85) if style == "tenebres" else Color(couleur, 0.55)
		_entrave = Ambient.fumee(self, Vector3(0, 0.05, 0), 1.35, sombre, REGLAGES_ENTRAVE)
	var pastille := Sprite3D.new()
	pastille.texture = load(PASTILLE)
	pastille.pixel_size = 0.0031
	pastille.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pastille.no_depth_test = true
	pastille.render_priority = 20
	pastille.position.y = (_haut + 0.85) / _entrave.scale.y
	_entrave.add_child(pastille)
	for g in _gens + ([_servant] if _servant else []):
		g.cadence = 0.0
	set_process(false)


func liberer() -> void:
	if _entrave:
		_entrave.queue_free()
		_entrave = null
	for g in _gens + ([_servant] if _servant else []):
		g.cadence = 1.0
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	_tir += delta
	var virage := minf(1.0, delta * VIRAGE)
	if not _gens.is_empty():
		_tourner_soldats(virage)
	elif kind == "poison":
		# L'alchimiste se tourne pour lancer sa fiole, puis revient à son chaudron.
		_servant.rotation.y = lerp_angle(_servant.rotation.y, _cap if _tir < 0.8 else 0.0, virage)
	else:
		_arme.rotation.y = lerp_angle(_arme.rotation.y, _cap, virage)
	match kind:
		"catapult", "trebuchet":
			_lancer()
		"bombard":
			# Recul brusque, retour lent.
			var r := minf(_tir / 0.04, 1.0) * clampf(1.0 - (_tir - 0.08) / 0.5, 0.0, 1.0)
			_mobile.position.z = -0.075 * r
			_mobile.rotation.x = -0.10 * r
		"poison":
			_bouillir()
		"mage":
			_orbiter()


## Chaque soldat reste à sa place et fait face à l'ennemi ; sans combat, il surveille son côté.
func _tourner_soldats(virage: float) -> void:
	var alerte := _tir < VEILLE and kind != "banner"
	for i in _gens.size():
		var cap: float = _cap if alerte else _caps[i]
		_gens[i].rotation.y = lerp_angle(_gens[i].rotation.y, cap, virage if alerte else virage * 0.3)
		if not alerte and kind == "archer":
			_gens[i].jouer("arc_repos")


func _lancer() -> void:
	var l: Array = LANCERS[kind]
	var k := 0.0
	if _tir < l[1]:
		k = pow(_tir / l[1], 2.0)
	elif _tir < l[1] + l[2]:
		# Le bras bute sur la traverse et vibre un peu.
		k = 1.0 - 0.04 * absf(sin((_tir - l[1]) * 30.0)) * (1.0 - (_tir - l[1]) / l[2])
	else:
		k = 1.0 - smoothstep(0.0, 1.0, (_tir - l[1] - l[2]) / l[3])
	_mobile.rotation.x = deg_to_rad(l[0]) * k
	# Le servant retend l'engin après chaque tir.
	_servant.jouer("treuil" if _tir < l[1] + l[2] + l[3] + 0.6 else "repos")
	_rocher.visible = _tir > l[1] + l[2] + l[3]


func _bouillir() -> void:
	for i in _bulles.size():
		var phase := fmod(_t * 0.8 + i * 0.27, 1.0)
		var a := i * 2.4 + floorf(_t * 0.8 + i * 0.27) * 1.7
		_bulles[i].position = Vector3(cos(a) * 0.08, 0.235 + phase * phase * 0.14, sin(a) * 0.08)
		_bulles[i].scale = Vector3.ONE * (0.4 + phase * 0.8)
		_bulles[i].visible = phase < 0.9


## Éclats qui tournent autour du cristal, plus vite juste après un éclair.
func _orbiter() -> void:
	var elan := maxf(0.0, 1.0 - _tir * 1.5)
	for i in _eclats.size():
		var a := _t * 0.9 + elan * elan * 4.0 + TAU * i / _eclats.size()
		var r := 0.17 + 0.05 * elan
		_eclats[i].position = Vector3(cos(a) * r, 0.30 + 0.03 * sin(_t * 1.7 + i * 2.0), sin(a) * r)
		_eclats[i].rotation.y = _t * 2.0 + i
