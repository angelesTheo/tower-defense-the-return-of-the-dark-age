## Données d'équilibrage du jeu : tours, ennemis et vagues.
## Tout est réuni ici pour pouvoir ajuster la difficulté sans toucher au code.
extends RefCounted

const TILE := 40
const START_GOLD := 235
const START_LIVES := 20

## Part du prix total rendue à la revente d'une tour.
const SELL_RATIO := 0.7

## Points de vie supplémentaires par vague (0.2 = +20 % par vague).
const HP_GROWTH_PER_WAVE := 0.2

## Cibles au choix du joueur pour chaque tour qui tire : identifiant et nom affiché
## (« Cible : avancé », ou « l'ennemi le plus avancé » en toutes lettres).
const TARGET_MODES := {"first": "avancé", "strong": "fort", "weak": "faible"}

const TOWER_ORDER := ["pikemen", "archer", "catapult", "poison", "mage", "bombard", "trebuchet", "banner"]

## "rate" = secondes entre deux attaques. "pierce" = part de l'armure ignorée.
const TOWERS := {
	"archer": {
		"name": "Tour d'archers",
		"desc": "Tirs rapides à longue portée. Faible contre les armures.",
		"cost": 70,
		"pierce": 0.0,
		"levels": [
			{"damage": 11.0, "range": 125.0, "rate": 0.7, "upgrade": 0},
			{"damage": 17.0, "range": 135.0, "rate": 0.55, "upgrade": 65},
			{"damage": 26.0, "range": 150.0, "rate": 0.45, "upgrade": 120},
		],
	},
	"catapult": {
		"name": "Catapulte",
		"desc": "Lente, mais ses rochers écrasent les groupes et percent les armures.",
		"cost": 125,
		"pierce": 0.6,
		"levels": [
			{"damage": 26.0, "range": 145.0, "rate": 2.4, "splash": 48.0, "upgrade": 0},
			{"damage": 40.0, "range": 155.0, "rate": 2.1, "splash": 54.0, "upgrade": 105},
			{"damage": 60.0, "range": 170.0, "rate": 1.8, "splash": 60.0, "upgrade": 180},
		],
	},
	"pikemen": {
		"name": "Piquiers",
		"desc": "Courte portée. Frappent tous les ennemis proches et les ralentissent.",
		"cost": 90,
		"pierce": 0.5,
		"levels": [
			{"damage": 12.0, "range": 70.0, "rate": 1.0, "slow": 0.55, "slow_time": 1.2, "upgrade": 0},
			{"damage": 19.0, "range": 78.0, "rate": 0.9, "slow": 0.45, "slow_time": 1.4, "upgrade": 80},
			{"damage": 29.0, "range": 86.0, "rate": 0.8, "slow": 0.35, "slow_time": 1.6, "upgrade": 140},
		],
	},
	# "damage" = dégâts de poison par seconde, pendant "poison_time" secondes,
	# sans tenir compte de l'armure. "melt" = part de l'armure rongée pendant ce temps, ce qui
	# aide toutes les autres tours. Plusieurs fioles ne se cumulent pas : la plus forte l'emporte.
	"poison": {
		"name": "Alchimiste",
		"desc": "Son poison ignore l'armure et la ronge : les autres tours frappent plus fort. Lent à tuer seul.",
		"cost": 100,
		"pierce": 1.0,
		"levels": [
			{"damage": 10.0, "range": 120.0, "rate": 1.6, "splash": 45.0, "poison_time": 4.0, "melt": 0.4, "upgrade": 0},
			{"damage": 15.0, "range": 130.0, "rate": 1.4, "splash": 50.0, "poison_time": 4.5, "melt": 0.55, "upgrade": 85},
			{"damage": 22.0, "range": 140.0, "rate": 1.2, "splash": 55.0, "poison_time": 5.0, "melt": 0.7, "upgrade": 150},
		],
	},
	# Éclair magique : ignore l'armure, rebondit sur "chain" ennemis (75 % des dégâts à
	# chaque rebond). Seule arme qui blesse pleinement les spectres.
	"mage": {
		"name": "Tour de mage",
		"desc": "Éclair qui rebondit d'ennemi en ennemi et ignore l'armure. Seule arme qui blesse vraiment les spectres.",
		"cost": 130,
		"pierce": 1.0,
		"magic": true,
		"levels": [
			{"damage": 22.0, "range": 120.0, "rate": 1.4, "chain": 2, "upgrade": 0},
			{"damage": 34.0, "range": 130.0, "rate": 1.25, "chain": 3, "upgrade": 110},
			{"damage": 52.0, "range": 145.0, "rate": 1.1, "chain": 4, "upgrade": 190},
		],
	},
	# Boulet de canon : énormes dégâts sur une cible, toute petite zone.
	"bombard": {
		"name": "Bombarde",
		"desc": "Canon lent : un boulet énorme sur une seule cible, qui perce l'armure. "
				+ "Fait pour abattre les tours de siège.",
		"cost": 160,
		"pierce": 0.8,
		"levels": [
			{"damage": 110.0, "range": 115.0, "rate": 3.2, "splash": 22.0, "upgrade": 0},
			{"damage": 170.0, "range": 122.0, "rate": 2.9, "splash": 24.0, "upgrade": 130},
			{"damage": 260.0, "range": 130.0, "rate": 2.6, "splash": 26.0, "upgrade": 220},
		],
	},
	# Portée immense ; vise d'abord les nécromanciens, puis l'ennemi le plus résistant.
	"trebuchet": {
		"name": "Trébuchet",
		"desc": "Portée immense. Vise d'abord les nécromanciens, puis l'ennemi le plus résistant.",
		"target": "strong",
		"cost": 180,
		"pierce": 0.5,
		"levels": [
			{"damage": 60.0, "range": 280.0, "rate": 4.5, "splash": 40.0, "upgrade": 0},
			{"damage": 95.0, "range": 300.0, "rate": 4.1, "splash": 44.0, "upgrade": 150},
			{"damage": 140.0, "range": 330.0, "rate": 3.7, "splash": 48.0, "upgrade": 240},
		],
	},
	# Soutien : n'attaque pas. Les tours à portée gagnent "aura_dmg" de dégâts et
	# "aura_pierce" d'armure ignorée (le meilleur étendard compte, ils ne s'additionnent pas).
	"banner": {
		"name": "Étendard de guerre",
		"desc": "N'attaque pas : les tours proches frappent plus fort et percent mieux l'armure. "
				+ "Indispensable contre les champions.",
		"cost": 110,
		"pierce": 0.0,
		"support": true,
		"levels": [
			{"damage": 0.0, "range": 95.0, "rate": 1.0, "aura_dmg": 0.2, "aura_pierce": 0.25, "upgrade": 0},
			{"damage": 0.0, "range": 105.0, "rate": 1.0, "aura_dmg": 0.3, "aura_pierce": 0.35, "upgrade": 90},
			{"damage": 0.0, "range": 115.0, "rate": 1.0, "aura_dmg": 0.4, "aura_pierce": 0.45, "upgrade": 160},
		],
	},
}

