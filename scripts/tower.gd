## Tour défensive posée sur une case. Trois niveaux par type ; chaque niveau
## ajoute un étage (modèles du Kenney Tower Defense Kit).
extends Node3D

const GameData := preload("res://scripts/game_data.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/mesh_kit.gd")
const Skills := preload("res://scripts/skills.gd")

## Échelle des tours : assez basses pour ne pas masquer le chemin.
const SCALE := 0.72

## Durée du coup de pique (aller-retour).
const PIKE_ANIM := 0.4

## Angle des piques : levées au repos, abaissées à l'horizontale pour l'estoc.
const PIKE_REST := 12.0
const PIKE_THRUST := 80.0

## Étages par niveau et arme posée au sommet.
const LOOKS := {
	"archer": {"stack": [["td/tower-round-bottom-a"], ["td/tower-round-bottom-a", "td/tower-round-middle-a"],
		["td/tower-round-bottom-b", "td/tower-round-middle-a",
				"td/tower-round-top-a"]], "weapon": "td/weapon-ballista"},
	"catapult": {"stack": [["td/tower-square-bottom-a"], ["td/tower-square-bottom-a", "td/tower-square-middle-a"],
		["td/tower-square-bottom-b", "td/tower-square-middle-a",
				"td/tower-square-top-a"]], "weapon": "td/weapon-catapult"},
	"pikemen": {"stack": [["td/tower-round-base"], ["td/tower-round-base"], ["td/tower-round-base"]], "weapon": ""},
	"poison": {"stack": [["td/tower-square-bottom-c"], ["td/tower-square-bottom-c", "td/tower-square-middle-c"],
		["td/tower-square-bottom-c", "td/tower-square-middle-c", "td/tower-square-top-c"]], "weapon": "cauldron"},
	"mage": {"stack": [["td/tower-round-bottom-c"], ["td/tower-round-bottom-c", "td/tower-round-middle-c"],
		["td/tower-round-bottom-c", "td/tower-round-middle-c", "td/tower-round-top-c"]], "weapon": "crystal"},
	"bombard": {"stack": [["td/tower-square-bottom-b"], ["td/tower-square-bottom-b", "td/tower-square-middle-b"],
		["td/tower-square-bottom-b", "td/tower-square-middle-b",
				"td/tower-square-top-b"]], "weapon": "td/weapon-cannon"},
	"trebuchet": {"stack": [["td/tower-round-base"], ["td/tower-square-bottom-a"], ["td/tower-square-bottom-b"]],
			"weapon": "trebuchet"},
	"banner": {"stack": [["td/tower-round-base"], ["td/tower-round-base"], ["td/tower-round-base"]],
			"weapon": "banner"},
}

## Hauteur de chaque étage (mesurée sur les modèles), pour les empiler.
const HEIGHTS := {
	"td/tower-round-bottom-a": 0.6, "td/tower-round-bottom-b": 0.6, "td/tower-round-middle-a": 0.6,
	"td/tower-round-top-a": 0.5, "td/tower-round-base": 0.21, "td/tower-square-bottom-a": 0.5,
	"td/tower-square-bottom-b": 0.5, "td/tower-square-middle-a": 0.5, "td/tower-square-top-a": 0.5,
	"td/tower-square-bottom-c": 0.5, "td/tower-square-middle-c": 0.5, "td/tower-square-top-c": 0.5,
	"td/tower-round-bottom-c": 0.6, "td/tower-round-middle-c": 0.6, "td/tower-round-top-c": 0.53,
	"td/tower-square-middle-b": 0.5, "td/tower-square-top-b": 0.5,
}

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
var _attack_anim := 0.0
var _model: Node3D
var _weapon: Node3D
var _weapon_y := 0.0
var _pikes: Array = []
var _bubbles: Array = []
var _orb: Node3D
var _t := 0.0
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
	Kit.blob(self, 0.46, Vector3(0.06, 0, 0.06))
	_rebuild()


func _rebuild() -> void:
	var aim := _weapon.rotation.y if _weapon else 0.0
	if _model:
		_model.queue_free()
	_model = Node3D.new()
	_model.scale = Vector3.ONE * SCALE
	add_child(_model)
	var y := 0.0
	for part in LOOKS[kind]["stack"][level]:
		Models.spawn(_model, part, Vector3(0, y, 0))
		y += HEIGHTS[part]
	_weapon_y = y * SCALE
	_weapon = Node3D.new()
	_weapon.position = Vector3(0, y, 0)
	_weapon.rotation.y = aim
	_model.add_child(_weapon)
	_pikes.clear()
	match LOOKS[kind]["weapon"]:
		"cauldron":
			_build_cauldron()
		"crystal":
			_build_crystal()
		"trebuchet":
			Models.spawn(_weapon, "castle/siege-trebuchet", Vector3(0, 0.12, 0), 0.0, 0.42)
		"banner":
			_build_banners()
		"":
			_build_pikemen()
		_:
			Models.spawn(_weapon, LOOKS[kind]["weapon"])


## Tour de mage : cristaux et orbe lumineuse au sommet.
func _build_crystal() -> void:
	Models.spawn(_weapon, "td/detail-crystal-large", Vector3.ZERO, 0.0, 0.5 + 0.12 * level)
	_orb = Kit.sphere(_weapon, 0.09 + 0.02 * level, Vector3(0, 0.5, 0), Color(0.55, 0.8, 1.0), Vector3.ONE, 2.0)


