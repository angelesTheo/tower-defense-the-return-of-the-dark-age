## Tour défensive posée sur une case. Trois niveaux par type.
extends Node2D

const GameData := preload("res://scripts/game_data.gd")

var kind := ""
var tile := Vector2i.ZERO
var level := 0
var spent := 0
var main

var _data: Dictionary
var _cooldown := 0.0
var _aim := -PI / 2
var _attack_anim := 0.0
var _selected := false


func setup(tower_kind: String, main_node, t: Vector2i) -> void:
	kind = tower_kind
	main = main_node
	tile = t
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


func set_selected(v: bool) -> void:
	_selected = v
	queue_redraw()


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
		var targets: Array = main.enemies_in_range(position, s["range"])
		if targets.is_empty():
			return
		for e in targets:
			e.apply_slow(s["slow"], s["slow_time"])
			e.take_damage(s["damage"], pierce)
		_cooldown = s["rate"]
		_attack_anim = 0.25
		queue_redraw()
		return
	var target = main.first_enemy_in_range(position, s["range"])
	if target == null:
		return
	_aim = (target.position - position).angle()
	_cooldown = s["rate"]
	_attack_anim = 0.3
	if kind == "archer":
		main.spawn_projectile("arrow", position + Vector2(0, -12), target, s["damage"], pierce, 0.0)
	else:
		main.spawn_projectile("boulder", position, target, s["damage"], pierce, s["splash"])
	queue_redraw()


func _draw() -> void:
	if _selected:
		var r: float = stats()["range"]
		draw_circle(Vector2.ZERO, r, Color(1, 1, 0.6, 0.08))
		draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color(1, 1, 0.6, 0.7), 1.5)
	draw_rect(Rect2(-17, -17, 34, 34), Color(0, 0, 0, 0.25))
	match kind:
		"archer":
			draw_circle(Vector2.ZERO, 15, Color(0.38, 0.36, 0.34))
			draw_circle(Vector2.ZERO, 12, Color(0.6, 0.58, 0.54))
			for i in 6:
				var a := TAU * i / 6.0
				draw_rect(Rect2(Vector2(cos(a), sin(a)) * 12 - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.45, 0.43, 0.4))
			draw_circle(Vector2.ZERO, 6, Color(0.2, 0.45, 0.2))
			var d := Vector2.from_angle(_aim)
			var p := d.orthogonal()
			draw_arc(d * 4, 9, _aim - 1.1, _aim + 1.1, 10, Color(0.45, 0.28, 0.1), 2.5)
			draw_line(d * 4 + Vector2.from_angle(_aim - 1.1) * 9, d * 4 + Vector2.from_angle(_aim + 1.1) * 9, Color(0.9, 0.9, 0.8), 1)
			if _attack_anim > 0.15:
				draw_line(d * 2 - p * 0.0, d * 15, Color(0.9, 0.85, 0.7), 1.5)
		"catapult":
			draw_rect(Rect2(-15, -15, 30, 30), Color(0.45, 0.3, 0.15))
			draw_rect(Rect2(-15, -15, 30, 30), Color(0.28, 0.18, 0.08), false, 2.0)
			for wp in [Vector2(-15, -12), Vector2(15, -12), Vector2(-15, 12), Vector2(15, 12)]:
				draw_circle(wp, 4, Color(0.22, 0.15, 0.08))
			var swing := _attack_anim / 0.3
			var arm_len := 18.0 - 22.0 * swing
			var d := Vector2.from_angle(_aim)
			draw_line(-d * 8, d * arm_len, Color(0.6, 0.42, 0.2), 4)
			if swing <= 0.01:
				draw_circle(-d * 9, 4, Color(0.5, 0.5, 0.5))
		"pikemen":
			draw_circle(Vector2.ZERO, 15, Color(0.4, 0.28, 0.14))
			for i in 12:
				var a := TAU * i / 12.0
				draw_circle(Vector2(cos(a), sin(a)) * 14, 3, Color(0.55, 0.38, 0.2))
			var reach := 16.0 + 10.0 * (_attack_anim / 0.25)
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4
				var dir := Vector2(cos(a), sin(a))
				draw_line(dir * 4, dir * reach, Color(0.5, 0.36, 0.2), 2)
				draw_circle(dir * reach, 2.2, Color(0.8, 0.8, 0.85))
			draw_circle(Vector2.ZERO, 6, Color(0.15, 0.25, 0.6))
	# Pastilles de niveau.
	for i in level + 1:
		draw_circle(Vector2(-8 + i * 8, 17), 3, Color(1.0, 0.82, 0.2))
	if kind == "pikemen" and _attack_anim > 0.0:
		var r: float = stats()["range"]
		draw_arc(Vector2.ZERO, r * (1.0 - _attack_anim * 2.0), 0, TAU, 40, Color(1, 1, 1, _attack_anim), 2)
