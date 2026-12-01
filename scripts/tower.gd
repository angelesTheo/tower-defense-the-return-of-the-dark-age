## Tour défensive posée sur une case. Trois niveaux par type.
extends Node2D

const GameData := preload("res://scripts/game_data.gd")
const Sprites := preload("res://scripts/sprites.gd")

var kind := ""
var tile := Vector2i.ZERO
var wpos := Vector2.ZERO
var level := 0
var spent := 0
var main

var _data: Dictionary
var _cooldown := 0.0
var _aim := PI / 2
var _attack_anim := 0.0


func setup(tower_kind: String, main_node, t: Vector2i) -> void:
	kind = tower_kind
	main = main_node
	tile = t
	wpos = main.tile_center(t)
	position = main.to_screen(wpos)
	_data = GameData.TOWERS[kind]
	spent = _data["cost"]


func stats() -> Dictionary:
	return _data["levels"][level]


func display_name() -> String:
	return _data["name"]


func max_level() -> int:
	return _data["levels"].size() - 1


func can_upgrade() -> bool:
	return level < max_level()


func upgrade_cost() -> int:
	return _data["levels"][level + 1]["upgrade"] if can_upgrade() else 0


func upgrade(cost: int) -> void:
	level += 1
	spent += cost
	queue_redraw()


func sell_value() -> int:
	return int(spent * GameData.SELL_RATIO)


## Hauteur à l'écran d'où partent les projectiles (vue de dessus : aucune).
func top_height() -> float:
	return 0.0


func _process(delta: float) -> void:
	_cooldown -= delta
	if _attack_anim > 0.0:
		_attack_anim = max(0.0, _attack_anim - delta)
		queue_redraw()
	if _cooldown > 0.0:
		return
	var s := stats()
	var pierce: float = _data["pierce"]
	if kind == "pikemen":
		var targets: Array = main.enemies_in_range(wpos, s["range"])
		if targets.is_empty():
			return
		_aim = (main.to_screen(targets[0].wpos) - position).angle()
		for e in targets:
			e.apply_slow(s["slow"], s["slow_time"])
			e.take_damage(s["damage"], pierce)
		_cooldown = s["rate"]
		_attack_anim = 0.25
		queue_redraw()
		return
	var target = main.first_enemy_in_range(wpos, s["range"])
	if target == null:
		return
	_aim = (main.to_screen(target.wpos) - position).angle()
	_cooldown = s["rate"]
	_attack_anim = 0.3
	if kind == "archer":
		main.spawn_projectile("arrow", wpos, top_height() + 6.0, target, s["damage"], pierce, 0.0)
	else:
		main.spawn_projectile("boulder", wpos, top_height(), target, s["damage"], pierce, s["splash"])
	queue_redraw()


func _draw() -> void:
	match kind:
		"archer":
			_draw_archer()
		"catapult":
			_draw_catapult()
		"pikemen":
			_draw_pikemen()
	# Pastilles de niveau.
	for i in level + 1:
		var p := Vector2(-8 + i * 8, 26)
		draw_circle(p, 3.4, Color(0.25, 0.15, 0.05))
		draw_circle(p, 2.5, Color(1.0, 0.82, 0.2))


func _draw_archer() -> void:
	Sprites.draw(self, "str_05", Vector2.ZERO)
	# Un archer de plus par niveau, tournés vers la cible.
	var spots := [Vector2(0, -2), Vector2(-9, 4), Vector2(9, 4)]
	for i in level + 1:
		Sprites.draw_rotated(self, "unit_03", spots[i], _aim - PI / 2.0, 0.42)
	if _attack_anim > 0.15:
		var d := Vector2.from_angle(_aim)
		draw_line(spots[0] + d * 6, spots[0] + d * 16, Color(0.95, 0.9, 0.7), 1.5)


func _draw_catapult() -> void:
	Sprites.draw(self, "tile_53" if level == 0 else "tile_55", Vector2.ZERO)
	var d := Vector2.from_angle(_aim)
	var side := d.orthogonal()
	var wood := Color(0.55, 0.36, 0.17)
	var dark := Color(0.32, 0.2, 0.09)
	# Châssis et roues.
	for sgn in [-1.0, 1.0]:
		draw_line(-d * 14 + side * 9 * sgn, d * 12 + side * 9 * sgn, dark, 4)
		draw_circle(-d * 9 + side * 11 * sgn, 3.5, Color(0.2, 0.13, 0.06))
		draw_circle(d * 8 + side * 11 * sgn, 3.5, Color(0.2, 0.13, 0.06))
	draw_line(side * 10, -side * 10, wood, 4)
	# Bras : vu de dessus, il est long au repos (couché en arrière) et se raccourcit en basculant.
	var swing := _attack_anim / 0.3
	var arm_end := -d * lerpf(20.0, -8.0, swing)
	draw_line(Vector2.ZERO, arm_end, Color(0.66, 0.46, 0.24), 5)
	if swing < 0.05 and _cooldown < stats()["rate"] * 0.6:
		draw_circle(arm_end, 5.0, Color(0.45, 0.44, 0.42))
		draw_circle(arm_end + Vector2(-1.5, -1.5), 2.0, Color(0.62, 0.6, 0.57))
	if level == 2:
		draw_rect(Rect2(-4, -4, 8, 8), Color(0.55, 0.55, 0.6))


func _draw_pikemen() -> void:
	Sprites.draw(self, "tile_54" if level == 0 else "tile_56", Vector2.ZERO)
	var n := level + 2
	var reach := 7.0 * (_attack_anim / 0.25)
	var d := Vector2.from_angle(_aim)
	for i in n:
		var a := TAU * i / n + PI / 4.0
		var p := Vector2(cos(a), sin(a)) * 12.0
		var tip := p + d * (20.0 + reach)
		draw_line(p - d * 6, tip, Color(0.45, 0.32, 0.18), 2)
		draw_circle(tip, 2.0, Color(0.85, 0.85, 0.9))
		Sprites.draw_rotated(self, "unit_04", p, _aim - PI / 2.0, 0.42)
	if _attack_anim > 0.0:
		var r: float = main.screen_radius(stats()["range"]) * (1.0 - _attack_anim * 2.0)
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1, 1, 1, _attack_anim * 2.0), 2)
