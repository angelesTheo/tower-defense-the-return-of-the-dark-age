## Tour défensive posée sur une case. Trois niveaux par type ; chaque niveau
## ajoute un étage. Son apparence et ses animations sont dans tower_look.gd.
extends Node3D

const GameData := preload("res://scripts/game_data.gd")
const Look := preload("res://scripts/tower_look.gd")
const Skills := preload("res://scripts/skills.gd")

## Hauteur de l'arme à chaque niveau. Elle règle la durée de vol des projectiles, donc
## l'équilibrage du jeu : ne pas la changer avec l'apparence (voir tower_look.gd).
const WEAPON_Y := {
	"archer": [0.432, 0.864, 1.224], "catapult": [0.36, 0.72, 1.08], "pikemen": [0.1512, 0.1512, 0.1512],
	"poison": [0.36, 0.72, 1.08], "mage": [0.432, 0.864, 1.2456], "bombard": [0.36, 0.72, 1.08],
	"trebuchet": [0.1512, 0.36, 0.36], "banner": [0.1512, 0.1512, 0.1512],
}

## Répit d'une tour entre deux entraves (secondes).
const BLOCK_REST := 5.0

var kind := ""
var tile := Vector2i.ZERO
var wpos := Vector2.ZERO
var level := 0
var spent := 0
var main

## Ennemi visé en priorité (voir GameData.TARGET_MODES et main.find_target).
var target_mode := "first"

var _data: Dictionary
var _cooldown := 0.0

## Entrave posée par un chef (glace, ténèbres, gravats…) : la tour ne tire plus. Ensuite, un
## répit la protège des suivantes.
var _blocked := 0.0
var _block_immune := 0.0
var _block_style := ""
var _block_color := Color.WHITE
var _look: Look
var _stats := {}
var _stats_level := -1


func setup(tower_kind: String, main_node, t: Vector2i) -> void:
	kind = tower_kind
	main = main_node
	tile = t
	wpos = main.tile_center(t)
	position = main.tile_3d(t)
	_data = GameData.TOWERS[kind]
	target_mode = _data.get("target", "first")
	spent = Skills.cost(kind)
	_rebuild()


func _rebuild() -> void:
	var before := _look
	_look = Look.new()
	add_child(_look)
	_look.batir(kind, level)
	if _blocked > 0.0:
		_look.entraver(_block_style, _block_color)
	if before:
		_look.reprendre(before.cap())
		before.queue_free()


## Statistiques du niveau actuel, compétences de l'arbre comprises.
func stats() -> Dictionary:
	if _stats.is_empty() or _stats_level != level:
		_stats = Skills.stats(kind, level)
		_stats_level = level
	return _stats


func display_name() -> String:
	return _data["name"]


func max_level() -> int:
	return _data["levels"].size() - 1


## Les piquiers frappent tout le monde et l'étendard ne tire pas : ils n'ont pas de cible à choisir.
func can_target() -> bool:
	return kind != "pikemen" and kind != "banner"


func can_upgrade() -> bool:
	return level < max_level()


func upgrade_cost() -> int:
	return Skills.upgrade_cost(kind, level + 1) if can_upgrade() else 0


func upgrade(cost: int) -> void:
	level += 1
	spent += cost
	_rebuild()


func sell_value() -> int:
	return int(spent * GameData.SELL_RATIO)


## Point de départ des projectiles, dans la scène 3D.
func muzzle() -> Vector3:
	return position + Vector3(0, WEAPON_Y[kind][level] + 0.25, 0)


## Tourne l'arme vers l'ennemi et joue le tir.
func _fire_at(e) -> void:
	_look.viser(e.wpos - wpos)
	_look.tirer()


## Un étendard ne tire pas : l'entraver ne servirait à rien.
func can_be_blocked() -> bool:
	return kind != "banner" and _blocked <= 0.0 and _block_immune <= 0.0


func is_blocked() -> bool:
	return _blocked > 0.0


## Un chef empêche la tour de tirer pendant "time" secondes.
func block(time: float, style: String, color: Color) -> void:
	if not can_be_blocked():
		return
	_blocked = time
	_block_style = style
	_block_color = color
	_look.entraver(style, color)
	main.tower_blocked(self)


