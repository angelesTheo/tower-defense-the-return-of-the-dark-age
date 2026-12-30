## Habillage de l'interface : panneaux d'ardoise, boutons bleu pétrole, liserés fins, icônes claires.
## Les cadres sont dessinés au trait (nets à toutes les résolutions) sur un grain peint par
## tools/graphismes/interface.py. Icônes : game-icons.net (CC BY 3.0).
extends RefCounted

const DIR := "res://assets/ui/"

## Couleurs communes à tous les écrans.
const GOLD := Color(0.98, 0.79, 0.4)
const AMBER := Color(1.0, 0.6, 0.18)
const TEXT := Color(0.95, 0.94, 0.9)
const SOFT := Color(0.75, 0.78, 0.78)
const MUTED := Color(0.52, 0.55, 0.57)
const RED := Color(1.0, 0.5, 0.42)
const GREEN := Color(0.62, 0.88, 0.5)
const OUTLINE := Color(0.02, 0.03, 0.04, 0.92)

## Fonds : panneaux, fiches posées dessus, boutons, bouton principal, éléments verrouillés, voile.
const SLATE := Color(0.07, 0.082, 0.096, 0.96)
const CARD := Color(0.118, 0.138, 0.158, 0.96)
const TEAL := Color(0.098, 0.222, 0.282, 0.97)
const TEAL_LIGHT := Color(0.125, 0.38, 0.46, 0.98)
const LOCKED := Color(0.09, 0.102, 0.115, 0.85)
const WON := Color(0.2, 0.175, 0.11, 0.97)
const VEIL := Color(0.022, 0.036, 0.048)
const EDGE := Color(0.3, 0.36, 0.4)
const EDGE_LIGHT := Color(0.5, 0.58, 0.62)

## Force du grain d'ardoise et arrondi des coins de chaque genre de cadre.
const GRAIN := {"panel": 0.17, "card": 0.17, "cell": 0.12, "button": 0.1}
const CORNER := {"panel": 0, "card": 3, "cell": 2, "button": 2}

## Largeur du second filet, en retrait du bord, gravé dans les grandes fenêtres.
const ENGRAVING := 7.0

## Icône posée d'office sur les boutons qui portent ces mots (voir hud._button).
const LABEL_ICONS := {
	"Jouer": "epees", "Défendre !": "epees", "Mes niveaux": "plume", "Tutoriel": "livre", "Succès": "coupe",
	"Quitter": "porte", "Retour": "retour", "Fermer": "fermer", "Valider": "valider", "Compris !": "valider",
	"Réinitialiser": "recommencer", "Recommencer le niveau": "recommencer", "Rejouer": "recommencer",
	"Réessayer": "recommencer", "Reprendre": "lecture", "Pause": "pause", "Vitesse x1": "vitesse",
	"Améliorer": "ameliorer", "Menu principal": "tour", "Carte des niveaux": "carte", "Niveau suivant": "suivant",
	"Compétences": "competences", "Modifier": "plume", "Modifier ce niveau": "plume", "Partager": "partager",
	"Dupliquer": "copier", "Supprimer": "corbeille", "Créer un niveau": "marteau", "Coller un code": "copier",
	"Copier le code": "copier", "Ajouter le niveau": "valider", "Annuler": "fermer", "Vagues": "vague",
	"Réglages": "reglages", "Tout vider": "corbeille", "Rétablir": "retablir",
}

static var _textures := {}
static var _body: Font
static var _title: Font
static var _theme: Theme
static var _shade: GradientTexture2D


