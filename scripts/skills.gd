## Arbre de compétences passives : 10 compétences par tour, achetées avec les étoiles
## gagnées dans la campagne (réinitialisation gratuite). Calcule aussi les statistiques
## réelles d'une tour (prix, dégâts, portée…) une fois les compétences appliquées,
## et le niveau où chaque tour se débloque.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Achievements := preload("res://scripts/achievements.gd")

## Niveau (0-29) où chaque tour devient disponible, avec l'ennemi qui la rend nécessaire.
const TOWER_UNLOCK := {"pikemen": 0, "archer": 2, "catapult": 5, "poison": 7,
	"mage": 32, "bombard": 42, "trebuchet": 52, "banner": 62}

## Présentation de la nouvelle tour dans l'intro du niveau où elle arrive.
# gdlint: disable=max-line-length
const TOWER_INTRO := {
	"archer": "Nouvelle tour : la Tour d'archers. Les éclaireurs à cheval sont trop rapides pour vos piquiers : il faut des tireurs qui frappent de loin.",
	"catapult": "Nouvelle tour : la Catapulte. L'armure des chevaliers noirs arrête les flèches ; seuls de lourds rochers la percent.",
	"poison": "Nouvelle tour : l'Alchimiste. Les béliers sont bardés de fer : son poison ronge tout, armure comprise.",
	"mage": "Nouvelle tour : la Tour de mage. Les spectres des marais traversent lames, flèches et poison : seul l'éclair d'un mage les déchire.",
	"bombard": "Nouvelle tour : la Bombarde. Les tours de siège sont des forteresses roulantes : il faut un boulet de canon pour les abattre.",
	"trebuchet": "Nouvelle tour : le Trébuchet. Les nécromanciens relèvent les morts loin derrière leurs troupes : frappez-les de très loin.",
	"banner": "Nouvelle tour : l'Étendard de guerre. L'armure des champions est trop épaisse : l'étendard galvanise vos tours voisines pour la percer.",
}
# gdlint: enable=max-line-length

