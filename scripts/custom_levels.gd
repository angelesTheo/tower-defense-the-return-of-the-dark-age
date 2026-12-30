## Niveaux créés par les joueurs : format, règles de dessin, enregistrement et partage.
##
## Un niveau de joueur est un dictionnaire :
##  - "title", "author", "story", "theme" (paysage, voir Levels.CHAPTERS) ;
##  - "castle" (case en haut à gauche, ou NO_CASTLE), "lanes" et "rivers" (polylignes de cases, comme dans
##    Levels.LAYOUTS), "lakes" (Rect2i), "decor" ([type, case]) ;
##  - "props" (objets posés un par un, voir props.gd) ; "nature" (forêt et camp ennemi automatiques) ;
##  - "music" (0 : selon le paysage, 1 à 100 : celle d'un niveau de la campagne, 101 : l'accueil) ;
##  - "waves" : une liste de groupes [type, nombre, voie] par vague ;
##  - "gold", "lives", "hp" (points de vie des ennemis, en %), "towers" (tours permises), "seed" ;
##  - "id" (nom du fichier) et "best" (étoiles gagnées), qui ne sont pas partagés.
## compile() le transforme en niveau jouable, au même format que Levels.get_level.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Levels := preload("res://scripts/levels.gd")
const MapBuilder := preload("res://scripts/map_builder.gd")
const Props := preload("res://scripts/props.gd")

const COLS := 16
const ROWS := 11

## Version 1 (29/12/2026) : ni objets ni musique au choix, nature toujours automatique.
const VERSION := 2

## Place du château tant qu'il n'est pas posé.
const NO_CASTLE := Vector2i(-50, -50)

## Début des codes de partage.
const CODE_PREFIX := "TRDA1-"

## Taille maximale d'un code et du niveau une fois décompressé : un code vient d'un inconnu.
const MAX_CODE := 60000
const MAX_JSON := 120000

const MAX_LEVELS := 200
const MAX_LANES := 4
const MAX_RIVERS := 3
const MAX_LAKES := 6
const MAX_DECOR := 40
const MAX_PROPS := 500
const MAX_WAVES := 20
const MAX_GROUPS := 6
const MAX_POINTS := 120

## Ennemis d'un groupe et d'une vague : au-delà, le jeu ralentit.
const MAX_COUNT := 60
const MAX_FOES := 150

## Cases qu'une voie doit parcourir sur la carte, et cases libres pour bâtir.
const MIN_LANE := 6
const MIN_FREE := 5

const TITLE_LENGTH := 40
const STORY_LENGTH := 240

## Réglages d'un niveau : [minimum, maximum].
const LIMITS := {"gold": [50, 5000], "lives": [1, 100], "hp": [20, 1500], "music": [0, 101]}

const HOME_MUSIC := "res://assets/audio/ambiance.ogg"

## Nom de chaque décor dans l'éditeur.
const DECOR_NAMES := {"mill": "Moulin", "village": "Village", "field": "Champ", "orchard": "Verger",
	"woodcutters": "Bûcherons", "range": "Champ de tir", "watch": "Cabane de guet", "rocks": "Rochers",
	"grove": "Bosquet", "stones": "Cercle de pierres", "siege": "Engins de siège", "abbey": "Abbaye",
	"graves": "Tombes", "crystals": "Cristaux", "fair": "Foire", "ruins": "Ruines", "forge": "Forge",
	"obsidian": "Obsidienne", "pond": "Mare", "stilts": "Pilotis", "reeds": "Roseaux", "deadwood": "Bois mort",
	"camp": "Campement", "warcamp": "Camp de guerre", "wreck": "Machines brisées", "boat": "Barque",
	"lighthouse": "Phare", "columns": "Colonnes", "statue": "Statue", "mausoleum": "Mausolée"}

## Dossier des niveaux du joueur (changé par les tests).
static var dir := "user://niveaux/"

## Niveau ouvert dans l'éditeur, ou joué.
static var opened := {}


# --- Création et conversion -------------------------------------------------

