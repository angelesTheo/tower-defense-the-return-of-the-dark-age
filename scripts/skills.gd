## Arbre de compétences passives : 10 compétences par tour, achetées avec les étoiles
## gagnées dans la campagne (réinitialisation gratuite). Calcule aussi les statistiques
## réelles d'une tour (prix, dégâts, portée…) une fois les compétences appliquées,
## et le niveau où chaque tour se débloque.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Achievements := preload("res://scripts/achievements.gd")

## Niveau (0-29) où chaque tour devient disponible, avec l'ennemi qui la rend nécessaire.
const TOWER_UNLOCK := {"pikemen": 0, "archer": 2, "catapult": 5, "poison": 7}
## Présentation de la nouvelle tour dans l'intro du niveau où elle arrive.
const TOWER_INTRO := {
	"archer": "Nouvelle tour : la Tour d'archers. Les éclaireurs à cheval sont trop rapides pour vos piquiers : il faut des tireurs qui frappent de loin.",
	"catapult": "Nouvelle tour : la Catapulte. L'armure des chevaliers noirs arrête les flèches ; seuls de lourds rochers la percent.",
	"poison": "Nouvelle tour : l'Alchimiste. Les béliers sont bardés de fer : son poison ronge tout, armure comprise.",
}

## Compétences : [id, tour, nom, description, coût en étoiles, prérequis, effets].
## Effets : dmg / range / splash (+ %), rate (- % du temps entre deux attaques),
## cost / upgrade (- % du prix), pierce (+ part d'armure ignorée), slow (ralentissement
## plus fort), slow_time / poison_time / stun_time (+ secondes), crit / double / stun
## (chance), corrode (+ % de dégâts subis par les ennemis empoisonnés), contagion (rayon).
const LIST := [
	["pi_portee", "pikemen", "Piques longues", "+15 % de portée.", 1, [], {"range": 0.15}],
	["pi_degats", "pikemen", "Entraînement", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["pi_cadence", "pikemen", "Formation serrée", "Frappent 10 % plus souvent.", 1, ["pi_degats"], {"rate": 0.1}],
	["pi_ralenti", "pikemen", "Crocs-en-jambe", "Ralentissent davantage les ennemis.", 2, ["pi_portee"], {"slow": 0.1}],
	["pi_perce", "pikemen", "Hampes ferrées", "Ignorent 30 % d'armure en plus.", 2, ["pi_degats"], {"pierce": 0.3}],
	["pi_prix", "pikemen", "Recrues", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["pi_embuscade", "pikemen", "Embuscade", "Ralentissement prolongé de 0,5 s.", 2, ["pi_ralenti"], {"slow_time": 0.5}],
	["pi_precis", "pikemen", "Coup précis", "15 % de chances de coup critique (double dégâts).", 3, ["pi_perce"], {"crit": 0.15}],
	["pi_muraille", "pikemen", "Muraille de piques", "15 % de chances d'immobiliser l'ennemi 0,6 s.", 4, ["pi_embuscade"], {"stun": 0.15, "stun_time": 0.6}],
	["pi_veterans", "pikemen", "Vétérans", "+25 % de dégâts et frappent 10 % plus souvent.", 4, ["pi_precis"], {"dmg": 0.25, "rate": 0.1}],

	["ar_degats", "archer", "Arcs en if", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["ar_portee", "archer", "Œil de faucon", "+10 % de portée.", 1, [], {"range": 0.1}],
	["ar_cadence", "archer", "Corde tendue", "Tirent 10 % plus vite.", 1, ["ar_degats"], {"rate": 0.1}],
	["ar_perce", "archer", "Pointes d'acier", "Les flèches ignorent 30 % de l'armure.", 2, ["ar_degats"], {"pierce": 0.3}],
	["ar_critique", "archer", "Tir précis", "10 % de chances de coup critique (double dégâts).", 2, ["ar_portee"], {"crit": 0.1}],
	["ar_prix", "archer", "Charpentiers", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["ar_volee", "archer", "Volée", "20 % de chances de tirer une seconde flèche sur un autre ennemi.", 2, ["ar_cadence"], {"double": 0.2}],
	["ar_bodkin", "archer", "Flèches bodkin", "Ignorent encore 30 % d'armure.", 3, ["ar_perce"], {"pierce": 0.3}],
	["ar_maitre", "archer", "Maître archer", "+25 % de dégâts et +10 % de chances de critique.", 4, ["ar_critique", "ar_volee"], {"dmg": 0.25, "crit": 0.1}],
	["ar_ingenieurs", "archer", "Ingénieurs", "Améliorations 20 % moins chères et +10 % de portée.", 4, ["ar_prix"], {"upgrade": 0.2, "range": 0.1}],

	["ca_degats", "catapult", "Contrepoids", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["ca_portee", "catapult", "Bras long", "+10 % de portée.", 1, [], {"range": 0.1}],
	["ca_zone", "catapult", "Rochers éclatés", "+15 % de zone d'impact.", 1, ["ca_degats"], {"splash": 0.15}],
	["ca_cadence", "catapult", "Treuil", "Tirent 10 % plus vite.", 2, ["ca_portee"], {"rate": 0.1}],
	["ca_perce", "catapult", "Pierres taillées", "Ignorent 20 % d'armure en plus.", 2, ["ca_zone"], {"pierce": 0.2}],
	["ca_prix", "catapult", "Charpentiers de siège", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["ca_choc", "catapult", "Onde de choc", "20 % de chances d'étourdir les ennemis touchés 0,5 s.", 2, ["ca_zone"], {"stun": 0.2, "stun_time": 0.5}],
	["ca_lourds", "catapult", "Boulets lourds", "+25 % de dégâts.", 3, ["ca_perce"], {"dmg": 0.25}],
	["ca_pluie", "catapult", "Pluie de pierres", "+25 % de zone, étourdissement prolongé de 0,3 s.", 4, ["ca_choc"], {"splash": 0.25, "stun_time": 0.3}],
	["ca_ingenieurs", "catapult", "Ingénieurs de siège", "Améliorations 20 % moins chères, tirent 10 % plus vite.", 4, ["ca_prix", "ca_cadence"], {"upgrade": 0.2, "rate": 0.1}],

	["po_degats", "poison", "Distillation", "+15 % de dégâts du poison.", 1, [], {"dmg": 0.15}],
	["po_portee", "poison", "Fioles légères", "+10 % de portée.", 1, [], {"range": 0.1}],
	["po_duree", "poison", "Venin tenace", "Le poison dure 1,5 s de plus.", 1, ["po_degats"], {"poison_time": 1.5}],
	["po_zone", "poison", "Grandes fioles", "+20 % de zone d'éclaboussure.", 2, ["po_portee"], {"splash": 0.2}],
	["po_corrosion", "poison", "Corrosion", "Les ennemis empoisonnés subissent 15 % de dégâts en plus des autres tours.", 2, ["po_degats"], {"corrode": 0.15}],
	["po_prix", "poison", "Apothicaires", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["po_contagion", "poison", "Contagion", "Un ennemi empoisonné qui meurt transmet le poison à ses voisins.", 2, ["po_duree"], {"contagion": 60.0}],
	["po_acide", "poison", "Acide", "Corrosion renforcée : +15 % de dégâts subis en plus.", 3, ["po_corrosion"], {"corrode": 0.15}],
	["po_peste", "poison", "Peste noire", "+25 % de dégâts du poison et +15 % de zone.", 4, ["po_contagion", "po_zone"], {"dmg": 0.25, "splash": 0.15}],
	["po_maitre", "poison", "Grand alchimiste", "Améliorations 20 % moins chères, lancent 10 % plus vite.", 4, ["po_prix"], {"upgrade": 0.2, "rate": 0.1}],
]

static var _mods_cache := {}


# --- Achat ------------------------------------------------------------------

static func owned(id: String) -> bool:
	return bool(Achievements._data().get_value("competences", id, false))


static func spent() -> int:
	var n := 0
	for s in LIST:
		if owned(s[0]):
			n += s[4]
	return n


static func stars_left() -> int:
	return Achievements.total_stars() + (Achievements.ADMIN_STARS if Achievements.is_admin() else 0) - spent()


static func get_skill(id: String) -> Array:
	for s in LIST:
		if s[0] == id:
			return s
	return []


static func requirements_met(s: Array) -> bool:
	for r in s[5]:
		if not owned(r):
			return false
	return true


## Une tour apparaît dans l'arbre dès qu'on a atteint le niveau où elle arrive.
static func tower_known(kind: String) -> bool:
	return _levels().unlocked() >= TOWER_UNLOCK[kind] or Achievements.is_admin()


static func can_buy(s: Array) -> bool:
	return not owned(s[0]) and tower_known(s[1]) and requirements_met(s) and stars_left() >= s[4]


static func buy(id: String) -> bool:
	var s := get_skill(id)
	if s.is_empty() or not can_buy(s):
		return false
	Achievements._data().set_value("competences", id, true)
	_mods_cache.clear()
	Achievements.save()
	return true


## Si les étoiles dépensées dépassent celles disponibles (mode admin désactivé
## après des achats), toutes les compétences sont rendues.
static func fit_to_stars() -> bool:
	if stars_left() >= 0:
		return false
	reset()
	return true


static func reset() -> void:
	if Achievements._data().has_section("competences"):
		Achievements._data().erase_section("competences")
	_mods_cache.clear()
	Achievements.save()


static func _levels():
	return load("res://scripts/levels.gd")


# --- Effets -----------------------------------------------------------------

## Somme des effets des compétences achetées pour un type de tour.
static func mods(kind: String) -> Dictionary:
	if _mods_cache.has(kind):
		return _mods_cache[kind]
	var m := {}
	for s in LIST:
		if s[1] == kind and owned(s[0]):
			for k in s[6]:
				m[k] = m.get(k, 0.0) + s[6][k]
	_mods_cache[kind] = m
	return m


static func _round5(x: float) -> int:
	return int(round(x / 5.0)) * 5


static func cost(kind: String) -> int:
	return _round5(GameData.TOWERS[kind]["cost"] * (1.0 - mods(kind).get("cost", 0.0)))


static func upgrade_cost(kind: String, to_level: int) -> int:
	return _round5(GameData.TOWERS[kind]["levels"][to_level]["upgrade"] * (1.0 - mods(kind).get("upgrade", 0.0)))


## Statistiques d'une tour à un niveau donné, compétences comprises.
static func stats(kind: String, lvl: int) -> Dictionary:
	var t: Dictionary = GameData.TOWERS[kind]
	var s: Dictionary = t["levels"][lvl].duplicate()
	var m := mods(kind)
	s["damage"] = s["damage"] * (1.0 + m.get("dmg", 0.0))
	s["range"] = s["range"] * (1.0 + m.get("range", 0.0))
	s["rate"] = s["rate"] * (1.0 - m.get("rate", 0.0))
	if s.has("splash"):
		s["splash"] = s["splash"] * (1.0 + m.get("splash", 0.0))
	if s.has("slow"):
		s["slow"] = maxf(0.15, s["slow"] - m.get("slow", 0.0))
		s["slow_time"] = s["slow_time"] + m.get("slow_time", 0.0)
	if s.has("poison_time"):
		s["poison_time"] = s["poison_time"] + m.get("poison_time", 0.0)
	s["pierce"] = minf(1.0, t["pierce"] + m.get("pierce", 0.0))
	for k in ["crit", "double", "stun", "stun_time", "corrode", "contagion"]:
		s[k] = m.get(k, 0.0)
	return s


## Bonus de dégâts subis par un ennemi empoisonné (compétences Corrosion et Acide).
static func corrode() -> float:
	return mods("poison").get("corrode", 0.0)


static func contagion() -> float:
	return mods("poison").get("contagion", 0.0)


static func clear_cache() -> void:
	_mods_cache.clear()
