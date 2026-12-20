## Habillage de l'interface avec les cadres du pack Kenney « Fantasy UI Borders » (CC0).
## Les textures du pack sont blanches : chaque cadre est dessiné en deux couches
## teintées, un fond (fill-NNN.png) puis un liseré (border-NNN.png), en 9-slice.
## Fichiers préparés par tools/prepare_ui.py dans assets/ui/.
extends RefCounted

const DIR := "res://assets/ui/"
const GOLD := Color(0.95, 0.75, 0.35)
const INK := Color(0.16, 0.11, 0.07, 0.94)
const EDGE := Color(0.6, 0.45, 0.26)
const TEXT := Color(1.0, 0.93, 0.8)

## Taille des coins décorés de chaque cadre (pixels de texture, non étirés).
const MARGIN := {"009": 10, "011": 12, "015": 4, "027": 14}

static var _textures := {}
static var _body: Font
static var _title: Font
static var _theme: Theme


## Un cadre à deux couches : fond teinté puis liseré teinté.
class Frame extends StyleBox:
	var fill: StyleBoxTexture
	var border: StyleBoxTexture

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if fill:
			fill.draw(to_canvas_item, rect)
		if border:
			border.draw(to_canvas_item, rect)


static func _texture(file: String) -> Texture2D:
	if not _textures.has(file):
		var path := DIR + file
		_textures[file] = load(path) if ResourceLoader.exists(path) else null
	return _textures[file]


static func _layer(kind: String, style: String, color: Color) -> StyleBoxTexture:
	var tex := _texture("%s-%s.png" % [kind, style])
	if tex == null or color.a <= 0.0:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.set_texture_margin_all(MARGIN[style])
	sb.modulate_color = color
	return sb


## Cadre du pack : style (009, 011, 015, 027), couleur du fond, couleur du liseré, marge intérieure.
static func frame(style: String, bg: Color, edge: Color, pad := 12.0) -> StyleBox:
	var f := Frame.new()
	f.fill = _layer("fill", style, bg)
	f.border = _layer("border", style, edge)
	f.set_content_margin_all(pad)
	return f


## Bouton : fond sombre et liseré brun ; doré au survol ; plus clair quand il est enfoncé.
static func style_button(b: Button, style := "009", main := false) -> void:
	var bg := Color(0.4, 0.25, 0.07, 0.96) if main else INK
	if main and title_font():
		b.add_theme_font_override("font", title_font())
	var states := {
		"normal": [bg, GOLD if main else EDGE],
		"hover": [bg.lightened(0.18), GOLD],
		"pressed": [Color(0.48, 0.31, 0.1, 1.0), GOLD],
		"hover_pressed": [Color(0.52, 0.34, 0.12, 1.0), GOLD.lightened(0.2)],
		"disabled": [Color(0.12, 0.11, 0.12, 0.8), Color(0.35, 0.3, 0.27)],
	}
	for state in states:
		var sb := frame(style, states[state][0], states[state][1], 5.0)
		sb.content_margin_left = 10.0
		sb.content_margin_right = 10.0
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.5))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.6))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.9, 0.6))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.42, 0.42))


## Police du texte : Alegreya (SIL OFL), calligraphique mais très lisible, en demi-gras.
static func body_font() -> Font:
	if _body == null and ResourceLoader.exists("res://assets/fonts/Alegreya.ttf"):
		var v := FontVariation.new()
		v.base_font = load("res://assets/fonts/Alegreya.ttf")
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 580}
		_body = v
	return _body


## Police des titres : Pirata One (SIL OFL), une gothique épaisse façon parchemin.
static func title_font() -> Font:
	if _title == null and ResourceLoader.exists("res://assets/fonts/PirataOne.ttf"):
		_title = load("res://assets/fonts/PirataOne.ttf")
	return _title


## Thème commun : boutons, panneaux, séparateurs et bulles d'aide du pack.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	var probe := Button.new()
	style_button(probe)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "Button", probe.get_theme_stylebox(state))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
			"font_disabled_color"]:
		t.set_color(c, "Button", probe.get_theme_color(c))
	probe.free()
	t.set_stylebox("panel", "PanelContainer", frame("011", INK, EDGE, 14.0))
	t.set_stylebox("panel", "TooltipPanel", frame("015", Color(0.1, 0.07, 0.05, 0.96), EDGE, 8.0))
	var div := _texture("divider.png")
	if div:
		var sep := StyleBoxTexture.new()
		sep.texture = div
		sep.texture_margin_left = 20
		sep.texture_margin_right = 20
		sep.texture_margin_top = div.get_height() / 2.0
		sep.texture_margin_bottom = div.get_height() / 2.0
		sep.modulate_color = EDGE
		t.set_stylebox("separator", "HSeparator", sep)
		t.set_constant("separation", "HSeparator", div.get_height() + 4)
	_theme = t
	return t
