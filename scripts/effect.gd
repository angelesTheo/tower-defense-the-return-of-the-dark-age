## Petits effets visuels : impact de rocher et pièces gagnées.
extends Node2D

var kind := "blast"
var value := 0
var main
var _t := 0.0
const DURATION := 0.6


func _process(delta: float) -> void:
	_t += delta / DURATION
	if _t >= 1.0:
		queue_free()
		return
	if kind == "coin":
		position.y -= 30.0 * delta
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - _t
	if kind == "blast":
		var r: float = main.screen_radius(float(value)) * (0.4 + 0.6 * _t)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, r, Color(0.55, 0.45, 0.35, 0.35 * a))
		draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(0.95, 0.75, 0.4, a), 2)
		draw_set_transform(Vector2.ZERO)
	else:
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(-10, -30), "+%d" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 3, Color(0, 0, 0, a * 0.7))
		draw_string(font, Vector2(-10, -30), "+%d" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.85, 0.2, a))
