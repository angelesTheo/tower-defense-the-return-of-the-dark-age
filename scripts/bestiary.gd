## Tous les ennemis du jeu : soldats du Seigneur, monstres de chaque chapitre, généraux et boss.
## Les identifiants sont enregistrés dans les niveaux des joueurs : ne jamais en renommer un.
extends RefCounted

## Réglages de base d'un ennemi :
##  "hp", "speed" (unités par seconde, 40 = une case), "armor", "reward" (or), "radius" ;
##  "lives" : vies perdues s'il atteint le château ; "name", et "plural" pour annoncer les vagues.
##
## Particularités, toutes facultatives :
##  "ethereal" : seule la magie le blesse vraiment (ETHEREAL_FACTOR) ;
##  "flying" : hors d'atteinte des armes de mêlée ;
##  "immune" : ce qui ne lui fait rien, parmi "slow", "stun" et "poison" ;
##  "poison_factor", "magic_factor" : part de ces dégâts qu'il subit ;
##  "blocks" : nombre de coups arrêtés par son bouclier avant qu'il ne cède ;
##  "regen" : part de ses points de vie retrouvée chaque seconde, sauf s'il est empoisonné ;
##  "rage" : {"below": part de vie, "speed": multiplicateur} une fois blessé ;
##  "charge" : {"every", "time", "speed"} accélère à intervalles réguliers ;
##  "rise" : {"hp": part de vie, "delay"} se relève une fois ;
##  "aura" : {"radius", et "speed", "guard" (part des dégâts subis) ou "heal" (part de vie par seconde)}
##    pour ses voisins ; plusieurs auras ne s'additionnent pas, la meilleure l'emporte ;
##  "raise" : {"every", "count", "kind"} relève des morts autour de lui ;
##  "spawn_on_death" : {type: nombre} libérés quand il tombe ;
##  "chief" : "general" ou "boss" ; ses "powers" sont décrits dans powers.gd, "motto" les résume.
const ENEMIES := {
	"peasant": {"name": "Pillard", "plural": "Pillards", "hp": 28.0, "speed": 68.0, "armor": 0.0, "reward": 4,
			"lives": 1, "radius": 9.0},
	"soldier": {"name": "Homme d'armes", "plural": "Hommes d'armes", "hp": 60.0, "speed": 52.0, "armor": 1.0,
			"reward": 6, "lives": 1, "radius": 10.0},
	"rider": {"name": "Éclaireur", "plural": "Éclaireurs", "hp": 55.0, "speed": 100.0, "armor": 1.0, "reward": 8,
			"lives": 2, "radius": 11.0},
	"knight": {"name": "Chevalier noir", "plural": "Chevaliers noirs", "hp": 170.0, "speed": 38.0, "armor": 7.0,
			"reward": 14, "lives": 2, "radius": 12.0},
	"ram": {"name": "Bélier", "plural": "Béliers", "hp": 650.0, "speed": 26.0, "armor": 10.0, "reward": 45, "lives": 5,
			"radius": 16.0},
	# Chapitre 4 : spectres, que seule la magie blesse vraiment.
	"spectre": {"name": "Spectre", "plural": "Spectres", "hp": 90.0, "speed": 60.0, "armor": 0.0, "reward": 10,
			"lives": 2, "radius": 10.0, "ethereal": true},
	# Chapitre 5 : tours de siège, énormes ; libèrent des hommes d'armes en tombant.
	"siege_tower": {"name": "Tour de siège", "plural": "Tours de siège", "hp": 1300.0, "speed": 18.0, "armor": 12.0,
			"reward": 70, "lives": 6, "radius": 18.0, "spawn_on_death": {"soldier": 4}},
	# Chapitre 6 : nécromanciens, qui relèvent les morts autour d'eux.
	"necromancer": {"name": "Nécromancien", "plural": "Nécromanciens", "hp": 210.0, "speed": 30.0, "armor": 3.0,
			"reward": 22, "lives": 3, "radius": 11.0, "raise": {"every": 4.0, "count": 2, "kind": "peasant"}},
	# Chapitre 7 : champions en armure lourde.
	"champion": {"name": "Champion", "plural": "Champions", "hp": 380.0, "speed": 36.0, "armor": 18.0, "reward": 24,
			"lives": 3, "radius": 13.0},

	# --- Monstres : deux par chapitre, tirés du lieu et de son histoire ---
	"wolf": {"name": "Loup des brumes", "plural": "Loups des brumes", "hp": 26.0, "speed": 90.0, "armor": 0.0,
			"reward": 5, "lives": 1, "radius": 9.0},
	"boar": {"name": "Sanglier maudit", "plural": "Sangliers maudits", "hp": 150.0, "speed": 42.0, "armor": 3.0,
			"reward": 12, "lives": 2, "radius": 12.0, "charge": {"every": 5.0, "time": 1.4, "speed": 2.4}},
	"scarecrow": {"name": "Épouvantail maudit", "plural": "Épouvantails maudits", "hp": 46.0, "speed": 50.0, "armor": 0.0,
			"reward": 8, "lives": 1, "radius": 10.0, "rise": {"hp": 0.6, "delay": 1.4}},
	"drummer": {"name": "Tambour de guerre", "plural": "Tambours de guerre", "hp": 140.0, "speed": 44.0, "armor": 2.0,
			"reward": 16, "lives": 2, "radius": 11.0, "aura": {"radius": 75.0, "speed": 1.25}},
	"burned": {"name": "Brûlé", "plural": "Brûlés", "hp": 62.0, "speed": 56.0, "armor": 0.0, "reward": 6, "lives": 1,
			"radius": 10.0, "immune": ["poison"]},
	"royal_guard": {"name": "Garde des anciens rois", "plural": "Gardes des anciens rois", "hp": 140.0, "speed": 42.0,
			"armor": 5.0, "reward": 14, "lives": 2, "radius": 12.0, "blocks": 6},
	"wisp": {"name": "Feu follet", "plural": "Feux follets", "hp": 34.0, "speed": 96.0, "armor": 0.0, "reward": 6,
			"lives": 1, "radius": 8.0, "ethereal": true, "flying": true},
	"mudman": {"name": "Bourbeux", "plural": "Bourbeux", "hp": 260.0, "speed": 34.0, "armor": 0.0, "reward": 15,
			"lives": 2, "radius": 13.0, "regen": 0.035},
	"frozen": {"name": "Pillard gelé", "plural": "Pillards gelés", "hp": 68.0, "speed": 50.0, "armor": 3.0, "reward": 7,
			"lives": 1, "radius": 10.0, "immune": ["slow"]},
	"bear": {"name": "Ours des neiges", "plural": "Ours des neiges", "hp": 420.0, "speed": 38.0, "armor": 3.0,
			"reward": 24, "lives": 3, "radius": 15.0, "rage": {"below": 0.5, "speed": 1.7}},
	"drowned": {"name": "Noyé", "plural": "Noyés", "hp": 85.0, "speed": 46.0, "armor": 0.0, "reward": 7, "lives": 1,
			"radius": 10.0, "poison_factor": 0.35},
	"crab": {"name": "Crabe géant", "plural": "Crabes géants", "hp": 230.0, "speed": 36.0, "armor": 14.0, "reward": 18,
			"lives": 2, "radius": 14.0},
	"gargoyle": {"name": "Gargouille", "plural": "Gargouilles", "hp": 80.0, "speed": 64.0, "armor": 4.0, "reward": 10,
			"lives": 2, "radius": 11.0, "flying": true},
	"statue": {"name": "Statue vivante", "plural": "Statues vivantes", "hp": 420.0, "speed": 26.0, "armor": 22.0,
			"reward": 26, "lives": 3, "radius": 14.0, "immune": ["slow", "stun"]},
	"ghoul": {"name": "Goule", "plural": "Goules", "hp": 75.0, "speed": 60.0, "armor": 0.0, "reward": 7, "lives": 1,
			"radius": 10.0, "rage": {"below": 0.6, "speed": 1.6}},
	"coffin_bearer": {"name": "Porteur de cercueil", "plural": "Porteurs de cercueil", "hp": 300.0, "speed": 32.0,
			"armor": 6.0, "reward": 22, "lives": 3, "radius": 13.0, "spawn_on_death": {"ghoul": 3}},
	"horseman": {"name": "Cavalier noir", "plural": "Cavaliers noirs", "hp": 190.0, "speed": 70.0, "armor": 6.0,
			"reward": 18, "lives": 3, "radius": 14.0, "charge": {"every": 4.5, "time": 1.3, "speed": 1.7}},
	"pavisier": {"name": "Pavoisier", "plural": "Pavoisiers", "hp": 260.0, "speed": 34.0, "armor": 10.0, "reward": 20,
			"lives": 2, "radius": 13.0, "aura": {"radius": 70.0, "guard": 0.7}},
	"obsidian_guard": {"name": "Garde d'obsidienne", "plural": "Gardes d'obsidienne", "hp": 300.0, "speed": 38.0,
			"armor": 12.0, "reward": 20, "lives": 3, "radius": 13.0, "magic_factor": 0.3},
	"acolyte": {"name": "Acolyte noir", "plural": "Acolytes noirs", "hp": 160.0, "speed": 40.0, "armor": 2.0,
			"reward": 18, "lives": 2, "radius": 11.0, "aura": {"radius": 80.0, "heal": 0.04}},

	# --- Généraux : au 5e niveau de chaque chapitre ---
	"grimoald": {"name": "Grimoald, gardien des Pierres", "plural": "Grimoald", "hp": 700.0, "speed": 30.0, "armor": 5.0,
			"reward": 90, "lives": 6, "radius": 15.0, "chief": "general",
			"motto": "Un bouclier de runes l'enveloppe à intervalles réguliers.",
			"powers": [{"id": "ward", "every": 10.0, "part": 0.14}]},
	"roderic": {"name": "Roderic le Faucon", "plural": "Roderic", "hp": 800.0, "speed": 38.0, "armor": 5.0, "reward": 90,
			"lives": 6, "radius": 15.0, "chief": "general", "motto": "Il siffle, et ses éclaireurs accourent.",
			"powers": [{"id": "summon", "every": 9.0, "kind": "rider", "count": 2}]},
	"aldemar": {"name": "Aldemar, capitaine de la garde", "plural": "Aldemar", "hp": 850.0, "speed": 32.0, "armor": 8.0,
			"reward": 90, "lives": 6, "radius": 15.0, "chief": "general",
			"motto": "Son mur de boucliers réduit de moitié les coups sur ses voisins.",
			"powers": [{"id": "guard", "every": 9.0, "radius": 95.0, "part": 0.5, "time": 4.0}]},
	"ferryman": {"name": "Le Passeur", "plural": "Le Passeur", "hp": 850.0, "speed": 32.0, "armor": 4.0, "reward": 90,
			"lives": 6, "radius": 14.0, "chief": "general",
			"motto": "D'un coup de perche, il fait franchir la brume à ses voisins.",
			"powers": [{"id": "leap", "every": 9.0, "radius": 85.0, "count": 6, "distance": 80.0}]},
	"skarn": {"name": "Skarn, seigneur du gel", "plural": "Skarn", "hp": 950.0, "speed": 30.0, "armor": 7.0, "reward": 90,
			"lives": 6, "radius": 16.0, "chief": "general", "immune": ["slow"],
			"motto": "Son souffle prend dans la glace la tour la plus proche.",
			"powers": [{"id": "block", "every": 9.0, "radius": 170.0, "count": 1, "time": 5.0, "style": "glace"}]},
	"morgane": {"name": "Morgane la contrebandière", "plural": "Morgane", "hp": 850.0, "speed": 40.0, "armor": 4.0,
			"reward": 90, "lives": 6, "radius": 14.0, "chief": "general",
			"motto": "Elle pille votre or. Abattez-la : elle rendra tout.",
			"powers": [{"id": "steal", "every": 6.0, "gold": 12, "most": 72}]},
	"octave": {"name": "Le légat Octave", "plural": "Octave", "hp": 950.0, "speed": 32.0, "armor": 10.0, "reward": 90,
			"lives": 6, "radius": 15.0, "chief": "general", "motto": "Il sonne la charge : ses voisins courent.",
			"powers": [{"id": "haste", "every": 9.0, "radius": 105.0, "speed": 1.7, "time": 3.0}]},
	"weeper": {"name": "La Pleureuse", "plural": "La Pleureuse", "hp": 850.0, "speed": 32.0, "armor": 3.0, "reward": 90,
			"lives": 6, "radius": 14.0, "chief": "general", "immune": ["slow"],
			"motto": "Son cri fait taire toutes les tours autour d'elle.",
			"powers": [{"id": "block", "every": 9.0, "radius": 95.0, "count": 8, "time": 2.5, "style": "cri"}]},
	"harduin": {"name": "Harduin le Rouge", "plural": "Harduin", "hp": 1000.0, "speed": 40.0, "armor": 9.0, "reward": 90,
			"lives": 6, "radius": 17.0, "chief": "general", "immune": ["slow"],
			"charge": {"every": 7.0, "time": 1.8, "speed": 2.4},
			"motto": "Rien ne ralentit son destrier, et il charge.", "powers": []},
	"constable": {"name": "Le connétable d'Obsidienne", "plural": "Le connétable", "hp": 950.0, "speed": 30.0,
			"armor": 13.0, "reward": 90, "lives": 6, "radius": 16.0, "chief": "general", "magic_factor": 0.3,
			"motto": "La magie glisse sur son armure, et sa garde le rejoint.",
			"powers": [{"id": "summon", "every": 12.0, "kind": "obsidian_guard", "count": 1}]},

	# --- Boss : à la fin de chaque chapitre ---
	"malgrave": {"name": "Malgrave le nécromancien", "plural": "Malgrave", "hp": 1300.0, "speed": 28.0, "armor": 6.0,
			"reward": 150, "lives": 10, "radius": 16.0, "chief": "boss",
			"motto": "Tant qu'il marche, les morts se relèvent autour de lui.",
			"powers": [{"id": "summon", "every": 6.0, "kind": "peasant", "count": 3}]},
	"malgrave_risen": {"name": "Malgrave le Relevé", "plural": "Malgrave", "hp": 950.0, "speed": 28.0, "armor": 8.0,
			"reward": 150, "lives": 10, "radius": 16.0, "chief": "boss", "rise": {"hp": 0.5, "delay": 2.5},
			"motto": "La mort ne le retient pas : il faudra l'abattre deux fois.",
			"powers": [{"id": "summon", "every": 7.0, "kind": "soldier", "count": 2}]},
	"warlord": {"name": "Seigneur des Ténèbres", "plural": "Seigneurs des Ténèbres", "hp": 1400.0, "speed": 28.0,
			"armor": 9.0, "reward": 150, "lives": 10, "radius": 18.0, "chief": "boss",
			"motto": "Il plonge vos tours dans les ténèbres : elles cessent de tirer.",
			"powers": [{"id": "block", "every": 9.0, "radius": 180.0, "count": 2, "time": 4.0, "style": "tenebres"}]},
	"mist_queen": {"name": "La Reine des Brumes", "plural": "La Reine des Brumes", "hp": 1200.0, "speed": 28.0,
			"armor": 5.0, "reward": 150, "lives": 10, "radius": 16.0, "chief": "boss",
			"motto": "Sa brume rend ses voisins insaisissables, sauf pour la magie.",
			"powers": [{"id": "veil", "every": 9.0, "radius": 95.0, "time": 3.5},
				{"id": "summon", "every": 8.0, "kind": "wisp", "count": 2}]},
	"vorgrim_tower": {"name": "La tour de Vorgrim", "plural": "La tour de Vorgrim", "hp": 1150.0, "speed": 22.0,
			"armor": 11.0, "reward": 60, "lives": 8, "radius": 20.0, "chief": "boss", "immune": ["stun"],
			"motto": "Elle bombarde vos tours. Quand elle tombera, Vorgrim en sortira.",
			"spawn_on_death": {"vorgrim": 1, "soldier": 4},
			"powers": [{"id": "block", "every": 7.0, "radius": 200.0, "count": 1, "time": 5.0, "style": "rocher"}]},
	"vorgrim": {"name": "Vorgrim le Briseur", "plural": "Vorgrim", "hp": 600.0, "speed": 38.0, "armor": 8.0,
			"reward": 90, "lives": 8, "radius": 16.0, "chief": "boss",
			"motto": "Privé de sa tour, il fonce tête baissée.",
			"charge": {"every": 5.0, "time": 1.4, "speed": 2.0}, "powers": []},
	"drowned_admiral": {"name": "L'Amiral Noyé", "plural": "L'Amiral Noyé", "hp": 1300.0, "speed": 28.0, "armor": 7.0,
			"reward": 150, "lives": 10, "radius": 16.0, "chief": "boss", "poison_factor": 0.5,
			"motto": "Il rend ses noyés à la terre, et la marée panse leurs plaies.",
			"powers": [{"id": "summon", "every": 7.0, "kind": "drowned", "count": 2},
				{"id": "heal", "every": 10.0, "radius": 100.0, "part": 0.2}]},
	"champion_king": {"name": "Le Champion-Roi", "plural": "Le Champion-Roi", "hp": 1400.0, "speed": 26.0, "armor": 15.0,
			"reward": 150, "lives": 10, "radius": 17.0, "chief": "boss",
			"motto": "Il appelle ses champions et les couvre de son bouclier.",
			"powers": [{"id": "guard", "every": 10.0, "radius": 100.0, "part": 0.5, "time": 4.0},
				{"id": "summon", "every": 13.0, "kind": "champion", "count": 1}]},
	"gravedigger": {"name": "Le Fossoyeur des Rois", "plural": "Le Fossoyeur", "hp": 1400.0, "speed": 28.0, "armor": 7.0,
			"reward": 150, "lives": 10, "radius": 16.0, "chief": "boss",
			"motto": "Il ouvre des tombes devant lui, plus près du château.",
			"powers": [{"id": "summon", "every": 7.0, "kind": "ghoul", "count": 3, "ahead": 90.0}]},
	"herald": {"name": "Le Héraut de la Fin", "plural": "Le Héraut de la Fin", "hp": 1450.0, "speed": 28.0, "armor": 9.0,
			"reward": 150, "lives": 10, "radius": 16.0, "chief": "boss",
			"motto": "Son cor fige vos tours et fait courir ses troupes.",
			"powers": [{"id": "block", "every": 10.0, "radius": 110.0, "count": 8, "time": 3.0, "style": "cri"},
				{"id": "haste", "every": 10.0, "radius": 110.0, "speed": 1.6, "time": 3.0}]},
}

