## Pouvoirs des généraux et des boss (bestiary.gd, "powers"). Chaque pouvoir revient à intervalle
## régulier, dès que le chef est entré sur la carte : au joueur d'observer son rythme.
##  "summon" : fait venir "count" ennemis "kind" ; "ahead" : devant lui, à cette distance ;
##  "block" : jusqu'à "count" tours à portée "radius" cessent de tirer pendant "time" secondes ;
##  "guard" : les voisins ne subissent plus que "part" des dégâts ;
##  "haste" : les voisins vont "speed" fois plus vite ;
##  "veil" : les voisins deviennent insaisissables, comme des spectres ;
##  "heal" : les voisins retrouvent "part" de leur vie ;
##  "leap" : "count" voisins avancent d'un coup de "distance" ;
##  "ward" : bouclier personnel qui absorbe "part" de sa vie totale ;
##  "steal" : prend "gold" pièces, jusqu'à "most", rendues à sa mort.
extends RefCounted

## Teinte du cercle qui s'élargit autour du chef quand il use d'un pouvoir.
const COLORS := {
	"summon": Color(0.52, 0.95, 0.45), "guard": Color(1.0, 0.80, 0.34), "haste": Color(1.0, 0.45, 0.18),
	"veil": Color(0.62, 0.86, 1.0), "heal": Color(0.40, 0.95, 0.85), "leap": Color(0.72, 0.86, 0.80),
	"ward": Color(0.45, 0.95, 0.80), "steal": Color(1.0, 0.85, 0.30),
}

## Teinte du cercle et de l'entrave, selon la façon dont un chef bloque les tours.
const BLOCK_COLORS := {"glace": Color(0.55, 0.85, 1.0), "tenebres": Color(0.60, 0.25, 1.0),
	"cri": Color(0.85, 0.90, 0.85), "rocher": Color(0.72, 0.62, 0.50)}

## Attente avant le premier usage, en part de l'intervalle normal.
const FIRST_WAIT := 0.45

## Un chef ne franchit pas ce qui reste de route avant le château, et n'y pousse pas ses voisins.
const SAFE_DISTANCE := 160.0

## Au-delà, plus aucun renfort : le jeu doit rester fluide.
const MAX_FOES := 220

var _chief
var _main
var _powers: Array
var _timers: Array = []
var _stolen := 0


func _init(chief, main, powers: Array) -> void:
	_chief = chief
	_main = main
	_powers = powers
	for p in powers:
		_timers.append(p["every"] * FIRST_WAIT)


func tick(delta: float) -> void:
	if not _main.in_map(Vector2i((_chief.wpos / float(_main.TILE)).floor())):
		return
	for i in _powers.size():
		_timers[i] -= delta
		if _timers[i] <= 0.0:
			_timers[i] += _powers[i]["every"]
			_use(_powers[i])


## Le chef est vaincu : l'or volé revient au joueur.
func give_back() -> int:
	var gold := _stolen
	_stolen = 0
	return gold


func _use(p: Dictionary) -> void:
	var color: Color = COLORS.get(p["id"], Color.WHITE)
	var used := true
	match p["id"]:
		"summon":
			used = _summon(p)
		"block":
			color = BLOCK_COLORS[p["style"]]
			used = _block(p, color)
		"ward":
			_chief.raise_ward(p["part"])
		"steal":
			used = _steal(p)
		"leap":
			used = _leap(p)
		_:
			used = _bless(p)
	if used:
		_chief.cast(color, p.get("radius", 45.0))


func _neighbours(p: Dictionary) -> Array:
	return _main.enemies_in_range(_chief.wpos, p["radius"]).filter(func(e) -> bool: return e != _chief)


func _summon(p: Dictionary) -> bool:
	if _main.enemies.size() >= MAX_FOES:
		return false
	var ahead: float = minf(p.get("ahead", 0.0), maxf(0.0, _chief.distance_left() - SAFE_DISTANCE))
	for k in int(p["count"]):
		var e = _main.spawn_follower(p["kind"], _chief, 8.0 + 11.0 * k)
		if e and ahead > 0.0:
			e.advance(ahead + 8.0 + 11.0 * k)
			_main.spawn_effect("grave", e.wpos)
	return true


func _block(p: Dictionary, color: Color) -> bool:
	var near: Array = _main.towers.values().filter(func(t) -> bool:
		return t.can_be_blocked() and t.wpos.distance_to(_chief.wpos) <= p["radius"])
	near.sort_custom(func(a, b) -> bool:
		return a.wpos.distance_squared_to(_chief.wpos) < b.wpos.distance_squared_to(_chief.wpos))
	for t in near.slice(0, int(p["count"])):
		if p["style"] == "rocher":
			# Le rocher vole jusqu'à la tour, qui se retrouve sous les gravats à l'impact.
			_main.throw_rock(_chief, t, p["time"])
		else:
			t.block(p["time"], p["style"], color)
	return not near.is_empty()


func _steal(p: Dictionary) -> bool:
	var gold := mini(mini(p["gold"], int(p["most"]) - _stolen), _main.gold)
	if gold <= 0:
		return false
	_stolen += gold
	_main.lose_gold(gold, _chief.wpos)
	return true


func _leap(p: Dictionary) -> bool:
	var moved := 0
	for e in _neighbours(p) + [_chief]:
		var d: float = minf(p["distance"], e.distance_left() - SAFE_DISTANCE)
		if d <= 0.0 or moved >= int(p["count"]):
			continue
		_main.spawn_effect("mist", e.wpos)
		e.advance(d)
		_main.spawn_effect("mist", e.wpos)
		moved += 1
	return moved > 0


## Bienfaits que le chef répand autour de lui.
func _bless(p: Dictionary) -> bool:
	var near := _neighbours(p)
	for e in near:
		match p["id"]:
			"guard":
				e.receive_guard(p["part"], p["time"])
			"haste":
				e.receive_haste(p["speed"], p["time"])
			"veil":
				e.receive_veil(p["time"])
			"heal":
				e.heal(p["part"] * e.max_hp)
	return not near.is_empty()
