## Projectile : flèche (suit sa cible) ou rocher (vise un point, dégâts de zone).
extends Node2D

var kind := "arrow"
var main
var target
var damage := 0.0
var pierce := 0.0
var splash := 0.0

var _start := Vector2.ZERO
var _dest := Vector2.ZERO
var _t := 0.0
var _duration := 0.3


func setup(p_kind: String, main_node, from: Vector2, p_target, p_damage: float, p_pierce: float, p_splash: float) -> void:
	kind = p_kind
	main = main_node
	target = p_target
	damage = p_damage
	pierce = p_pierce
	splash = p_splash
	_start = from
	position = from
	_dest = p_target.position
	if kind == "boulder":
		# Vol en cloche plus lent ; le point d'impact suit la cible tant qu'elle vit.
		_duration = 0.8
	else:
		_duration = max(0.08, from.distance_to(_dest) / 520.0)


func _process(delta: float) -> void:
	if is_instance_valid(target) and target.alive:
		_dest = target.position
	_t += delta / _duration
	if _t >= 1.0:
		_impact()
		return
	var flat := _start.lerp(_dest, _t)
	if kind == "boulder":
		position = flat + Vector2(0, -sin(_t * PI) * 60.0)
	else:
		position = flat
	queue_redraw()


func _impact() -> void:
	if kind == "boulder":
		for e in main.enemies_in_range(_dest, splash):
			e.take_damage(damage, pierce)
		main.spawn_effect("blast", _dest, int(splash))
	elif is_instance_valid(target) and target.alive:
		target.take_damage(damage, pierce)
	queue_free()


func _draw() -> void:
	if kind == "boulder":
		var shadow := _start.lerp(_dest, _t) - position
		draw_circle(shadow, 5, Color(0, 0, 0, 0.25))
		draw_circle(Vector2.ZERO, 6, Color(0.45, 0.43, 0.4))
		draw_circle(Vector2(-2, -2), 2.5, Color(0.6, 0.58, 0.55))
	else:
		var d := (_dest - position).normalized()
		draw_line(-d * 9, d * 3, Color(0.85, 0.75, 0.55), 1.5)
		draw_line(-d * 9, -d * 6 + d.orthogonal() * 2, Color(0.9, 0.9, 0.9), 1)
		draw_line(-d * 9, -d * 6 - d.orthogonal() * 2, Color(0.9, 0.9, 0.9), 1)
