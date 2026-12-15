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

const TOWER_ORDER := ["archer", "catapult", "pikemen", "poison"]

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
	# sans tenir compte de l'armure. Plusieurs fioles ne se cumulent pas : la plus forte l'emporte.
	"poison": {
		"name": "Alchimiste",
		"desc": "Lance des fioles de poison : dégâts continus qui ignorent l'armure, en petite zone.",
		"cost": 100,
		"pierce": 1.0,
		"levels": [
			{"damage": 10.0, "range": 120.0, "rate": 1.6, "splash": 45.0, "poison_time": 4.0, "upgrade": 0},
			{"damage": 15.0, "range": 130.0, "rate": 1.4, "splash": 50.0, "poison_time": 4.5, "upgrade": 85},
			{"damage": 22.0, "range": 140.0, "rate": 1.2, "splash": 55.0, "poison_time": 5.0, "upgrade": 150},
		],
	},
}

## "lives" = vies perdues si l'ennemi atteint le château.
const ENEMIES := {
	"peasant": {"name": "Pillard", "hp": 28.0, "speed": 68.0, "armor": 0.0, "reward": 4, "lives": 1, "radius": 9.0},
	"soldier": {"name": "Homme d'armes", "hp": 60.0, "speed": 52.0, "armor": 1.0, "reward": 6, "lives": 1, "radius": 10.0},
	"rider": {"name": "Éclaireur", "hp": 55.0, "speed": 100.0, "armor": 1.0, "reward": 8, "lives": 2, "radius": 11.0},
	"knight": {"name": "Chevalier noir", "hp": 170.0, "speed": 38.0, "armor": 7.0, "reward": 14, "lives": 2, "radius": 12.0},
	"ram": {"name": "Bélier", "hp": 650.0, "speed": 26.0, "armor": 10.0, "reward": 45, "lives": 5, "radius": 16.0},
	"warlord": {"name": "Seigneur des Ténèbres", "hp": 1500.0, "speed": 28.0, "armor": 9.0, "reward": 150, "lives": 10, "radius": 18.0},
}

## Les vagues, chemins et châteaux de chaque niveau sont définis dans levels.gd.