## Étendard de guerre : une bannière par niveau autour d'un mât central.
func _build_banners() -> void:
	Models.spawn(_weapon, "castle/flag-banner-long", Vector3(0, 0, 0), 0.0, 0.5)
	for k in level:
		var a := TAU * k / 2.0 + PI / 4.0
		Models.spawn(_weapon, "castle/flag", Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), a, 0.7)


## Alchimiste : chaudron de fonte où bouillonne un poison vert lumineux.
func _build_cauldron() -> void:
	var iron := Color(0.22, 0.22, 0.26)
	for k in 3:
		var a := TAU * k / 3.0
		Kit.box(_weapon, Vector3(0.05, 0.12, 0.05), Vector3(cos(a) * 0.17, 0.06, sin(a) * 0.17), iron)
	Kit.cyl(_weapon, 0.25, 0.18, 0.22, Vector3(0, 0.08, 0), iron, 14)
	Kit.cyl(_weapon, 0.27, 0.27, 0.04, Vector3(0, 0.28, 0), Color(0.3, 0.3, 0.34), 14)
	var liquid := Kit.cyl(_weapon, 0.24, 0.24, 0.02, Vector3(0, 0.305, 0), Color(0.45, 0.95, 0.25), 14)
	liquid.material_override = Kit.mat(Color(0.45, 0.95, 0.25), 1.2)
	_bubbles.clear()
	for k in 3:
		var b := Kit.sphere(_weapon, 0.06, Vector3((k - 1) * 0.09, 0.33, (k % 2) * 0.07 - 0.035), Color(0.6, 1.0, 0.4),
				Vector3.ONE, 1.5)
		_bubbles.append(b)


## Piquiers : petits soldats bleus avec de longues piques.
func _build_pikemen() -> void:
	var n := level + 2
	for i in n:
		var a := TAU * i / n + PI / 4.0
		var p := Node3D.new()
		p.position = Vector3(cos(a), 0, sin(a)) * 0.24
		_weapon.add_child(p)
		var skin := Color(0.93, 0.76, 0.6)
		Kit.box(p, Vector3(0.07, 0.18, 0.08), Vector3(0, 0.09, 0), Color(0.2, 0.25, 0.45))
		Kit.box(p, Vector3(0.2, 0.22, 0.13), Vector3(0, 0.29, 0), Color(0.2, 0.4, 0.85))
		Kit.sphere(p, 0.08, Vector3(0, 0.47, 0), skin)
		Kit.sphere(p, 0.085, Vector3(0, 0.5, 0), Color(0.7, 0.72, 0.78), Vector3(1, 0.6, 1))
		p.set_meta("base", p.position)
		var pike := Node3D.new()
		pike.position = Vector3(0.1, 0.3, 0)
		pike.rotation.x = deg_to_rad(PIKE_REST)
		p.add_child(pike)
		Kit.cyl(pike, 0.022, 0.022, 0.9, Vector3(0, -0.25, 0), Color(0.55, 0.37, 0.2))
		Kit.cyl(pike, 0.0, 0.048, 0.15, Vector3(0, 0.65, 0), Color(0.9, 0.9, 0.96))
		_pikes.append(pike)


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
	return position + Vector3(0, _weapon_y + 0.25, 0)


func _aim_at(e) -> void:
	var d: Vector2 = e.wpos - wpos
	_weapon.rotation.y = atan2(d.x, d.y)


func _process(delta: float) -> void:
	_cooldown -= delta
	_t += delta
	for i in _bubbles.size():
		var phase := fmod(_t * 0.9 + i * 0.37, 1.0)
		var b: Node3D = _bubbles[i]
		b.position.y = 0.33 + phase * 0.14
		b.scale = Vector3.ONE * (0.5 + phase)
		b.visible = phase < 0.85
	if _orb:
		_orb.position.y = 0.5 + sin(_t * 2.0) * 0.05
	if _attack_anim > 0.0:
		_attack_anim = max(0.0, _attack_anim - delta)
		_animate()
	if _cooldown > 0.0:
		return
	var s := stats()
	# L'étendard n'attaque pas : il renforce les tours voisines (voir main.aura_for).
	if kind == "banner":
		return
	if kind == "pikemen":
		var targets: Array = main.enemies_in_range(wpos, s["range"])
		if targets.is_empty():
			return
		var bonus := _with_banners(s)
		var boost := bonus.x
		var pierce := bonus.y
		_aim_at(targets[0])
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
		_attack_anim = PIKE_ANIM
		main.sfx.play("piques")
		return
	var target = main.find_target(self, s["range"])
	if target == null:
		return
	var bonus := _with_banners(s)
	var boost := bonus.x
	var pierce := bonus.y
	_aim_at(target)
	_cooldown = s["rate"]
	_attack_anim = 0.3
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


## Recul de l'arme au tir ; les piquiers bondissent en avant et piquent vers le bas.
func _animate() -> void:
	if kind == "pikemen":
		# Élan rapide puis retour plus lent.
		var u := 1.0 - _attack_anim / PIKE_ANIM
		var kp := sin(minf(u / 0.35, 1.0) * PI * 0.5) if u < 0.35 else cos((u - 0.35) / 0.65 * PI * 0.5)
		for pike in _pikes:
			var p: Node3D = pike.get_parent()
			p.position = p.get_meta("base") + Vector3(0, 0.03 * kp, 0.32 * kp)
			p.rotation.x = 0.3 * kp
			pike.rotation.x = deg_to_rad(lerpf(PIKE_REST, PIKE_THRUST, minf(kp * 1.6, 1.0)))
			pike.position.z = 0.3 * kp
		return
	var k := sin((_attack_anim / 0.3) * PI)
	_weapon.scale = Vector3.ONE * (1.0 - 0.08 * k)