## Un cadre : fond uni, dégradé (boutons), grain d'ardoise, reflet en haut et liseré.
class Frame extends StyleBox:
	var fill := StyleBoxFlat.new()
	var grain: Texture2D
	var grain_force := 0.15
	var shade: Texture2D
	var shine := 0.07
	var engraved := false

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return rect.grow(fill.shadow_size + 8.0)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		fill.draw(to_canvas_item, rect)
		var inner := rect.grow(-float(fill.border_width_left))
		if not inner.has_area():
			return
		if shade:
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item, inner, shade.get_rid())
		if grain:
			# Grain deux fois plus fin que sa texture : il reste net sur un grand écran.
			RenderingServer.canvas_item_add_set_transform(to_canvas_item,
					Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO))
			RenderingServer.canvas_item_add_texture_rect(to_canvas_item,
					Rect2(inner.position * 2.0, inner.size * 2.0), grain.get_rid(), true, Color(1, 1, 1, grain_force))
			RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D.IDENTITY)
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(inner.position, Vector2(inner.size.x, 1.0)),
				Color(1, 1, 1, shine))
		if engraved:
			_engrave(to_canvas_item, rect.grow(-ENGRAVING))

	## Filet fin en retrait du bord, avec un petit losange à chaque coin.
	func _engrave(to_canvas_item: RID, r: Rect2) -> void:
		var faint := Color(fill.border_color, 0.4)
		for line in [Rect2(r.position, Vector2(r.size.x, 1.0)), Rect2(r.position, Vector2(1.0, r.size.y)),
				Rect2(r.position + Vector2(0, r.size.y - 1.0), Vector2(r.size.x, 1.0)),
				Rect2(r.position + Vector2(r.size.x - 1.0, 0), Vector2(1.0, r.size.y))]:
			RenderingServer.canvas_item_add_rect(to_canvas_item, line, faint)
		for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var c: Vector2 = corner
			RenderingServer.canvas_item_add_polygon(to_canvas_item, PackedVector2Array([c + Vector2(0, -4),
					c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), PackedColorArray([fill.border_color]))


static func _texture(file: String) -> Texture2D:
	if not _textures.has(file):
		var path := DIR + file
		_textures[file] = load(path) if ResourceLoader.exists(path) else null
	return _textures[file]


## Une icône claire de assets/ui/icones (voir tools/graphismes/interface.py).
static func icon(id: String) -> Texture2D:
	return _texture("icones/%s.svg" % id)


## Cadre : genre ("panel" grand fond, "card" fenêtre ornée, "cell" fiche, "button"), couleurs du
## fond et du liseré, marge intérieure.
static func frame(kind: String, bg: Color, edge: Color, pad := 12.0) -> StyleBox:
	var f := Frame.new()
	f.fill.bg_color = bg
	f.fill.border_color = edge
	f.fill.set_border_width_all(1)
	f.fill.set_corner_radius_all(CORNER[kind])
	f.grain = _texture("grain.png")
	f.grain_force = GRAIN[kind]
	f.set_content_margin_all(pad)
	match kind:
		"button":
			f.shade = _button_shade()
			f.shine = 0.13
		"card":
			f.engraved = true
			f.fill.shadow_color = Color(0, 0, 0, 0.45)
			f.fill.shadow_size = 18
	return f


## Lumière venue du haut : clair en haut du bouton, sombre en bas.
static func _button_shade() -> Texture2D:
	if _shade == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.0), Color(0, 0, 0, 0.26)])
		_shade = GradientTexture2D.new()
		_shade.gradient = g
		_shade.width = 4
		_shade.height = 64
		_shade.fill_to = Vector2(0, 1)
	return _shade


## Cadres d'un bouton dans chaque état : bleu pétrole, plus clair au survol, liseré ambre quand il
## est choisi. « side » et « top » : marges intérieures.
static func _button_frames(b: Button, main: bool, side: float, top: float) -> void:
	var bg := TEAL_LIGHT if main else TEAL
	var edge := Color(0.42, 0.68, 0.74) if main else Color(0.25, 0.42, 0.49)
	var states := {
		"normal": [bg, edge],
		"hover": [bg.lightened(0.13), edge.lightened(0.35)],
		"pressed": [TEAL_LIGHT, AMBER],
		"hover_pressed": [TEAL_LIGHT.lightened(0.1), AMBER.lightened(0.25)],
		"disabled": [LOCKED, Color(0.2, 0.235, 0.26)],
	}
	for state in states:
		var sb := frame("button", states[state][0], states[state][1], top)
		sb.content_margin_left = side
		sb.content_margin_right = side
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func style_button(b: Button, main := false, side := 10.0, top := 5.0) -> void:
	_button_frames(b, main, side, top)
	if main and title_font():
		b.add_theme_font_override("font", title_font())
	var tints := {"normal": TEXT, "hover": Color.WHITE, "pressed": Color(1.0, 0.93, 0.78),
			"hover_pressed": Color(1.0, 0.93, 0.78), "disabled": MUTED}
	for state in tints:
		b.add_theme_color_override("font_color" if state == "normal" else "font_%s_color" % state, tints[state])
		b.add_theme_color_override("icon_%s_color" % state, tints[state])


## Case carrée d'une palette d'outils : l'icône en haut, le nom en petit dessous.
static func style_tile(b: Button, id: String) -> void:
	_button_frames(b, false, 2.0, 4.0)
	set_icon(b, id, 22)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("h_separation", 1)
	b.add_theme_font_size_override("font_size", 11)
	b.custom_minimum_size = Vector2(51, 47)


