## Étoiles par niveau, statistiques cumulées et succès, sauvegardés avec la progression
## (user://progression.cfg, sections « etoiles », « stats » et « succes »).
## Les compteurs sont gardés en mémoire et écrits à la fin de chaque niveau ou à
## chaque succès obtenu, pour ne pas écrire le fichier à chaque ennemi tué.
extends RefCounted

const Bestiary := preload("res://scripts/bestiary.gd")
const SAVE_PATH := "user://progression.cfg"
const MAX_STARS := 3

## id : [titre, description, statistique suivie, objectif].
## Les statistiques « best_* », « chapters », « generals » et « bosses » gardent le meilleur résultat, les
## autres s'additionnent.
const LIST := [
	["etoiles_10", "Écuyer", "Gagner 10 étoiles.", "stars", 10],
	["etoiles_30", "Chevalier", "Gagner 30 étoiles.", "stars", 30],
	["etoiles_60", "Seigneur", "Gagner 60 étoiles.", "stars", 60],
	["etoiles_90", "Baron", "Gagner 90 étoiles.", "stars", 90],
	["etoiles_180", "Héros du royaume", "Gagner 180 étoiles.", "stars", 180],
	["etoiles_300", "Légende du royaume", "Gagner les 300 étoiles de la campagne.", "stars", 300],
	["parfait", "Sans une égratignure", "Gagner un niveau sans perdre une seule vie.", "perfect_levels", 1],
	["parfait_chapitre", "Rempart parfait", "Obtenir 3 étoiles sur les 10 niveaux d'un chapitre.",
			"best_perfect_chapter", 1],
	["chapitre_1", "La forêt libérée", "Terminer le chapitre 1.", "chapters", 1],
	["chapitre_2", "Les Marches reprises", "Terminer le chapitre 2.", "chapters", 2],
	["chapitre_3", "La Tour d'Obsidienne abattue", "Terminer le chapitre 3.", "chapters", 3],
	["chapitre_4", "Les brumes dissipées", "Terminer le chapitre 4.", "chapters", 4],
	["chapitre_5", "Les cols franchis", "Terminer le chapitre 5.", "chapters", 5],
	["chapitre_6", "La côte délivrée", "Terminer le chapitre 6.", "chapters", 6],
	["chapitre_7", "Le trône gardé", "Terminer le chapitre 7.", "chapters", 7],
	["chapitre_8", "Le repos des rois", "Terminer le chapitre 8.", "chapters", 8],
	["chapitre_9", "Les plaines tenues", "Terminer le chapitre 9.", "chapters", 9],
	["campagne", "L'Âge Sombre vaincu", "Terminer les 100 niveaux de la campagne.", "chapters", 10],
	["tues_100", "Chasseur de pillards", "Abattre 100 ennemis.", "kills", 100],
	["tues_1000", "Fléau des Ténèbres", "Abattre 1 000 ennemis.", "kills", 1000],
	["tues_5000", "Faucheur", "Abattre 5 000 ennemis.", "kills", 5000],
	["beliers", "Briseur de béliers", "Détruire 25 béliers.", "kills_ram", 25],
	["seigneur", "Régicide", "Abattre un Seigneur des Ténèbres.", "kills_warlord", 1],
	["spectres", "Exorciste", "Dissiper 50 spectres.", "kills_spectre", 50],
	["sieges", "Démolisseur", "Abattre 10 tours de siège.", "kills_siege_tower", 10],
	["necromanciens", "Fin des sortilèges", "Abattre 25 nécromanciens.", "kills_necromancer", 25],
	["champions", "Tombeur de champions", "Abattre 25 champions.", "kills_champion", 25],
	["loups", "Berger de Brumeval", "Abattre 50 loups des brumes.", "kills_wolf", 50],
	["gargouilles", "Le ciel est à nous", "Abattre 50 gargouilles.", "kills_gargoyle", 50],
	["goules", "Paix aux cimetières", "Abattre 100 goules.", "kills_ghoul", 100],
	["morgane", "Rendez l'or !", "Abattre Morgane la contrebandière avant qu'elle ne s'enfuie.", "kills_morgane", 1],
	["general", "Première tête", "Abattre un général ennemi.", "generals", 1],
	["generaux", "Plus personne pour commander", "Abattre les 10 généraux ennemis.", "generals", 10],
	["boss", "Tombeur de légendes", "Abattre 5 boss différents.", "bosses", 5],
	["tous_boss", "La fin des légendes", "Abattre les 9 boss de la campagne.", "bosses", 9],
	["tours_10", "Bâtisseur", "Construire 10 tours.", "built", 10],
	["tours_100", "Architecte royal", "Construire 100 tours.", "built", 100],
	["archers", "Maître archer", "Construire 30 tours d'archers.", "built_archer", 30],
	["ameliorations", "Maître d'œuvre", "Améliorer des tours 50 fois.", "upgrades", 50],
	["forteresse", "Forteresse", "Amener une tour à son dernier niveau.", "max_level", 1],
	["tresor", "Trésor du royaume", "Gagner 10 000 pièces d'or au total.", "gold", 10000],
	["polyvalent", "Polyvalent", "Avoir 4 types de tours en même temps sur la carte.", "best_kinds", 4],
	["stratege", "Grand stratège", "Avoir les 8 types de tours en même temps sur la carte.", "best_kinds", 8],
	["minimaliste", "Minimaliste", "Gagner un niveau en construisant 4 tours au plus.", "minimal_wins", 1],
	["specialiste", "Spécialiste", "Gagner un niveau avec un seul type de tour.", "single_kind_wins", 1],
	["impatient", "Impatient", "Lancer 20 vagues avant la fin du décompte.", "early_waves", 20],
	["dernier_rempart", "Dernier rempart", "Gagner un niveau avec une seule vie restante.", "last_life_wins", 1],
	["marchand", "Marchand", "Revendre 10 tours.", "sold", 10],
	["defaite", "La défaite instruit", "Perdre un niveau.", "defeats", 1],
]

