## Projectile : flèche ou rocher (dégâts de zone). La trajectoire est calculée
## dans le monde ; la hauteur est ajoutée à l'écran.
extends Node2D

var kind := "arrow"
var main
var target
var damage := 0.0
var pierce := 0.0
var splash := 0.0

var _start := Vector2.ZERO
var _dest := Vector2.ZERO
var _h0 := 0.0
var _t := 0.0
var _duration := 0.3
var _prev := Vector2.ZERO


func setup(p_kind: String, main_node, from: Vector2, from_height: float, p_target, p_damage: float, p_pierce: float, p_splash: float) -> void:
	kind = p_kind
	main = main_node
	target = p_target
	damage = p_damage
	pierce = p_pierce
	splash = p_splash
	_start = from
	_h0 = from_height
	_dest = p_target.wpos
	# Le rocher vole en cloche, plus lentement ; les deux suivent leur cible.
	_duration = 0.8 if kind == "boulder" else max(0.1, from.distance_to(_dest) / 420.0)
	position = main.to_screen(from) - Vector2(0, from_height)
	_prev = position


func _process(delta: float) -> void:
	if is_instance_valid(target) and target.alive:
		_dest = target.wpos
	_t += delta / _duration
	if _t >= 1.0:
		_impact()
		return
	var ground: Vector2 = main.to_screen(_start.lerp(_dest, _t))
	var h := lerpf(_h0, 14.0, _t)
	if kind == "boulder":
		h += sin(_t * PI) * 70.0
	_prev = position
	position = ground - Vector2(0, h)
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
		var shadow: Vector2 = main.to_screen(_start.lerp(_dest, _t)) - position
		draw_set_transform(shadow, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 5, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2.ZERO, 5.5, Color(0.42, 0.40, 0.38))
		draw_circle(Vector2(-1.5, -1.5), 2.5, Color(0.62, 0.6, 0.57))
	else:
		var d := (position - _prev).normalized()
		if d == Vector2.ZERO:
			d = Vector2.RIGHT
		draw_line(-d * 10, d * 2, Color(0.55, 0.38, 0.2), 1.6)
		draw_line(d * 2, d * 5, Color(0.85, 0.85, 0.9), 2)
		draw_line(-d * 10, -d * 7 + d.orthogonal() * 2.5, Color(0.95, 0.95, 0.95), 1)
		draw_line(-d * 10, -d * 7 - d.orthogonal() * 2.5, Color(0.95, 0.95, 0.95), 1)