## Pose une icône devant le texte d'un bouton.
static func set_icon(b: Button, id: String, px := 18) -> void:
	b.icon = icon(id)
	b.add_theme_constant_override("icon_max_width", px)
	b.add_theme_constant_override("h_separation", 8)


## Une icône seule, à placer dans une ligne de texte.
static func icon_rect(id: String, px: float, tint := TEXT) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(id) if id != "" else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate = tint
	return t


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


## Thème commun : boutons, panneaux, curseurs, champs, listes et bulles d'aide.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	var probe := Button.new()
	style_button(probe)
	for type in ["Button", "OptionButton"]:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			t.set_stylebox(state, type, probe.get_theme_stylebox(state))
		for state in ["", "hover_", "pressed_", "hover_pressed_", "disabled_"]:
			t.set_color("font_%scolor" % state, type, probe.get_theme_color("font_%scolor" % state))
	probe.free()
	t.set_stylebox("panel", "PanelContainer", frame("panel", SLATE, EDGE, 14.0))
	t.set_stylebox("panel", "TooltipPanel", frame("cell", Color(SLATE, 0.97), EDGE, 9.0))
	t.set_color("font_color", "TooltipLabel", TEXT)
	var line := StyleBoxLine.new()
	line.color = EDGE
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	t.set_constant("separation", "HSeparator", 7)
	_theme_fields(t)
	_theme_sliders(t)
	_theme = t
	return t


## Champs de saisie, cases à cocher et listes déroulantes.
static func _theme_fields(t: Theme) -> void:
	var field := frame("cell", Color(0.035, 0.044, 0.054, 0.96), EDGE, 6.0)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = AMBER
	focus.set_border_width_all(1)
	focus.set_corner_radius_all(CORNER["cell"])
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, field)
		t.set_stylebox("read_only", type, field)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_placeholder_color", type, MUTED)
		t.set_color("caret_color", type, GOLD)
		t.set_color("selection_color", type, Color(TEAL_LIGHT, 0.7))
	t.set_color("font_uneditable_color", "LineEdit", SOFT)
	t.set_color("font_readonly_color", "TextEdit", SOFT)
	for state in ["", "_disabled"]:
		t.set_icon("checked" + state, "CheckBox", icon("case_cochee"))
		t.set_icon("unchecked" + state, "CheckBox", icon("case"))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckBox", TEXT)
	for state in ["hover", "pressed", "hover_pressed"]:
		t.set_color("font_%s_color" % state, "CheckBox", Color.WHITE)
	for state in ["", "_hover", "_pressed", "_disabled"]:
		t.set_icon("up" + state, "SpinBox", icon("haut"))
		t.set_icon("down" + state, "SpinBox", icon("bas"))
	t.set_icon("arrow", "OptionButton", icon("bas"))
	t.set_constant("arrow_margin", "OptionButton", 8)
	t.set_stylebox("panel", "PopupMenu", frame("panel", Color(SLATE, 0.99), EDGE, 6.0))
	t.set_stylebox("hover", "PopupMenu", frame("button", TEAL_LIGHT, AMBER, 0.0))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)


## Curseurs de volume et barres de défilement.
static func _theme_sliders(t: Theme) -> void:
	var track := _bar(Color(0.03, 0.038, 0.047, 0.95), EDGE, 3.0)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", _bar(TEAL_LIGHT, EDGE, 3.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _bar(TEAL_LIGHT.lightened(0.15), EDGE, 3.0))
	t.set_icon("grabber", "HSlider", icon("curseur"))
	t.set_icon("grabber_highlight", "HSlider", icon("curseur_vif"))
	t.set_icon("grabber_disabled", "HSlider", icon("curseur"))
	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, _bar(Color(0.03, 0.038, 0.047, 0.7), Color(EDGE, 0.5), 5.0))
		t.set_stylebox("grabber", type, _bar(Color(0.27, 0.36, 0.41), Color(0.4, 0.5, 0.55), 5.0))
		t.set_stylebox("grabber_highlight", type, _bar(Color(0.34, 0.47, 0.53), Color(0.5, 0.62, 0.68), 5.0))
		t.set_stylebox("grabber_pressed", type, _bar(TEAL_LIGHT, AMBER, 5.0))


static func _bar(bg: Color, edge: Color, half: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(half)
	return sb
