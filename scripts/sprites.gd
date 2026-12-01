## Aide au dessin des sprites Kenney avec leur point d'ancrage.
## Les images sont en résolution « Retina » (2x) et dessinées à demi-taille
## par défaut : elles restent nettes même quand la fenêtre est agrandie.
extends RefCounted

const Data := preload("res://scripts/sprite_data.gd")
const BASE_SCALE := 0.5

static var _cache := {}


static func tex(sprite: String) -> Texture2D:
	if not _cache.has(sprite):
		_cache[sprite] = load("res://assets/sprites/%s.png" % sprite)
	return _cache[sprite]


## Dessine le sprite de façon que son ancrage tombe sur "pos".
static func draw(ci: CanvasItem, sprite: String, pos: Vector2, scale := BASE_SCALE, tint := Color.WHITE) -> void:
	var t := tex(sprite)
	var a: Vector2 = Data.ANCHORS[sprite]
	ci.draw_texture_rect(t, Rect2(pos - a * scale, t.get_size() * scale), false, tint)


## Même chose, tourné d'un angle (radians) autour de l'ancrage.
static func draw_rotated(ci: CanvasItem, sprite: String, pos: Vector2, angle: float, scale := BASE_SCALE, tint := Color.WHITE) -> void:
	ci.draw_set_transform(pos, angle, Vector2.ONE)
	draw(ci, sprite, Vector2.ZERO, scale, tint)
	ci.draw_set_transform(Vector2.ZERO)
