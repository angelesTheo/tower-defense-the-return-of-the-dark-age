## Distribution des rôles : quels monstres peuplent chaque chapitre, et quels généraux et boss
## attendent le joueur. levels.gd calcule d'abord des vagues de soldats ; ici, une partie d'entre eux
## cède la place à des monstres de force égale, si bien que la difficulté reste celle des vagues.
extends RefCounted

const Bestiary := preload("res://scripts/bestiary.gd")

## Force de chaque ennemi, en « pillards ».
const COST := {"peasant": 1.0, "soldier": 2.2, "rider": 4.0, "knight": 8.0, "ram": 30.0, "spectre": 6.0,
	"siege_tower": 55.0, "necromancer": 15.0, "champion": 18.0,
	"wolf": 1.6, "boar": 6.5, "scarecrow": 2.8, "drummer": 9.0, "burned": 2.3, "royal_guard": 8.0, "wisp": 3.2,
	"mudman": 9.0, "frozen": 2.9, "bear": 16.0, "drowned": 2.9, "crab": 12.0, "gargoyle": 5.0, "statue": 22.0,
	"ghoul": 3.2, "coffin_bearer": 21.0, "horseman": 13.0, "pavisier": 14.0, "obsidian_guard": 15.0, "acolyte": 11.0}

## Monstres de chaque chapitre, avec le niveau (0-99) où chacun apparaît : ceux qui viennent en
## nombre remplacent des pillards et des hommes d'armes, les autres des chevaliers et des champions.
const ROSTER := [
	{"horde": {"wolf": 1}, "elite": {"boar": 6}},
	{"horde": {"wolf": 10, "scarecrow": 12}, "elite": {"boar": 10, "drummer": 16}},
	{"horde": {"burned": 21}, "elite": {"drummer": 20, "royal_guard": 24}},
	{"horde": {"wisp": 32, "drowned": 34}, "elite": {"mudman": 31}},
	{"horde": {"frozen": 41, "wolf": 45}, "elite": {"bear": 45}},
	{"horde": {"drowned": 50}, "elite": {"crab": 53}},
	{"horde": {"gargoyle": 61}, "elite": {"royal_guard": 60, "statue": 66}},
	{"horde": {"ghoul": 71}, "elite": {"royal_guard": 70, "coffin_bearer": 73}},
	{"horde": {"burned": 80, "ghoul": 81}, "elite": {"horseman": 80, "pavisier": 83}},
	{"horde": {"ghoul": 90, "gargoyle": 90}, "elite": {"horseman": 90, "acolyte": 90, "obsidian_guard": 93}},
]

## Quelques-uns suffisent à renforcer toute une troupe : le reste du groupe ne change pas.
const SUPPORTS := ["drummer", "pavisier", "acolyte"]
const MAX_SUPPORTS := 3

## Part des groupes remplacés, et vague où un nouveau monstre se présente à coup sûr.
const HORDE_SHARE := 0.55
const ELITE_SHARE := 0.45
const DEBUT_WAVE := 2

const HORDE_ROLES := ["peasant", "soldier"]
const ELITE_ROLES := ["rider", "knight", "champion"]

## Généraux (5e niveau de chaque chapitre) et boss (10e), qui arrivent dans la dernière vague :
## [ennemi, moment d'arrivée, part de sa résistance, voie, ombre d'un chef déjà vaincu].
const CHIEFS := {
	4: [["grimoald", 10.0, 0.7, 0, false]], 9: [["malgrave", 10.0, 1.0, 0, false]],
	14: [["roderic", 10.0, 1.0, 0, false]], 19: [["malgrave_risen", 10.0, 1.0, 0, false]],
	24: [["aldemar", 10.0, 1.0, 0, false]], 29: [["warlord", 10.0, 1.0, 0, false]],
	34: [["ferryman", 10.0, 1.0, 0, false]], 39: [["mist_queen", 10.0, 1.0, 0, false]],
	44: [["skarn", 10.0, 1.0, 0, false]], 49: [["vorgrim_tower", 10.0, 1.0, 0, false]],
	54: [["morgane", 10.0, 1.0, 0, false]], 59: [["drowned_admiral", 10.0, 1.0, 0, false]],
	64: [["octave", 10.0, 1.0, 0, false]], 69: [["champion_king", 10.0, 1.0, 0, false]],
	74: [["weeper", 10.0, 1.0, 0, false]], 79: [["gravedigger", 10.0, 1.0, 0, false]],
	84: [["harduin", 10.0, 1.0, 0, false]], 89: [["herald", 10.0, 1.0, 0, false]],
	94: [["constable", 10.0, 1.0, 0, false]],
	# Les ombres des quatre généraux vaincus, un peu moins résistantes chacune.
	96: [["mist_queen", 8.0, 0.35, 0, true], ["vorgrim", 18.0, 0.7, 1, true],
		["drowned_admiral", 28.0, 0.35, 0, true], ["champion_king", 38.0, 0.35, 1, true]],
	# Le Seigneur, entouré de ses deux ombres.
	99: [["warlord", 10.0, 0.3, 1, true], ["warlord", 18.0, 0.8, 0, false], ["warlord", 40.0, 0.3, 1, true]],
}

