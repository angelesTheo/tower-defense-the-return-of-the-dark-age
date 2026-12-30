## Rangée d'étoiles dessinée en code (les polices du jeu n'ont pas de glyphe étoile) :
## « filled » étoiles dorées sur « total », les autres en creux.
extends Control

const GOLD := Color(1.0, 0.8, 0.25)
const EMPTY := Color(0.2, 0.235, 0.26, 0.95)
const EDGE := Color(0.05, 0.06, 0.07)

var filled := 0
var total := 3
var star_size := 18.0
var gap := 4.0


func setup(n_filled: int, n_total := 3, px := 18.0) -> Control:
	filled = n_filled
	total = n_total
	star_size = px
	gap = px * 0.22
	custom_minimum_size = Vector2(total * star_size + (total - 1) * gap, star_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	return self


func _draw() -> void:
	var y0 := (size.y - star_size) / 2.0
	for i in total:
		var c := Vector2(i * (star_size + gap) + star_size / 2.0, y0 + star_size / 2.0 + star_size * 0.04)
		var pts := PackedVector2Array()
		for k in 10:
			var r := star_size / 2.0 if k % 2 == 0 else star_size * 0.21
			var a := -PI / 2.0 + k * PI / 5.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, GOLD if i < filled else EMPTY)
		pts.append(pts[0])
		draw_polyline(pts, EDGE, maxf(1.0, star_size / 16.0), true)
