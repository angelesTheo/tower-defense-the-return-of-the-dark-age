## Généraux et boss présents sur la carte : leur vie en haut au milieu de l'écran, et leur entrée en
## scène (nom et pouvoir) quand ils sortent de la forêt. Ne reçoit aucun clic.
extends Control

const UiSkin := preload("res://scripts/ui_skin.gd")

## Place libre entre la réserve et les boutons de vitesse ; au-delà de quatre chefs, seuls les plus
## avancés sont affichés.
const ROOM := Rect2(352, 5, 692, 27)
const MOST := 4
const WIDTHS := [430.0, 320.0, 228.0, 170.0]
const GAP := 3.0

## Annonce : durée, apparition et disparition, en secondes réelles.
const SHOW := 4.0
const FADE := 0.35

const HEADS := {"general": "Un général entre dans la bataille", "boss": "Le maître de ces terres approche"}
const SHADE_HEAD := "Une ombre du passé revient"

const BLOOD := Color(0.62, 0.13, 0.1)
const LOST := Color(0.95, 0.75, 0.45, 0.75)
const RUNES := Color(0.45, 0.75, 1.0, 0.85)

var main

var _bars: Array = []
var _seen := {}
var _queue: Array = []
var _left := 0.0
var _news: Control
var _head: Label
var _name: Label
var _motto: Label


## Barre d'un chef : vie restante, coup qui vient de tomber, bouclier de runes, et son nom.
class Bar extends Control:
	var chief
	var life := 1.0
	var trail := 1.0
	var ward := 0.0
	var title := Label.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.set_anchors_preset(Control.PRESET_FULL_RECT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.add_theme_color_override("font_color", UiSkin.TEXT)
		title.add_theme_color_override("font_outline_color", UiSkin.OUTLINE)
		title.add_theme_constant_override("outline_size", 4)
		add_child(title)

	func follow(e, delta: float) -> void:
		if chief != e:
			chief = e
			trail = 1.0
			title.text = e.display_name()
		life = clampf(e.hp / e.max_hp, 0.0, 1.0)
		ward = clampf(e.ward_part(), 0.0, 1.0)
		trail = maxf(life, trail - delta * 0.25)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(UiSkin.SLATE, 0.92))
		var inner := r.grow(-3.0)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * trail, inner.size.y)), LOST)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * life, inner.size.y)), BLOOD)
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * life, inner.size.y * 0.4)), Color(1, 1, 1, 0.09))
		if ward > 0.0:
			draw_rect(Rect2(inner.position + Vector2(0, inner.size.y - 4.0), Vector2(inner.size.x * ward, 4.0)), RUNES)
		draw_rect(r.grow(-0.5), UiSkin.GOLD if chief.chief == "boss" else UiSkin.EDGE_LIGHT, false, 1.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in MOST:
		var b := Bar.new()
		b.visible = false
		add_child(b)
		_bars.append(b)
	_build_news()


## Annonce : trois lignes centrées sur un voile sombre qui s'efface sur les côtés.
func _build_news() -> void:
	var veil := TextureRect.new()
	_news = veil
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	g.colors = PackedColorArray([Color(UiSkin.VEIL, 0.0), Color(UiSkin.VEIL, 0.8), Color(UiSkin.VEIL, 0.8),
			Color(UiSkin.VEIL, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.height = 4
	veil.texture = t
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.position = Vector2(190, 96)
	veil.size = Vector2(900, 116)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.visible = false
	add_child(veil)
	_head = _line(16, UiSkin.SOFT, 8.0)
	_name = _line(44, UiSkin.GOLD, 24.0)
	_motto = _line(19, UiSkin.TEXT, 80.0)


func _line(px: int, tint: Color, y: float) -> Label:
	var l := Label.new()
	if px >= 20:
		l.add_theme_font_override("font", UiSkin.title_font())
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", UiSkin.OUTLINE)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(900, 28)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_child(l)
	return l


## « delta » en secondes réelles : la vitesse x3 ne raccourcit pas la lecture.
func tick(delta: float) -> void:
	var here: Array = main.chiefs()
	for e in here:
		if not _seen.has(e.get_instance_id()):
			_seen[e.get_instance_id()] = true
			_queue.append([SHADE_HEAD if e.shade else HEADS[e.chief], e.display_name(), e.motto(),
					e.chief == "boss" and not e.shade])
	here = here.slice(0, MOST)
	var width: float = WIDTHS[maxi(0, here.size() - 1)]
	var x := ROOM.get_center().x - (here.size() * (width + GAP) - GAP) / 2.0
	if here.size() < 3:
		x = 640.0 - (here.size() * (width + GAP) - GAP) / 2.0
	for i in MOST:
		var b: Bar = _bars[i]
		b.visible = i < here.size()
		if b.visible:
			b.position = Vector2(x + i * (width + GAP), ROOM.position.y)
			b.size = Vector2(width, ROOM.size.y)
			b.title.add_theme_font_size_override("font_size", 16 if width > 300.0 else 13)
			b.follow(here[i], delta)
	_tick_news(delta)


func _tick_news(delta: float) -> void:
	if _left <= 0.0 and not _queue.is_empty():
		var n: Array = _queue.pop_front()
		_head.text = n[0]
		_name.text = n[1]
		_motto.text = n[2]
		_name.add_theme_color_override("font_color", UiSkin.RED if n[3] else UiSkin.GOLD)
		_left = SHOW
	_news.visible = _left > 0.0
	if _news.visible:
		_left -= delta
		_news.modulate.a = clampf(minf(_left, SHOW - _left) / FADE, 0.0, 1.0)
