## Aide au dessin des sprites Kenney avec leur point d'ancrage.
extends RefCounted

const Data := preload("res://scripts/sprite_data.gd")

static var _cache := {}


static func tex(sprite: String) -> Texture2D:
	if not _cache.has(sprite):
		_cache[sprite] = load("res://assets/sprites/%s.png" % sprite)
	return _cache[sprite]


## Dessine le sprite de façon que son ancrage tombe sur "pos".
static func draw(ci: CanvasItem, sprite: String, pos: Vector2, tint := Color.WHITE, scale := 1.0) -> void:
	var t := tex(sprite)
	var a: Vector2 = Data.ANCHORS[sprite]
	ci.draw_texture_rect(t, Rect2(pos - a * scale, t.get_size() * scale), false, tint)


## Dessine seulement la partie du sprite au-dessus de son ancrage (arbres, rochers) :
## le socle est déjà dessiné avec le sol, il ne doit pas recouvrir les cases de devant.
static func draw_top(ci: CanvasItem, sprite: String, pos: Vector2) -> void:
	var t := tex(sprite)
	var a: Vector2 = Data.ANCHORS[sprite]
	var size := Vector2(t.get_width(), a.y)
	ci.draw_texture_rect_region(t, Rect2(pos - a, size), Rect2(Vector2.ZERO, size))


## Hauteur d'un morceau, pour poser le suivant par-dessus.
static func lift(sprite: String) -> float:
	if Data.LIFTS.has(sprite):
		return Data.LIFTS[sprite]
	return 5.0 if sprite.begins_with("base_") else 0.0


## Empile des morceaux et renvoie la position du sommet.
static func draw_stack(ci: CanvasItem, parts: Array, pos: Vector2, tint := Color.WHITE, scale := 1.0) -> Vector2:
	var p := pos
	for part in parts:
		draw(ci, part, p, tint, scale)
		p.y -= lift(part) * scale
	return p


static func stack_height(parts: Array, scale := 1.0) -> float:
	var h := 0.0
	for part in parts:
		h += lift(part)
	return h * scale
