## Élément de décor fixe (arbre, rocher, clôture, château…) trié en profondeur.
extends Node2D

const Sprites := preload("res://scripts/sprites.gd")

## Liste de [nom_du_sprite, décalage Vector2, empiler(bool), haut_seulement(bool)].
var parts: Array = []
## Agrandissement des morceaux empilés (tours du château).
var stack_scale := 1.0


func _draw() -> void:
	var top := Vector2.ZERO
	for p in parts:
		if p.size() > 3 and p[3]:
			Sprites.draw_top(self, p[0], p[1])
		elif p.size() > 2 and p[2]:
			Sprites.draw(self, p[0], top + p[1], Color.WHITE, stack_scale)
			top.y -= Sprites.lift(p[0]) * stack_scale
		else:
			Sprites.draw(self, p[0], p[1])