## Un nouveau niveau est une carte vide : le joueur crée tout, de A à Z.
static func new_level() -> Dictionary:
	return {
		"id": _new_id(), "best": 0, "title": "Mon niveau", "author": "", "story": "", "theme": "forest",
		"castle": NO_CASTLE, "lanes": [], "rivers": [], "lakes": [], "decor": [], "props": [], "nature": false,
		"music": 0, "waves": [], "gold": GameData.START_GOLD, "lives": GameData.START_LIVES, "hp": 100,
		"towers": GameData.TOWER_ORDER.duplicate(), "seed": randi() % 100000,
	}


static func _new_id() -> String:
	return "%x%06x" % [int(Time.get_unix_time_from_system()), randi() % 0x1000000]


## Vagues, résistance des ennemis et or du niveau "like" (0-99) de la campagne, adaptés à la
## longueur et au nombre des voies dessinées.
static func fill_waves(l: Dictionary, like: int) -> void:
	var lanes: Array = l["lanes"]
	var rng := RandomNumberGenerator.new()
	rng.seed = l["seed"] + like
	var reach := 1.0 if lanes.is_empty() else Levels.reach(lanes)
	var few := Levels.make_waves(like, rng, maxi(1, lanes.size()), reach)
	var many := Levels.cast_waves(like, Levels.crowd_waves(like, few, maxi(1, lanes.size())))
	many = many.map(_within_limits)
	l["waves"] = many.map(func(wave: Array) -> Array:
		return wave.map(func(g: Dictionary) -> Array: return [g["type"], g["count"], g["lane"]]))
	# Dans un niveau de joueur, chaque ennemi rapporte tout son or : une armée y paie bien plus
	# de tours que dans la campagne, alors ses soldats résistent mieux.
	l["hp"] = clampi(int(round(Levels.HP_SCALE[like] / Levels.bounty(few, many) * 100.0)),
			LIMITS["hp"][0], LIMITS["hp"][1])
	l["gold"] = Levels.start_gold(like, maxi(1, lanes.size()))


## Une vague de la campagne ramenée aux limites d'un niveau de joueur. Les ombres des chefs vaincus
## n'y ont pas leur place : elles y seraient de vrais chefs, à pleine puissance.
static func _within_limits(wave: Array) -> Array:
	var groups := []
	for g: Dictionary in wave:
		if g.get("shade", false):
			continue
		var kept := g.duplicate()
		kept["count"] = mini(g["count"], MAX_COUNT)
		groups.append(kept)
	while groups.size() > MAX_GROUPS:
		var weakest := {}
		for g in groups:
			if not GameData.Bestiary.is_chief(g["type"]) and (weakest.is_empty() or _force(g) < _force(weakest)):
				weakest = g
		groups.erase(weakest)
	return groups


static func _force(g: Dictionary) -> float:
	return g["count"] * Levels.Casting.COST[g["type"]]


## Niveau jouable, au format de Levels.get_level.
static func compile(l: Dictionary) -> Dictionary:
	var chapter := chapter_of(l["theme"])
	var layout := {"lanes": l["lanes"], "rivers": l["rivers"], "lakes": l["lakes"]}
	return {
		"index": -1, "custom": l["id"], "author": l["author"], "chapter": chapter, "theme": l["theme"],
		"title": l["title"], "story": l["story"], "path": [] if l["lanes"].is_empty() else l["lanes"][0],
		"lanes": l["lanes"], "castle": Rect2i(l["castle"], Vector2i(2, 2)), "rivers": l["rivers"],
		"lakes": l["lakes"], "water": Levels.water_tiles(layout), "decor": l["decor"], "waves": _timed_waves(l),
		"towers": l["towers"], "gold": l["gold"], "lives": l["lives"], "star_lives": l["lives"],
		"hp_mult": l["hp"] / 100.0, "seed": l["seed"],
		"music": music_of(l), "props": l["props"], "nature": l["nature"],
	}


static func music_of(l: Dictionary) -> String:
	if l["music"] > Levels.count():
		return HOME_MUSIC
	if l["music"] > 0:
		return Levels.music_path(l["music"] - 1)
	return Levels.music_path(chapter_of(l["theme"]) * Levels.LEVELS_PER_CHAPTER
			+ int(l["seed"]) % Levels.LEVELS_PER_CHAPTER)