## Point fort de chaque ennemi redoutable, du plus au moins urgent : l'annonce de la prochaine
## vague n'affiche que le premier. Comme sur l'écran de défaite (defeat_tips.gd), la tour à
## construire n'est jamais nommée : au joueur de trouver sa stratégie.
const WAVE_HINTS := [
	["statue", "rien ne ralentit une statue vivante."],
	["coffin_bearer", "chaque cercueil brisé libère trois goules."],
	["obsidian_guard", "la magie glisse sur l'obsidienne."],
	["pavisier", "un pavoisier abrite ses voisins derrière son grand bouclier."],
	["acolyte", "les acolytes soignent les blessés autour d'eux."],
	["gargoyle", "les gargouilles volent au-dessus des lames."],
	["spectre", "les spectres ne craignent ni le fer, ni les flèches, ni le poison."],
	["champion", "l'armure des champions arrête presque tout."],
	["siege_tower", "une tour de siège libère ses soldats en tombant."],
	["necromancer", "les nécromanciens relèvent les morts autour d'eux."],
	["ram", "un bélier encaisse très longtemps."],
	["horseman", "les cavaliers noirs chargent dès qu'ils ont repris leur souffle."],
	["crab", "la carapace des crabes use les petits coups."],
	["bear", "un ours blessé devient enragé."],
	["drummer", "au son du tambour, tous ses voisins pressent le pas."],
	["mudman", "les bourbeux se reforment, sauf quand le poison les ronge."],
	["royal_guard", "les premiers coups se brisent sur les boucliers des gardes."],
	["boar", "un sanglier marche, puis charge."],
	["knight", "l'armure des chevaliers noirs use les petits coups."],
	["wisp", "les feux follets sont aussi insaisissables que les spectres."],
	["scarecrow", "un épouvantail abattu se relève une fois."],
	["burned", "le poison ne fait rien aux brûlés."],
	["frozen", "les pillards gelés ne ralentissent jamais."],
	["drowned", "le poison agit mal sur les noyés."],
	["ghoul", "une goule blessée court plus vite."],
	["wolf", "les loups chassent en meute, vite et serrés."],
	["rider", "les éclaireurs ne restent qu'un instant à portée."],
]


static func is_chief(kind: String) -> bool:
	return ENEMIES[kind].has("chief")


## Types qu'un ennemi peut faire apparaître : morts relevés, soldats cachés, renforts d'un chef.
static func followers(kind: String) -> Array:
	var d: Dictionary = ENEMIES[kind]
	var out: Array = d.get("spawn_on_death", {}).keys()
	if d.has("raise"):
		out.append(d["raise"]["kind"])
	for p in d.get("powers", []):
		if p.has("kind"):
			out.append(p["kind"])
	return out