## L'escorte d'un général ou d'un boss est plus réduite que les autres groupes de la vague.
const GENERAL_ESCORT := 0.7
const BOSS_ESCORT := 0.6


## Ajoute les chefs du niveau i à sa dernière vague.
static func add_chiefs(i: int, last: Array, n_lanes: int) -> void:
	if not CHIEFS.has(i):
		return
	var boss: bool = Bestiary.ENEMIES[CHIEFS[i][0][0]]["chief"] == "boss"
	for g in last:
		g["count"] = maxi(1, int(g["count"] * (BOSS_ESCORT if boss else GENERAL_ESCORT)))
	for c in CHIEFS[i]:
		last.append({"type": c[0], "count": 1, "interval": 1.0, "delay": c[1], "lane": mini(c[3], n_lanes - 1),
				"hp": c[2], "shade": c[4]})


## Monstres d'un rôle déjà apparus au niveau i.
static func _present(i: int, role: String) -> Array:
	var from: Dictionary = ROSTER[int(i / 10.0)][role]
	return from.keys().filter(func(kind: String) -> bool: return i >= from[kind])


## Remplace une partie des soldats par les monstres du chapitre. "pace" : intervalle entre deux
## apparitions, par rapport à celui de "intervals". Les vagues reçues ne sont pas modifiées.
static func cast(i: int, waves: Array, intervals: Dictionary, pace: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729 * (i + 1)
	var out := []
	for w in waves.size():
		var groups := []
		for g in waves[w]:
			groups.append_array(_recast(i, w, waves.size(), g, intervals, pace, rng) if w > 0 else [g])
		out.append(groups)
	return out


static func _recast(i: int, w: int, n: int, g: Dictionary, intervals: Dictionary, pace: float,
		rng: RandomNumberGenerator) -> Array:
	var role := ""
	if g["type"] in HORDE_ROLES:
		role = "horde"
	elif g["type"] in ELITE_ROLES:
		role = "elite"
	else:
		return [g]
	var kinds := _present(i, role)
	# Un tirage par groupe, quoi qu'il arrive : ajouter un monstre ne rebat pas toutes les vagues.
	var luck := rng.randf()
	var pick := rng.randi()
	if kinds.is_empty():
		return [g]
	var kind: String = kinds[pick % kinds.size()]
	var share := HORDE_SHARE if role == "horde" else ELITE_SHARE
	for k in kinds:
		if ROSTER[int(i / 10.0)][role][k] == i and (w == DEBUT_WAVE or w == n - 1):
			kind = k
			share = 1.0
	if luck >= share:
		return [g]
	return _swap(g, kind, intervals, pace)


## Échange un groupe contre un monstre, à force égale. Les pillards restent pour moitié : une armée
## doit rester une foule.
static func _swap(g: Dictionary, kind: String, intervals: Dictionary, pace: float) -> Array:
	var force: float = g["count"] * COST[g["type"]]
	var part := 0.5 if g["type"] == "peasant" else 1.0
	var count := maxi(1, int(round(force * part / COST[kind])))
	if kind in SUPPORTS:
		count = mini(count, MAX_SUPPORTS)
	var monsters := g.duplicate()
	monsters["type"] = kind
	monsters["count"] = count
	monsters["interval"] = intervals[kind] * pace
	var rest := int(round((force - count * COST[kind]) / COST[g["type"]]))
	if rest < 1:
		return [monsters]
	var others := g.duplicate()
	others["count"] = rest
	# Les monstres se mêlent à la troupe : ils partent juste après ses premiers soldats.
	monsters["delay"] = g["delay"] + 0.8
	return [others, monsters]
