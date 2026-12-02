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
			{"damage": 11.0, "range": 160.0, "rate": 0.7, "upgrade": 0},
			{"damage": 17.0, "range": 175.0, "rate": 0.55, "upgrade": 65},
			{"damage": 26.0, "range": 195.0, "rate": 0.45, "upgrade": 120},
		],
	},
	"catapult": {
		"name": "Catapulte",
		"desc": "Lente, mais ses rochers écrasent les groupes et percent les armures.",
		"cost": 120,
		"pierce": 0.6,
		"levels": [
			{"damage": 30.0, "range": 190.0, "rate": 2.4, "splash": 55.0, "upgrade": 0},
			{"damage": 48.0, "range": 205.0, "rate": 2.1, "splash": 65.0, "upgrade": 100},
			{"damage": 75.0, "range": 225.0, "rate": 1.8, "splash": 75.0, "upgrade": 170},
		],
	},
	"pikemen": {
		"name": "Piquiers",
		"desc": "Courte portée. Frappent tous les ennemis proches et les ralentissent.",
		"cost": 90,
		"pierce": 0.5,
		"levels": [
			{"damage": 10.0, "range": 70.0, "rate": 1.0, "slow": 0.55, "slow_time": 1.2, "upgrade": 0},
			{"damage": 16.0, "range": 78.0, "rate": 0.9, "slow": 0.45, "slow_time": 1.4, "upgrade": 80},
			{"damage": 25.0, "range": 86.0, "rate": 0.8, "slow": 0.35, "slow_time": 1.6, "upgrade": 140},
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
			{"damage": 7.0, "range": 150.0, "rate": 1.6, "splash": 40.0, "poison_time": 4.0, "upgrade": 0},
			{"damage": 11.0, "range": 160.0, "rate": 1.4, "splash": 45.0, "poison_time": 4.5, "upgrade": 85},
			{"damage": 17.0, "range": 175.0, "rate": 1.2, "splash": 50.0, "poison_time": 5.0, "upgrade": 150},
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

## Chaque vague est une liste de groupes : type, nombre, intervalle (s) et délai de départ (s).
const WAVES := [
	[{"type": "peasant", "count": 8, "interval": 1.0, "delay": 0.0}],
	[{"type": "peasant", "count": 12, "interval": 0.7, "delay": 0.0},
	 {"type": "soldier", "count": 4, "interval": 1.2, "delay": 6.0}],
	[{"type": "soldier", "count": 10, "interval": 0.9, "delay": 0.0},
	 {"type": "rider", "count": 5, "interval": 1.0, "delay": 4.0}],
	[{"type": "peasant", "count": 15, "interval": 0.45, "delay": 0.0},
	 {"type": "soldier", "count": 8, "interval": 0.8, "delay": 5.0},
	 {"type": "knight", "count": 3, "interval": 2.0, "delay": 10.0}],
	[{"type": "soldier", "count": 10, "interval": 0.8, "delay": 0.0},
	 {"type": "ram", "count": 1, "interval": 1.0, "delay": 6.0}],
	[{"type": "rider", "count": 12, "interval": 0.55, "delay": 0.0},
	 {"type": "knight", "count": 6, "interval": 1.6, "delay": 5.0}],
	[{"type": "soldier", "count": 20, "interval": 0.5, "delay": 0.0},
	 {"type": "knight", "count": 8, "interval": 1.4, "delay": 6.0}],
	[{"type": "rider", "count": 16, "interval": 0.5, "delay": 0.0},
	 {"type": "ram", "count": 2, "interval": 5.0, "delay": 4.0}],
	[{"type": "peasant", "count": 20, "interval": 0.35, "delay": 0.0},
	 {"type": "knight", "count": 12, "interval": 1.1, "delay": 3.0},
	 {"type": "ram", "count": 2, "interval": 6.0, "delay": 10.0}],
	[{"type": "rider", "count": 15, "interval": 0.5, "delay": 0.0},
	 {"type": "knight", "count": 10, "interval": 1.2, "delay": 4.0},
	 {"type": "warlord", "count": 1, "interval": 1.0, "delay": 12.0}],
]

## Chemin des ennemis en coordonnées de cases (colonne, ligne). Commence hors de la carte.
const PATH_TILES := [
	Vector2i(-1, 2), Vector2i(2, 2), Vector2i(2, 8), Vector2i(5, 8), Vector2i(5, 1), Vector2i(8, 1),
	Vector2i(8, 9), Vector2i(11, 9), Vector2i(11, 3), Vector2i(13, 3), Vector2i(13, 5), Vector2i(14, 5),
]
## Cases occupées par le château (fin du chemin).
const CASTLE_RECT := Rect2i(14, 4, 2, 2)