const ADMIN_PASSWORD := "12345"
const ADMIN_STARS := 99

static var _cfg: ConfigFile

## Mode admin (mot de passe 12345) : tous les niveaux et toutes les tours ouverts,
## étoiles illimitées pour l'arbre de compétences, raccourcis de test en partie.
static var admin := false

## Bac à sable des tests automatiques : rien n'est lu ni écrit sur le disque.
static var sandbox := false


## Faux pendant un niveau créé par un joueur : ni statistiques, ni succès, ni étoiles.
static var counting := true


static func _data() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		if not sandbox:
			_cfg.load(SAVE_PATH)
		admin = bool(_cfg.get_value("admin", "actif", false))
	return _cfg


static func is_admin() -> bool:
	_data()
	return admin


static func set_admin(on: bool) -> void:
	admin = on
	_data().set_value("admin", "actif", on)
	save()


static func save() -> void:
	if sandbox:
		return
	# Relit la progression écrite par levels.gd avant d'écrire, pour ne pas l'écraser.
	var disk := ConfigFile.new()
	disk.load(SAVE_PATH)
	for section in ["etoiles", "stats", "succes", "competences", "admin"]:
		# La section du disque est remplacée telle quelle par celle en mémoire
		# (une compétence rendue ou une étoile retirée disparaît aussi du fichier).
		if disk.has_section(section):
			disk.erase_section(section)
		if _data().has_section(section):
			for key in _data().get_section_keys(section):
				disk.set_value(section, key, _data().get_value(section, key))
	disk.save(SAVE_PATH)


# --- Étoiles -----------------------------------------------------------------

## 3 étoiles en gardant au moins « star_lives » vies (toutes, sauf sur les niveaux de
## Levels.THREE_STARS_LIVES), 2 en gardant au moins la moitié des vies, 1 sinon.
static func stars_for(lives: int, max_lives: int, star_lives: int) -> int:
	if lives <= 0:
		return 0
	if lives >= star_lives:
		return 3
	if lives * 2 >= max_lives:
		return 2
	return 1