static func chapter_of(theme: String) -> int:
	for i in Levels.CHAPTERS.size():
		if Levels.CHAPTERS[i]["theme"] == theme:
			return i
	return 0


## Les groupes d'une vague se suivent au même rythme que dans la campagne.
static func _timed_waves(l: Dictionary) -> Array:
	var out := []
	for wave in l["waves"]:
		var groups := []
		var delay := 0.0
		for g in wave:
			var interval: float = Levels.INTERVAL.get(g[0], Levels.CHIEF_INTERVAL)
			groups.append({"type": g[0], "count": g[1], "lane": g[2], "interval": interval, "delay": delay})
			delay += 3.0 + g[1] * interval * 0.5
		out.append(groups)
	return out


static func foes_in(wave: Array) -> int:
	var n := 0
	for g in wave:
		n += int(g[1])
	return n


# --- Géométrie ---------------------------------------------------------------

static func in_map(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < COLS and t.y < ROWS


static func has_castle(l: Dictionary) -> bool:
	return l["castle"] != NO_CASTLE


static func castle_rect(l: Dictionary) -> Rect2i:
	return Rect2i(l["castle"], Vector2i(2, 2))


## Case hors de la carte d'où l'on entre sur une case du bord. Les ennemis n'arrivent pas par
## la droite, cachée par le panneau du jeu ; une rivière peut y passer (any_side).
static func outside_of(t: Vector2i, any_side := false) -> Vector2i:
	if t.x == 0:
		return Vector2i(-1, t.y)
	if t.y == 0:
		return Vector2i(t.x, -1)
	if t.y == ROWS - 1:
		return Vector2i(t.x, ROWS)
	if any_side and t.x == COLS - 1:
		return Vector2i(COLS, t.y)
	return t


## Garde seulement les coins d'une suite de cases voisines.
static func corners(tiles: Array) -> Array:
	var out := [tiles[0]]
	for k in range(1, tiles.size() - 1):
		if tiles[k] - tiles[k - 1] != tiles[k + 1] - tiles[k]:
			out.append(tiles[k])
	out.append(tiles[tiles.size() - 1])
	return out


static func _tile_set(polylines: Array) -> Dictionary:
	var out := {}
	for pts in polylines:
		for t in Levels.polyline_tiles(pts):
			out[t] = true
	return out


static func path_tiles(l: Dictionary) -> Dictionary:
	return _tile_set(l["lanes"])


static func lake_tiles(l: Dictionary) -> Dictionary:
	var out := {}
	for r: Rect2i in l["lakes"]:
		for t in rect_tiles(r):
			out[t] = true
	return out


static func rect_tiles(r: Rect2i) -> Array:
	var out := []
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	return out


static func decor_rect(item: Array) -> Rect2i:
	return Rect2i(item[1], MapBuilder.FOOT[item[0]])


## Prolonge un tracé (suite de cases voisines) jusqu'à la case "to", en ligne droite ou avec un
## seul virage. Une route s'arrête en atteignant le château. Renvoie [] si c'est impossible.
static func extend(l: Dictionary, tiles: Array, to: Vector2i, river := false) -> Array:
	var from: Vector2i = tiles[tiles.size() - 1]
	var best := []
	for elbow in [Vector2i(to.x, from.y), Vector2i(from.x, to.y)]:
		var pts := [from, elbow, to]
		var got := _walk(l, tiles, Levels.polyline_tiles(pts).slice(1), river)
		if not got.is_empty() and (best.is_empty() or corners(got).size() < corners(best).size()):
			best = got
	return best


static func _walk(l: Dictionary, tiles: Array, steps: Array, river: bool) -> Array:
	var out := tiles.duplicate()
	var castle := castle_rect(l)
	var lakes := lake_tiles(l)
	var rivers := _tile_set(l["rivers"])
	for t: Vector2i in steps:
		var n := out.size()
		if not in_map(t) or lakes.has(t) or (n > 1 and out[n - 2] == t):
			return []
		if river and (castle.has_point(t) or rivers.has(t) or out.has(t)):
			return []
		out.append(t)
		if castle.has_point(t):
			break
	var lanes: Array = l["lanes"].duplicate()
	var streams: Array = l["rivers"].duplicate()
	(streams if river else lanes).append(corners(out))
	return [] if _bad_bridge(lanes, streams, out[out.size() - 1]) else out


## Vrai si une route et une rivière se croisent ailleurs que sur un pont droit.
## "open" : dernière case d'un tracé en cours, dont on ne connaît pas encore la suite.
static func _bad_bridge(lanes: Array, rivers: Array, open := Vector2i(-99, -99)) -> bool:
	var road := _links(lanes)
	var stream := _links(rivers)
	for t in stream:
		if not road.has(t) or t == open:
			continue
		var a: Array = road[t].keys()
		var b: Array = stream[t].keys()
		if a.size() != 2 or b.size() != 2 or a[0] + a[1] != Vector2i.ZERO or b[0] + b[1] != Vector2i.ZERO:
			return true
		if absi(a[0].x) == absi(b[0].x):
			return true
	return false


## Directions reliées à chaque case d'un ensemble de tracés : { case: { direction: true } }.
static func _links(polylines: Array) -> Dictionary:
	var out := {}
	for pts in polylines:
		var tiles: Array = Levels.polyline_tiles(pts)
		for k in range(1, tiles.size()):
			out.get_or_add(tiles[k - 1], {})[tiles[k] - tiles[k - 1]] = true
			out.get_or_add(tiles[k], {})[tiles[k - 1] - tiles[k]] = true
	return out


## Première erreur de dessin du plan (texte pour le joueur), ou "" s'il est correct.
static func layout_error(l: Dictionary) -> String:
	var castle := castle_rect(l)
	if has_castle(l) and not Rect2i(0, 0, COLS, ROWS).encloses(castle):
		return "Le château doit tenir sur la carte."
	for pts in l["lanes"]:
		var why := _lane_error(Levels.polyline_tiles(pts), castle)
		if why != "":
			return why
	var wet := {}
	for pts in l["rivers"]:
		var tiles: Array = Levels.polyline_tiles(pts)
		if tiles.size() < 3 or in_map(tiles[0]) or in_map(tiles[tiles.size() - 1]):
			return "Une rivière va d'un bord de la carte à un autre."
		for t in tiles:
			if wet.has(t):
				return "Deux rivières ne peuvent pas se croiser."
			wet[t] = true
		for t in tiles.slice(1, tiles.size() - 1):
			if not in_map(t):
				return "Une rivière va d'un bord de la carte à un autre."
	if _bad_bridge(l["lanes"], l["rivers"]):
		return "Un pont doit franchir la rivière tout droit."
	var road := path_tiles(l)
	for r: Rect2i in l["lakes"]:
		for t in rect_tiles(r):
			if not in_map(t) or wet.has(t) or road.has(t):
				return "Un lac ne peut recouvrir ni la route ni une autre étendue d'eau."
			wet[t] = true
	for t in rect_tiles(castle):
		if wet.has(t):
			return "Le château ne peut pas être sur l'eau."
	return ""


static func _lane_error(tiles: Array, castle: Rect2i) -> String:
	var n := tiles.size()
	var entry: Vector2i = tiles[0]
	if in_map(entry) or entry.x >= COLS:
		return "Une route part du bord gauche, du haut ou du bas de la carte."
	if not castle.has_point(tiles[n - 1]):
		return "Une route doit finir au château."
	for k in range(1, n):
		if not in_map(tiles[k]) or (k < n - 1 and castle.has_point(tiles[k])):
			return "Une route ne peut ni sortir de la carte ni traverser le château."
		if k > 1 and tiles[k] == tiles[k - 2]:
			return "Une route ne peut pas faire demi-tour."
	if n - 2 < MIN_LANE:
		return "Route trop courte : il faut au moins %d cases avant le château." % MIN_LANE
	return ""


## Vrai si un décor peut être posé : ni route, ni eau, ni château, ni autre décor.
static func decor_fits(l: Dictionary, item: Array) -> bool:
	var r := decor_rect(item)
	if not Rect2i(0, 0, COLS, ROWS).encloses(r) or r.intersects(castle_rect(l).grow(1)):
		return false
	for other in l["decor"]:
		if decor_rect(other).intersects(r):
			return false
	return _decor_on_grass(l, r)


static func _decor_on_grass(l: Dictionary, r: Rect2i) -> bool:
	var road := path_tiles(l)
	var lakes := lake_tiles(l)
	var rivers := _tile_set(l["rivers"])
	return rect_tiles(r).all(func(t): return not (road.has(t) or lakes.has(t) or rivers.has(t)))


## Retire les décors recouverts par une route, de l'eau, le château ou un décor précédent.
static func drop_covered_decor(l: Dictionary) -> void:
	var all: Array = l["decor"]
	l["decor"] = []
	for item in all:
		if decor_fits(l, item):
			l["decor"].append(item)


## Vrai si un objet peut être posé là : n'importe où sur l'herbe visible, même hors du plateau.
## Seuls les sols évitent les routes et les rivières, qui ont déjà le leur.
static func prop_fits(l: Dictionary, prop: Array) -> bool:
	if not Rect2(Props.AREA).has_point(Vector2(prop[1], prop[2]) / 100.0):
		return false
	if not Props.is_ground(prop[0]):
		return true
	var taken := path_tiles(l)
	taken.merge(_tile_set(l["rivers"]))
	return not Props.tiles(prop).any(func(t): return taken.has(t))


## Ajoute un objet ; un sol remplace ceux qu'il recouvre.
static func add_prop(l: Dictionary, prop: Array) -> void:
	if Props.is_ground(prop[0]):
		var under := Props.tiles(prop)
		var covered := func(p): return Props.is_ground(p[0]) and Props.tiles(p).any(func(t): return under.has(t))
		l["props"] = l["props"].filter(func(p): return not covered.call(p))
	l["props"].append(prop)


## Position dans "props" de l'objet visé par un point, ou -1. Le plus haut d'une pile d'abord,
## puis le plus proche ; un sol ne compte que s'il n'y a rien dessus.
static func prop_at(l: Dictionary, point: Vector2) -> int:
	var best := -1
	var best_score := INF
	for i in l["props"].size():
		var p: Array = l["props"][i]
		# Un petit objet reste facile à viser.
		var r: Rect2 = Props.area(p)
		if not Props.is_ground(p[0]):
			r = r.grow(maxf(0.0, 0.2 - minf(r.size.x, r.size.y) / 2.0))
		if not r.has_point(point):
			continue
		var score: float = point.distance_to(Vector2(p[1], p[2]) / 100.0) - p[5] / 10.0
		if Props.is_ground(p[0]):
			score += 1000.0
		if score <= best_score:
			best = i
			best_score = score
	return best


## Hauteur où poser un objet pour l'empiler sur ce qui se trouve déjà à cet endroit.
static func pile_height(l: Dictionary, point: Vector2) -> int:
	var high := 0
	for p in l["props"]:
		if Props.area(p).has_point(point):
			high = maxi(high, Props.top(p))
	return mini(high, Props.MAX_HEIGHT)


## Déplace le château et raccorde chaque route à sa nouvelle place. Une route impossible à
## raccorder est retirée. Renvoie le nombre de routes perdues, ou -1 si la place est interdite.
static func move_castle(l: Dictionary, to: Vector2i) -> int:
	var moved := l.duplicate(true)
	var old := castle_rect(l)
	moved["castle"] = to
	moved["lanes"] = []
	if layout_error(moved) != "":
		return -1
	var lost := 0
	# Nouveau numéro de chaque route ; les ennemis d'une route perdue passent par la première.
	var numbers := []
	for pts in l["lanes"]:
		var lane := _reroute(moved, Levels.polyline_tiles(pts), old)
		numbers.append(0 if lane.is_empty() else moved["lanes"].size())
		if lane.is_empty():
			lost += 1
		else:
			moved["lanes"].append(lane)
	l["castle"] = to
	l["lanes"] = moved["lanes"]
	for wave in l["waves"]:
		for g in wave:
			g[2] = numbers[g[2]] if g[2] < numbers.size() else 0
	drop_covered_decor(l)
	return lost


static func _reroute(l: Dictionary, tiles: Array, old: Rect2i) -> Array:
	var castle := castle_rect(l)
	for k in tiles.size():
		if castle.has_point(tiles[k]):
			return _checked(l, tiles.slice(0, k + 1))
	while tiles.size() > 2 and old.has_point(tiles[tiles.size() - 1]):
		tiles = tiles.slice(0, tiles.size() - 1)
	# On raccourcit la route case par case jusqu'à trouver un raccord en un seul virage.
	while tiles.size() >= 2:
		var best := []
		for goal in rect_tiles(castle):
			var got := extend(l, tiles, goal)
			if not got.is_empty() and (best.is_empty() or got.size() < best.size()):
				got = got if not _checked(l, got).is_empty() else []
				best = got if not got.is_empty() else best
		if not best.is_empty():
			return corners(best)
		tiles = tiles.slice(0, tiles.size() - 1)
	return []


static func _checked(l: Dictionary, tiles: Array) -> Array:
	var probe := l.duplicate()
	probe["lanes"] = l["lanes"] + [corners(tiles)]
	return corners(tiles) if layout_error(probe) == "" else []


## Après le retrait d'une route, les groupes d'ennemis qui la suivaient passent par la première.
static func fix_lane_numbers(l: Dictionary, removed: int) -> void:
	for wave in l["waves"]:
		for g in wave:
			if g[2] == removed:
				g[2] = 0
			elif g[2] > removed:
				g[2] -= 1


## Tout ce qui empêche de jouer le niveau, en clair ; vide s'il est prêt.
static func problems(l: Dictionary) -> Array:
	var out := []
	var why := layout_error(l)
	if why != "":
		out.append(why)
	if not has_castle(l):
		out.append("Posez le château à défendre.")
	if l["lanes"].is_empty():
		out.append("Dessinez au moins une route jusqu'au château.")
	if l["waves"].is_empty():
		out.append("Ajoutez au moins une vague d'ennemis.")
	for w in l["waves"].size():
		if l["waves"][w].is_empty():
			out.append("La vague %d est vide." % (w + 1))
		elif foes_in(l["waves"][w]) > MAX_FOES:
			out.append("La vague %d dépasse %d ennemis." % [w + 1, MAX_FOES])
	if l["towers"].is_empty():
		out.append("Autorisez au moins une tour.")
	elif l["towers"].all(func(k): return GameData.TOWERS[k].has("support")):
		out.append("Autorisez au moins une tour qui attaque.")
	if why == "" and free_tiles(l) < MIN_FREE:
		out.append("Il ne reste pas assez de place pour les tours.")
	return out


## Nombre de cases où l'on pourra bâtir.
static func free_tiles(l: Dictionary) -> int:
	var taken := path_tiles(l)
	taken.merge(lake_tiles(l))
	taken.merge(_tile_set(l["rivers"]))
	for t in rect_tiles(castle_rect(l)):
		taken[t] = true
	for item in l["decor"]:
		for t in rect_tiles(decor_rect(item)):
			taken[t] = true
	for p in l["props"]:
		if not Props.SMALL.has(p[0]):
			for t in Props.tiles(p):
				taken[t] = true
	return COLS * ROWS - taken.keys().filter(in_map).size()


# --- Lecture et écriture -------------------------------------------------------

## Forme simple (listes et nombres) pour le fichier JSON et les codes de partage.
static func to_data(l: Dictionary) -> Dictionary:
	return {
		"v": VERSION, "title": l["title"], "author": l["author"], "story": l["story"], "theme": l["theme"],
		"castle": _xy(l["castle"]) if has_castle(l) else null, "lanes": l["lanes"].map(func(p): return p.map(_xy)),
		"rivers": l["rivers"].map(func(p): return p.map(_xy)),
		"lakes": l["lakes"].map(func(r): return _xy(r.position) + _xy(r.size)),
		"decor": l["decor"].map(func(d): return [d[0]] + _xy(d[1])),
		"waves": l["waves"], "gold": l["gold"], "lives": l["lives"], "hp": l["hp"], "towers": l["towers"],
		"seed": l["seed"], "props": l["props"], "nature": l["nature"], "music": l["music"],
	}


static func _xy(t: Vector2i) -> Array:
	return [t.x, t.y]


## Relit un niveau venu d'un fichier ou d'un code. Rien n'est tenu pour acquis : les valeurs sont
## bornées, et un plan mal formé donne {}.
static func from_data(raw: Variant) -> Dictionary:
	var version := _int(raw.get("v"), 0, 999) if raw is Dictionary else 0
	if version < 1 or version > VERSION:
		return {}
	var l := new_level()
	l["title"] = _text(raw.get("title"), TITLE_LENGTH)
	if l["title"] == "":
		l["title"] = "Sans titre"
	l["author"] = _text(raw.get("author"), TITLE_LENGTH)
	l["story"] = _text(raw.get("story"), STORY_LENGTH)
	if Levels.CHAPTERS.any(func(c): return c["theme"] == str(raw.get("theme"))):
		l["theme"] = str(raw["theme"])
	for key in LIMITS:
		l[key] = _int(raw.get(key), LIMITS[key][0], LIMITS[key][1])
	l["seed"] = _int(raw.get("seed"), 0, 99999)
	var allowed := _list(raw.get("towers"), 99)
	l["towers"] = GameData.TOWER_ORDER.filter(func(k): return allowed.has(k))
	if raw.get("castle") != null:
		l["castle"] = _point(raw["castle"])
	l["nature"] = version == 1 or is_same(raw.get("nature"), true)
	l["lanes"] = _polylines(raw.get("lanes"), MAX_LANES)
	l["rivers"] = _polylines(raw.get("rivers"), MAX_RIVERS)
	l["lakes"] = []
	for r in _list(raw.get("lakes"), MAX_LAKES):
		var v := _list(r, 4)
		if v.size() == 4:
			var size := Vector2i(_int(v[2], 2, COLS), _int(v[3], 2, ROWS))
			l["lakes"].append(Rect2i(_point(v.slice(0, 2)), size))
	l["waves"] = _read_waves(raw.get("waves"), maxi(1, l["lanes"].size()))
	l["decor"] = []
	if layout_error(l) != "":
		return {}
	for d in _list(raw.get("decor"), MAX_DECOR):
		var v := _list(d, 3)
		if v.size() == 3 and v[0] is String and MapBuilder.FOOT.has(v[0]):
			var item := [v[0], _point(v.slice(1))]
			if decor_fits(l, item):
				l["decor"].append(item)
	l["props"] = _read_props(raw.get("props"))
	return l


static func _read_props(raw: Variant) -> Array:
	var out := []
	for p in _list(raw, MAX_PROPS):
		var v := _list(p, 6)
		if v.size() != 6 or not v[0] is String or Props.title(v[0]) == "":
			continue
		var prop := [v[0], _int(v[1], Props.AREA.position.x * 100, Props.AREA.end.x * 100 - 1),
			_int(v[2], Props.AREA.position.y * 100, Props.AREA.end.y * 100 - 1), _int(v[3], 0, 359),
			_int(v[4], Props.SIZES[0], Props.SIZES[1]), _int(v[5], 0, Props.MAX_HEIGHT)]
		if Props.is_ground(v[0]):
			prop[3] = prop[3] / 90 * 90
			var at := Props.snap(v[0], Vector2(prop[1], prop[2]) / 100.0, prop[3])
			prop = [v[0], roundi(at.x * 100), roundi(at.y * 100), prop[3], 100, 0]
		out.append(prop)
	return out


static func _read_waves(raw: Variant, n_lanes: int) -> Array:
	var out := []
	for wave in _list(raw, MAX_WAVES):
		var groups := []
		for g in _list(wave, MAX_GROUPS):
			var v := _list(g, 3)
			if v.size() == 3 and v[0] is String and GameData.ENEMIES.has(v[0]):
				groups.append([v[0], _int(v[1], 1, MAX_COUNT), _int(v[2], 0, n_lanes - 1)])
		out.append(groups)
	return out


static func _list(v: Variant, limit: int) -> Array:
	return v.slice(0, limit) if v is Array else []


static func _int(v: Variant, low: int, high: int) -> int:
	return int(clampf(v, low, high)) if (v is float or v is int) and is_finite(v) else low


## Texte sur une ligne, sans caractère de contrôle.
static func _text(v: Variant, limit: int) -> String:
	return v.left(limit * 4).strip_escapes().strip_edges().left(limit) if v is String else ""


## Case, éventuellement juste au bord de la carte (entrée d'une route) ; hors carte si illisible.
static func _point(v: Variant) -> Vector2i:
	var p := _list(v, 2)
	if p.size() != 2:
		return Vector2i(-1, -1)
	return Vector2i(_int(p[0], -1, COLS), _int(p[1], -1, ROWS))


## Seules les lignes droites entre deux points sont gardées (Levels.polyline_tiles l'exige).
static func _polylines(raw: Variant, limit: int) -> Array:
	var out := []
	for line in _list(raw, limit):
		var pts := []
		for p in _list(line, MAX_POINTS):
			var t := _point(p)
			if not pts.is_empty():
				var last: Vector2i = pts[pts.size() - 1]
				if t == last or (t.x != last.x and t.y != last.y):
					continue
			pts.append(t)
		if pts.size() >= 2:
			out.append(pts)
	return out


# --- Fichiers du joueur ----------------------------------------------------------

## Tous les niveaux enregistrés, du plus récent au plus ancien.
static func list() -> Array:
	var out := []
	var files := Array(DirAccess.get_files_at(dir)) if DirAccess.dir_exists_absolute(dir) else []
	files.sort()
	files.reverse()
	for file in files:
		if file.get_extension() == "json":
			var l := load_level(file.get_basename())
			if not l.is_empty():
				out.append(l)
	return out


static func load_level(id: String) -> Dictionary:
	var path := dir + id + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var raw = _parse(FileAccess.get_file_as_string(path))
	var l := from_data(raw)
	if not l.is_empty():
		l["id"] = id
		l["best"] = _int(raw.get("best"), 0, 3)
	return l


static func save(l: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir + l["id"] + ".json", FileAccess.WRITE)
	if f == null:
		return false
	var data := to_data(l)
	data["best"] = l["best"]
	return f.store_string(JSON.stringify(data))


static func remove(id: String) -> void:
	DirAccess.remove_absolute(dir + id + ".json")


static func copy_of(l: Dictionary) -> Dictionary:
	var c := l.duplicate(true)
	c["id"] = _new_id()
	c["best"] = 0
	c["title"] = (l["title"] + " (copie)").left(TITLE_LENGTH)
	return c


## Garde le meilleur nombre d'étoiles d'un niveau de joueur.
static func record_win(id: String, stars: int) -> void:
	var l := load_level(id)
	if not l.is_empty() and stars > l["best"]:
		l["best"] = stars
		save(l)
		if opened.get("id") == id:
			opened["best"] = stars


static func _parse(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null


# --- Partage ---------------------------------------------------------------------

## Code à copier-coller pour partager un niveau : le JSON compressé, en base 64.
static func to_code(l: Dictionary) -> String:
	var bytes := JSON.stringify(to_data(l)).to_utf8_buffer()
	return CODE_PREFIX + Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE))


## Niveau décrit par un code, ou {} si le code est incomplet ou abîmé.
static func from_code(code: String) -> Dictionary:
	# Une messagerie peut couper le code en plusieurs lignes.
	var text := "".join(code.split("\n")).replace("\r", "").replace(" ", "").replace("\t", "")
	if not text.begins_with(CODE_PREFIX) or text.length() > MAX_CODE:
		return {}
	text = text.trim_prefix(CODE_PREFIX)
	var valid := RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")
	if text.length() % 4 != 0 or valid.search(text) == null:
		return {}
	var bytes := Marshalls.base64_to_raw(text).decompress_dynamic(MAX_JSON, FileAccess.COMPRESSION_DEFLATE)
	return {} if bytes.is_empty() else from_data(_parse(bytes.get_string_from_utf8()))
