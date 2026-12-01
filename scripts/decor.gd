## Élément de décor (maison, arbre, rocher, château…), trié en profondeur.
## spin_sprite : "spin" fait tourner les ailes du moulin, "flicker" anime le feu de camp.
extends Node2D

const Sprites := preload("res://scripts/sprites.gd")

var sprite := ""
var sprite_scale := Sprites.BASE_SCALE
var spin_sprite := ""
var _t := 0.0


func _process(delta: float) -> void:
	if spin_sprite == "":
		set_process(false)
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	match spin_sprite:
		"spin":
			Sprites.draw_rotated(self, sprite, Vector2.ZERO, _t * 1.2, sprite_scale)
		"flicker":
			var s := sprite_scale * (1.0 + 0.08 * sin(_t * 13.0))
			Sprites.draw(self, sprite, Vector2.ZERO, s)
		_:
			Sprites.draw(self, sprite, Vector2.ZERO, sprite_scale)
