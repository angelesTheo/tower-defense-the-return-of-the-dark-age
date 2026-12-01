## Tour défensive posée sur une case. Trois niveaux par type.
extends Node2D

const GameData := preload("res://scripts/game_data.gd")
const Sprites := preload("res://scripts/sprites.gd")

## Agrandissement des sprites de tour, pour qu'elles dominent les soldats.
const SCALE := 1.3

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


func _stack() -> Array:
	return GameData.TOWER_STACKS[kind][level]


## Hauteur à l'écran d'où partent les projectiles.
func top_height() -> float:
	return Sprites.stack_height(_stack(), SCALE) + (8.0 if kind == "catapult" else 0.0)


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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2(3, 4), 24.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)
	var top := Sprites.draw_stack(self, _stack(), Vector2.ZERO, Color.WHITE, SCALE)
	match kind:
		"archer":
			_draw_archer(top)
		"catapult":
			_draw_catapult(top)
		"pikemen":
			_draw_pikemen(top)
	# Pastilles de niveau.
	for i in level + 1:
		draw_circle(Vector2(-8 + i * 8, 14), 3.2, Color(0.3, 0.2, 0.05))
		draw_circle(Vector2(-8 + i * 8, 14), 2.4, Color(1.0, 0.82, 0.2))


func _draw_archer(top: Vector2) -> void:
	# Archer posté sur les créneaux.
	var p := top + Vector2(0, 2)
	var dir := (_aim / (PI / 4.0))
	Sprites.draw(self, "man_%d_idle" % ((int(round(dir)) + 1 + 8) % 8), p, Color(0.6, 1.0, 0.6), 0.55)
	if _attack_anim > 0.15:
		var d := Vector2.from_angle(_aim)
		draw_line(p + Vector2(0, -14), p + Vector2(0, -14) + d * 12, Color(0.95, 0.9, 0.7), 1.5)


func _draw_catapult(top: Vector2) -> void:
	var d := Vector2.from_angle(_aim)
	d.y *= 0.5
	d = d.normalized()
	var side := Vector2(-d.y, d.x)
	var wood := Color(0.5, 0.33, 0.16)
	var dark := Color(0.3, 0.19, 0.09)
	# Châssis.
	draw_line(top - d * 12 + side * 7, top + d * 10 + side * 7, dark, 3)
	draw_line(top - d * 12 - side * 7, top + d * 10 - side * 7, dark, 3)
	draw_line(top + side * 8 + Vector2(0, -2), top + side * 6 + Vector2(0, -14), wood, 3)
	draw_line(top - side * 8 + Vector2(0, -2), top - side * 6 + Vector2(0, -14), wood, 3)
	draw_line(top + side * 6 + Vector2(0, -14), top - side * 6 + Vector2(0, -14), wood, 3)
	# Bras : couché en arrière, il bascule vers l'avant au tir.
	var swing := _attack_anim / 0.3
	var pivot := top + Vector2(0, -8)
	var arm_end := pivot + (-d * 18).lerp(d * 6 + Vector2(0, -18), swing)
	draw_line(pivot + d * 6, arm_end, Color(0.62, 0.43, 0.22), 4)
	if swing < 0.05 and _cooldown < stats()["rate"] * 0.6:
		draw_circle(arm_end, 4.5, Color(0.5, 0.5, 0.52))


func _draw_pikemen(top: Vector2) -> void:
	var n := level + 2
	var reach := 6.0 * (_attack_anim / 0.25)
	var d := Vector2.from_angle(_aim)
	var dir := (int(round(_aim / (PI / 4.0))) + 1 + 8) % 8
	for i in n:
		var a := TAU * i / n + PI / 4.0
		var p := top + Vector2(cos(a) * 11, sin(a) * 5.5)
		Sprites.draw(self, "man_%d_idle" % dir, p, Color(0.65, 0.75, 1.15), 0.62)
		var hand := p + Vector2(0, -16)
		var tip := hand + Vector2(d.x, d.y * 0.5 - 0.9).normalized() * (20 + reach)
		draw_line(hand - (tip - hand) * 0.3, tip, Color(0.45, 0.32, 0.18), 1.6)
		draw_circle(tip, 1.8, Color(0.85, 0.85, 0.9))
	if _attack_anim > 0.0:
		var r: float = main.screen_radius(stats()["range"]) * (1.0 - _attack_anim * 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1, 1, 1, _attack_anim * 2.0), 2)
		draw_set_transform(Vector2.ZERO)