## Compétences : [id, tour, nom, description, coût en étoiles, prérequis, effets].
## Effets : dmg / range / splash (+ %), rate (- % du temps entre deux attaques),
## cost / upgrade (- % du prix), pierce (+ part d'armure ignorée), slow (ralentissement
## plus fort), slow_time / poison_time / stun_time (+ secondes), crit / double / stun
## (chance), corrode (+ % de dégâts subis par les ennemis empoisonnés), contagion (rayon),
## chain (+ rebonds de l'éclair), jump (+ % de distance de rebond), falloff (+ force gardée
## à chaque rebond), frost (ralentissement de l'éclair), aura / aura_pierce (bonus de
## l'étendard aux tours voisines).
const LIST := [
	["pi_portee", "pikemen", "Piques longues", "+15 % de portée.", 1, [], {"range": 0.15}],
	["pi_degats", "pikemen", "Entraînement", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["pi_cadence", "pikemen", "Formation serrée", "Frappent 10 % plus souvent.", 1, ["pi_degats"], {"rate": 0.1}],
	["pi_ralenti", "pikemen", "Crocs-en-jambe", "Ralentissent davantage les ennemis.", 2, ["pi_portee"], {"slow": 0.1}],
	["pi_perce", "pikemen", "Hampes ferrées", "Ignorent 30 % d'armure en plus.", 2, ["pi_degats"], {"pierce": 0.3}],
	["pi_prix", "pikemen", "Recrues", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["pi_embuscade", "pikemen", "Embuscade", "Ralentissement prolongé de 0,5 s.", 2, ["pi_ralenti"],
			{"slow_time": 0.5}],
	["pi_precis", "pikemen", "Coup précis", "15 % de chances de coup critique (double dégâts).", 3, ["pi_perce"],
			{"crit": 0.15}],
	["pi_muraille", "pikemen", "Muraille de piques", "15 % de chances d'immobiliser l'ennemi 0,6 s.", 4,
			["pi_embuscade"], {"stun": 0.15, "stun_time": 0.6}],
	["pi_veterans", "pikemen", "Vétérans", "+25 % de dégâts et frappent 10 % plus souvent.", 4, ["pi_precis"],
			{"dmg": 0.25, "rate": 0.1}],

	["ar_degats", "archer", "Arcs en if", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["ar_portee", "archer", "Œil de faucon", "+10 % de portée.", 1, [], {"range": 0.1}],
	["ar_cadence", "archer", "Corde tendue", "Tirent 10 % plus vite.", 1, ["ar_degats"], {"rate": 0.1}],
	["ar_perce", "archer", "Pointes d'acier", "Les flèches ignorent 30 % de l'armure.", 2, ["ar_degats"],
			{"pierce": 0.3}],
	["ar_critique", "archer", "Tir précis", "10 % de chances de coup critique (double dégâts).", 2, ["ar_portee"],
			{"crit": 0.1}],
	["ar_prix", "archer", "Charpentiers", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["ar_volee", "archer", "Volée", "20 % de chances de tirer une seconde flèche sur un autre ennemi.", 2,
			["ar_cadence"], {"double": 0.2}],
	["ar_bodkin", "archer", "Flèches bodkin", "Ignorent encore 30 % d'armure.", 3, ["ar_perce"], {"pierce": 0.3}],
	["ar_maitre", "archer", "Maître archer", "+25 % de dégâts et +10 % de chances de critique.", 4,
			["ar_critique", "ar_volee"], {"dmg": 0.25, "crit": 0.1}],
	["ar_ingenieurs", "archer", "Ingénieurs", "Améliorations 20 % moins chères et +10 % de portée.", 4, ["ar_prix"],
			{"upgrade": 0.2, "range": 0.1}],

	["ca_degats", "catapult", "Contrepoids", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["ca_portee", "catapult", "Bras long", "+10 % de portée.", 1, [], {"range": 0.1}],
	["ca_zone", "catapult", "Rochers éclatés", "+15 % de zone d'impact.", 1, ["ca_degats"], {"splash": 0.15}],
	["ca_cadence", "catapult", "Treuil", "Tirent 10 % plus vite.", 2, ["ca_portee"], {"rate": 0.1}],
	["ca_perce", "catapult", "Pierres taillées", "Ignorent 20 % d'armure en plus.", 2, ["ca_zone"], {"pierce": 0.2}],
	["ca_prix", "catapult", "Charpentiers de siège", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["ca_choc", "catapult", "Onde de choc", "20 % de chances d'étourdir les ennemis touchés 0,5 s.", 2, ["ca_zone"],
			{"stun": 0.2, "stun_time": 0.5}],
	["ca_lourds", "catapult", "Boulets lourds", "+25 % de dégâts.", 3, ["ca_perce"], {"dmg": 0.25}],
	["ca_pluie", "catapult", "Pluie de pierres", "+25 % de zone, étourdissement prolongé de 0,3 s.", 4, ["ca_choc"],
			{"splash": 0.25, "stun_time": 0.3}],
	["ca_ingenieurs", "catapult", "Ingénieurs de siège", "Améliorations 20 % moins chères, tirent 10 % plus vite.", 4,
			["ca_prix", "ca_cadence"], {"upgrade": 0.2, "rate": 0.1}],

	["po_degats", "poison", "Distillation", "+15 % de dégâts du poison.", 1, [], {"dmg": 0.15}],
	["po_portee", "poison", "Fioles légères", "+10 % de portée.", 1, [], {"range": 0.1}],
	["po_duree", "poison", "Venin tenace", "Le poison dure 1,5 s de plus.", 1, ["po_degats"], {"poison_time": 1.5}],
	["po_zone", "poison", "Grandes fioles", "+20 % de zone d'éclaboussure.", 2, ["po_portee"], {"splash": 0.2}],
	["po_corrosion", "poison", "Corrosion",
			"Les ennemis empoisonnés subissent 15 % de dégâts en plus des autres tours.", 2, ["po_degats"], {"corrode": 0.15}],
	["po_prix", "poison", "Apothicaires", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["po_contagion", "poison", "Contagion",
			"Un ennemi empoisonné par une fiole qui meurt transmet le poison à ses voisins (une seule fois).",
			2, ["po_duree"], {"contagion": 60.0}],
	["po_acide", "poison", "Acide", "Corrosion renforcée : +15 % de dégâts subis en plus.", 3, ["po_corrosion"],
			{"corrode": 0.15}],
	["po_peste", "poison", "Peste noire", "+25 % de dégâts du poison et +15 % de zone.", 4, ["po_contagion", "po_zone"],
			{"dmg": 0.25, "splash": 0.15}],
	["po_maitre", "poison", "Grand alchimiste", "Améliorations 20 % moins chères, lancent 10 % plus vite.", 4,
			["po_prix"], {"upgrade": 0.2, "rate": 0.1}],

	["ma_degats", "mage", "Runes de feu", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["ma_portee", "mage", "Œil du savant", "+10 % de portée.", 1, [], {"range": 0.1}],
	["ma_rebond", "mage", "Arc électrique", "L'éclair rebondit sur un ennemi de plus.", 1, ["ma_degats"], {"chain": 1}],
	["ma_cadence", "mage", "Incantation rapide", "Lance ses éclairs 10 % plus vite.", 2, ["ma_portee"], {"rate": 0.1}],
	["ma_prix", "mage", "Apprentis", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["ma_saut", "mage", "Foudre en chaîne", "Les rebonds portent 30 % plus loin.", 2, ["ma_rebond"], {"jump": 0.3}],
	["ma_givre", "mage", "Éclair de givre", "Les ennemis touchés sont ralentis de 20 % pendant 1 s.", 2, ["ma_cadence"],
			{"frost": 0.2}],
	["ma_puissance", "mage", "Foudre concentrée",
			"Chaque rebond perd 15 % de force de moins (90 % gardés au lieu de 75 %).", 3, ["ma_saut"], {"falloff": 0.15}],
	["ma_tempete", "mage", "Tempête", "Un rebond de plus et +20 % de dégâts.", 4, ["ma_puissance"],
			{"chain": 1, "dmg": 0.2}],
	["ma_archimage", "mage", "Archimage", "Améliorations 20 % moins chères et 10 % de chances de critique.", 4,
			["ma_prix", "ma_givre"], {"upgrade": 0.2, "crit": 0.1}],

	["bo_degats", "bombard", "Poudre fine", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["bo_portee", "bombard", "Long fût", "+10 % de portée.", 1, [], {"range": 0.1}],
	["bo_cadence", "bombard", "Écouvillon", "Tire 10 % plus vite.", 1, ["bo_degats"], {"rate": 0.1}],
	["bo_perce", "bombard", "Boulets de fer", "Ignorent 20 % d'armure en plus.", 2, ["bo_degats"], {"pierce": 0.2}],
	["bo_eclats", "bombard", "Mitraille", "+40 % de zone d'éclats.", 2, ["bo_portee"], {"splash": 0.4}],
	["bo_prix", "bombard", "Fondeurs", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["bo_choc", "bombard", "Détonation", "20 % de chances d'étourdir la cible 0,6 s.", 2, ["bo_cadence"],
			{"stun": 0.2, "stun_time": 0.6}],
	["bo_critique", "bombard", "Tir au but", "15 % de chances de coup critique (double dégâts).", 3, ["bo_perce"],
			{"crit": 0.15}],
	["bo_salve", "bombard", "Double charge", "+30 % de dégâts.", 4, ["bo_critique"], {"dmg": 0.3}],
	["bo_artilleurs", "bombard", "Maîtres artilleurs", "Améliorations 20 % moins chères, tire 10 % plus vite.", 4,
			["bo_prix", "bo_choc"], {"upgrade": 0.2, "rate": 0.1}],

	["tr_degats", "trebuchet", "Contrepoids de plomb", "+15 % de dégâts.", 1, [], {"dmg": 0.15}],
	["tr_portee", "trebuchet", "Grande verge", "+10 % de portée.", 1, [], {"range": 0.1}],
	["tr_zone", "trebuchet", "Pierres éclatées", "+15 % de zone d'impact.", 1, ["tr_degats"], {"splash": 0.15}],
	["tr_cadence", "trebuchet", "Treuil double", "Tire 10 % plus vite.", 2, ["tr_portee"], {"rate": 0.1}],
	["tr_perce", "trebuchet", "Blocs de granit", "Ignorent 20 % d'armure en plus.", 2, ["tr_zone"], {"pierce": 0.2}],
	["tr_prix", "trebuchet", "Charpentiers royaux", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["tr_choc", "trebuchet", "Fracas", "25 % de chances d'étourdir les ennemis touchés 0,8 s.", 2, ["tr_zone"],
			{"stun": 0.25, "stun_time": 0.8}],
	["tr_lourd", "trebuchet", "Rochers énormes", "+25 % de dégâts.", 3, ["tr_perce"], {"dmg": 0.25}],
	["tr_pluie", "trebuchet", "Pluie de rocs", "+25 % de zone et +10 % de dégâts.", 4, ["tr_choc"],
			{"splash": 0.25, "dmg": 0.1}],
	["tr_ingenieurs", "trebuchet", "Ingénieurs du roi", "Améliorations 20 % moins chères, tire 10 % plus vite.", 4,
			["tr_prix", "tr_cadence"], {"upgrade": 0.2, "rate": 0.1}],

	["ba_portee", "banner", "Hampe haute", "+15 % de portée.", 1, [], {"range": 0.15}],
	["ba_force", "banner", "Cri de guerre", "Les tours proches font 5 % de dégâts en plus.", 1, [], {"aura": 0.05}],
	["ba_perce", "banner", "Ordres précis", "Les tours proches ignorent 5 % d'armure en plus.", 1, ["ba_force"],
			{"aura_pierce": 0.05}],
	["ba_prix", "banner", "Tisserands", "Construction 15 % moins chère.", 2, [], {"cost": 0.15}],
	["ba_fanfare", "banner", "Fanfare", "+15 % de portée.", 2, ["ba_portee"], {"range": 0.15}],
	["ba_serment", "banner", "Serment", "Les tours proches font 10 % de dégâts en plus.", 2, ["ba_force"],
			{"aura": 0.1}],
	["ba_tactique", "banner", "Tactique", "Les tours proches ignorent 10 % d'armure en plus.", 2, ["ba_perce"],
			{"aura_pierce": 0.1}],
	["ba_ralliement", "banner", "Ralliement", "Améliorations 20 % moins chères.", 3, ["ba_prix"], {"upgrade": 0.2}],
	["ba_gloire", "banner", "Gloire",
			"Les tours proches font 10 % de dégâts en plus et ignorent 10 % d'armure en plus.", 4, ["ba_serment",
			"ba_tactique"], {"aura": 0.1, "aura_pierce": 0.1}],
	["ba_royale", "banner", "Bannière royale", "+20 % de portée.", 4, ["ba_fanfare"], {"range": 0.2}],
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
	if s.has("chain"):
		s["chain"] = int(s["chain"] + m.get("chain", 0.0))
		s["jump"] = 70.0 * (1.0 + m.get("jump", 0.0))
		s["falloff"] = 0.75 + m.get("falloff", 0.0)
		s["frost"] = m.get("frost", 0.0)
	if s.has("aura_dmg"):
		s["aura_dmg"] = s["aura_dmg"] + m.get("aura", 0.0)
		s["aura_pierce"] = s["aura_pierce"] + m.get("aura_pierce", 0.0)
	return s


## Bonus de dégâts subis par un ennemi empoisonné (compétences Corrosion et Acide).
static func corrode() -> float:
	return mods("poison").get("corrode", 0.0)


static func contagion() -> float:
	return mods("poison").get("contagion", 0.0)


static func clear_cache() -> void:
	_mods_cache.clear()