func _process(delta: float) -> void:
	_cooldown -= delta
	if _blocked > 0.0:
		_blocked -= delta
		if _blocked <= 0.0:
			_block_immune = BLOCK_REST
			_look.liberer()
		return
	_block_immune -= delta
	if _cooldown > 0.0:
		return
	var s := stats()
	# L'étendard n'attaque pas : il renforce les tours voisines (voir main.aura_for).
	if kind == "banner":
		return
	if kind == "pikemen":
		var targets: Array = main.enemies_in_range(wpos, s["range"]).filter(func(e) -> bool: return not e.flying)
		if targets.is_empty():
			return
		var bonus := _with_banners(s)
		var boost := bonus.x
		var pierce := bonus.y
		_fire_at(targets[0])
		var shown := 0
		for e in targets:
			e.apply_slow(s["slow"], s["slow_time"])
			if s["stun"] > 0.0 and randf() < s["stun"]:
				e.apply_stun(s["stun_time"])
			e.take_damage(s["damage"] * boost * (2.0 if randf() < s["crit"] else 1.0), pierce)
			# Éclair d'impact sur les ennemis touchés (limité pour rester lisible).
			if shown < 4:
				main.spawn_effect("strike", e.wpos)
				shown += 1
		_cooldown = s["rate"]
		main.sfx.play("piques")
		return
	var target = main.find_target(self, s["range"])
	if target == null:
		return
	var bonus := _with_banners(s)
	var boost := bonus.x
	var pierce := bonus.y
	_fire_at(target)
	_cooldown = s["rate"]
	if kind == "archer":
		main.spawn_projectile("arrow", muzzle(), target, s["damage"] * boost * (2.0 if randf() < s["crit"] else 1.0),
				pierce, 0.0)
		# Volée : une seconde flèche sur un autre ennemi à portée.
		if s["double"] > 0.0 and randf() < s["double"]:
			for other in main.enemies_in_range(wpos, s["range"]):
				if other != target:
					main.spawn_projectile("arrow", muzzle(), other, s["damage"] * boost, pierce, 0.0)
					break
		main.sfx.play("arc", 0.12)
	elif kind == "poison":
		main.spawn_projectile("flask", muzzle(), target, s["damage"] * boost, s["poison_time"], s["splash"],
			{"origin": wpos, "reach": s["range"], "melt": s["melt"]})
		main.sfx.play("fiole")
	elif kind == "mage":
		_lightning(target, s, boost)
	elif kind == "bombard":
		var dmg: float = s["damage"] * boost * (2.0 if randf() < s["crit"] else 1.0)
		main.spawn_projectile("cannonball", muzzle(), target, dmg, pierce, s["splash"],
				{"stun": s["stun"], "stun_time": s["stun_time"], "origin": wpos, "reach": s["range"]})
		main.sfx.play("catapulte", 0.06)
	else:
		# Catapulte et trébuchet : rocher en cloche, dégâts de zone.
		main.spawn_projectile("boulder", muzzle(), target, s["damage"] * boost, pierce, s["splash"],
			{"stun": s["stun"], "stun_time": s["stun_time"], "origin": wpos, "reach": s["range"]})
		main.sfx.play("catapulte", 0.06)


## Multiplicateur de dégâts (x) et perforation (y), bonus des étendards voisins compris.
## Calculé seulement au moment de tirer : main.aura_for parcourt toutes les tours.
func _with_banners(s: Dictionary) -> Vector2:
	var aura: Array = main.aura_for(self)
	return Vector2(1.0 + aura[0], minf(1.0, s["pierce"] + aura[1]))


## Éclair de la tour de mage : frappe la cible puis rebondit sur les ennemis proches,
## en perdant un quart de sa force à chaque rebond. Dégâts magiques (spectres compris).
func _lightning(target, s: Dictionary, boost: float) -> void:
	var hit: Array = [target]
	var cur = target
	for k in int(s["chain"]):
		var best = null
		var best_d := INF
		for e in main.enemies_in_range(cur.wpos, s["jump"]):
			if hit.has(e):
				continue
			var d: float = e.wpos.distance_squared_to(cur.wpos)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			break
		hit.append(best)
		cur = best
	var pts: Array = [muzzle() + Vector3(0, 0.25, 0)]
	var dmg: float = s["damage"] * boost
	for e in hit:
		pts.append(main.to_3d(e.wpos, 0.45))
		var crit := 2.0 if randf() < s["crit"] else 1.0
		if s["stun"] > 0.0 and randf() < s["stun"]:
			e.apply_stun(s["stun_time"])
		if s["frost"] > 0.0:
			e.apply_slow(1.0 - s["frost"], 1.0)
		e.take_damage(dmg * crit, 1.0, true)
		dmg *= s["falloff"]
	main.spawn_bolt(pts)
	main.sfx.play("fleche", 0.15)