## Spectres : ne subissent que ETHEREAL_FACTOR des dégâts non magiques (poison compris).
const ETHEREAL_FACTOR := 0.25

## Noms au pluriel, pour annoncer la prochaine vague.
const ENEMY_PLURALS := {"peasant": "Pillards", "soldier": "Hommes d'armes", "rider": "Éclaireurs",
	"knight": "Chevaliers noirs", "ram": "Béliers", "warlord": "Seigneurs des Ténèbres", "spectre": "Spectres",
	"siege_tower": "Tours de siège", "necromancer": "Nécromanciens", "champion": "Champions"}

## Point fort de chaque ennemi redoutable, du plus au moins urgent : le bandeau de la prochaine
## vague n'affiche que le premier. Comme sur l'écran de défaite (defeat_tips.gd), la tour à
## construire n'est jamais nommée : au joueur de trouver sa stratégie.
const WAVE_HINTS := [["warlord", "le Seigneur est blindé, mais lent."],
	["spectre", "les spectres ne craignent ni le fer, ni les flèches, ni le poison."],
	["champion", "l'armure des champions arrête presque tout."],
	["siege_tower", "une tour de siège libère ses soldats en tombant."],
	["necromancer", "les nécromanciens relèvent les morts autour d'eux."],
	["ram", "un bélier encaisse très longtemps."],
	["knight", "l'armure des chevaliers noirs use les petits coups."],
	["rider", "les éclaireurs ne restent qu'un instant à portée."]]

## "lives" = vies perdues si l'ennemi atteint le château.
const ENEMIES := {
	"peasant": {"name": "Pillard", "hp": 28.0, "speed": 68.0, "armor": 0.0, "reward": 4, "lives": 1, "radius": 9.0},
	"soldier": {"name": "Homme d'armes", "hp": 60.0, "speed": 52.0, "armor": 1.0, "reward": 6, "lives": 1,
			"radius": 10.0},
	"rider": {"name": "Éclaireur", "hp": 55.0, "speed": 100.0, "armor": 1.0, "reward": 8, "lives": 2, "radius": 11.0},
	"knight": {"name": "Chevalier noir", "hp": 170.0, "speed": 38.0, "armor": 7.0, "reward": 14, "lives": 2,
			"radius": 12.0},
	"ram": {"name": "Bélier", "hp": 650.0, "speed": 26.0, "armor": 10.0, "reward": 45, "lives": 5, "radius": 16.0},
	"warlord": {"name": "Seigneur des Ténèbres", "hp": 1500.0, "speed": 28.0, "armor": 9.0, "reward": 150, "lives": 10,
			"radius": 18.0},
	# Chapitre 4 : spectres, que seule la magie blesse vraiment.
	"spectre": {"name": "Spectre", "hp": 90.0, "speed": 60.0, "armor": 0.0, "reward": 10, "lives": 2, "radius": 10.0,
			"ethereal": true},
	# Chapitre 5 : tours de siège, énormes ; libèrent des hommes d'armes en tombant.
	"siege_tower": {"name": "Tour de siège", "hp": 1300.0, "speed": 18.0, "armor": 12.0, "reward": 70, "lives": 6,
			"radius": 18.0, "spawn_on_death": {"soldier": 4}},
	# Chapitre 6 : nécromanciens, qui relèvent les morts autour d'eux.
	"necromancer": {"name": "Nécromancien", "hp": 210.0, "speed": 30.0, "armor": 3.0, "reward": 22, "lives": 3,
			"radius": 11.0, "raise": {"every": 4.0, "count": 2, "kind": "peasant"}},
	# Chapitre 7 : champions en armure lourde.
	"champion": {"name": "Champion", "hp": 380.0, "speed": 36.0, "armor": 18.0, "reward": 24, "lives": 3,
			"radius": 13.0},
}

## Les vagues, chemins et châteaux de chaque niveau sont définis dans levels.gd.