static func best_stars(level: int) -> int:
	return int(_data().get_value("etoiles", "n%d" % level, 0))


static func total_stars() -> int:
	var total := 0
	if _data().has_section("etoiles"):
		for key in _data().get_section_keys("etoiles"):
			total += int(_data().get_value("etoiles", key))
	return total


# --- Statistiques et succès --------------------------------------------------

static func stat(key: String) -> int:
	return int(_data().get_value("stats", key, 0))


## Ajoute n à une statistique cumulée. Renvoie les succès obtenus du coup.
static func add(key: String, n := 1) -> Array:
	# Le mode admin ne compte ni statistiques, ni succès, ni étoiles.
	if is_admin() or not counting:
		return []
	_data().set_value("stats", key, stat(key) + n)
	return _check(key)


## Garde le meilleur résultat pour une statistique.
static func best(key: String, value: int) -> Array:
	if is_admin() or not counting or value <= stat(key):
		return []
	_data().set_value("stats", key, value)
	return _check(key)


## Un ennemi abattu, et le nombre de chefs différents déjà vaincus. La tour de Vorgrim ne compte pas :
## il faut abattre celui qu'elle abrite.
static func enemy_killed(kind: String) -> Array:
	var got := add("kills") + add("kills_" + kind)
	if not Bestiary.is_chief(kind):
		return got
	var beaten := func(k: String) -> bool: return stat("kills_" + k) > 0
	return got + best("generals", chiefs("general").filter(beaten).size()) \
			+ best("bosses", chiefs("boss").filter(beaten).size())


## Tous les généraux ("general") ou tous les boss ("boss") du jeu.
static func chiefs(rank: String) -> Array:
	return Bestiary.ENEMIES.keys().filter(func(k: String) -> bool:
		return Bestiary.ENEMIES[k].get("chief", "") == rank and not Bestiary.ENEMIES[k].has("spawn_on_death"))


static func is_unlocked(id: String) -> bool:
	return bool(_data().get_value("succes", id, false))


static func unlocked_count() -> int:
	var n := 0
	for a in LIST:
		if is_unlocked(a[0]):
			n += 1
	return n


## Avancement d'un succès : [valeur actuelle, objectif].
static func progress(a: Array) -> Array:
	var v := total_stars() if a[3] == "stars" else stat(a[3])
	# Chapitres : on affiche « 0 / 1 » ou « 1 / 1 », pas le numéro du chapitre.
	if a[3] == "chapters":
		return [1 if v >= int(a[4]) else 0, 1]
	return [mini(v, a[4]), a[4]]


static func _check(key: String) -> Array:
	var got := []
	for a in LIST:
		if a[3] != key or is_unlocked(a[0]):
			continue
		var v := total_stars() if key == "stars" else stat(key)
		if v >= int(a[4]):
			_data().set_value("succes", a[0], true)
			got.append(a)
	if not got.is_empty():
		save()
	return got


## Fin de niveau gagné : enregistre les étoiles et les succès de la partie.
## s : lives, max_lives, star_lives, level, chapter, chapter_end (bool), built (tours construites
## pendant la partie), kinds_used (types de tours construits pendant la partie).
static func level_won(s: Dictionary) -> Array:
	if is_admin() or not counting:
		return []
	var got := []
	var stars := stars_for(s["lives"], s["max_lives"], s["star_lives"])
	if stars > best_stars(s["level"]):
		_data().set_value("etoiles", "n%d" % s["level"], stars)
	got += _check("stars")
	if s["lives"] >= s["max_lives"]:
		got += add("perfect_levels")
	var first: int = s["chapter"] * 10
	var all3 := true
	for i in range(first, first + 10):
		if best_stars(i) < MAX_STARS:
			all3 = false
	if all3:
		got += best("best_perfect_chapter", 1)
	if s["chapter_end"]:
		got += best("chapters", s["chapter"] + 1)
	if s["built"] <= 4:
		got += add("minimal_wins")
	if s["kinds_used"] == 1:
		got += add("single_kind_wins")
	if s["lives"] == 1:
		got += add("last_life_wins")
	save()
	return got
