## Case d'une tour dans le panneau « Construire » : portrait, nom, prix et touche du clavier.
## Les portraits sont photographiés dans le jeu par tools/portraits_tours.gd.
extends Button

const GameData := preload("res://scripts/game_data.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")

## Noms courts, qui tiennent sous le portrait.
const SHORT_NAMES := {"pikemen": "Piquiers", "archer": "Archers", "catapult": "Catapulte", "poison": "Alchimiste",
	"mage": "Mage", "bombard": "Bombarde", "trebuchet": "Trébuchet", "banner": "Étendard"}

const CASE := Vector2(51, 65)

## Fond des portraits.
const GROUND := Color(0.135, 0.19, 0.2, 0.97)

var _picture: TextureRect
var _name: Label
var _price: Label


static func portrait(kind: String) -> Texture2D:
	var path := "res://assets/ui/tours/%s.png" % kind
	return load(path) if ResourceLoader.exists(path) else null


## « key » : touche du clavier ; « fresh » : tour qui arrive dans ce niveau, signalée en doré.
func setup(kind: String, key: int, fresh: bool) -> Button:
	var d: Dictionary = GameData.TOWERS[kind]
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = CASE
	tooltip_text = "%s (touche %d)\n%s%s" % [d["name"], key, "Nouvelle tour ! " if fresh else "", d["desc"]]
	var edge: Color = UiSkin.GOLD if fresh else UiSkin.EDGE
	_style("normal", GROUND, edge)
	_style("hover", GROUND.lightened(0.1), edge.lightened(0.4))
	_style("pressed", UiSkin.TEAL_LIGHT, UiSkin.AMBER, 2)
	_style("hover_pressed", UiSkin.TEAL_LIGHT, UiSkin.AMBER, 2)
	_style("disabled", UiSkin.LOCKED, Color(edge, 0.55))
	_picture = TextureRect.new()
	_picture.texture = portrait(kind)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.position = Vector2(2, 2)
	_picture.size = Vector2(CASE.x - 4, 37)
	add_child(_picture)
	_line(str(key), 10, UiSkin.SOFT, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	_name = _line(SHORT_NAMES[kind], 10, UiSkin.TEXT, 37.0)
	_price = _line("", 13, UiSkin.GOLD, 47.0)
	return self


func _style(state: String, bg: Color, edge: Color, width := 1) -> void:
	var sb: StyleBox = UiSkin.frame("cell", bg, edge, 0.0)
	sb.fill.set_border_width_all(width)
	add_theme_stylebox_override(state, sb)


func _line(text_shown: String, px: int, tint: Color, y: float, side := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text_shown
	l.horizontal_alignment = side
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_outline_color", UiSkin.OUTLINE)
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.position = Vector2(3 if side == HORIZONTAL_ALIGNMENT_LEFT else 0, y)
	l.size = Vector2(CASE.x, 16)
	add_child(l)
	return l


## Prix du moment, tour abordable ou non, et tour choisie.
func refresh(price: int, affordable: bool, chosen: bool) -> void:
	_price.text = str(price)
	_price.add_theme_color_override("font_color", UiSkin.GOLD if affordable else UiSkin.RED)
	_name.add_theme_color_override("font_color", UiSkin.TEXT if affordable else UiSkin.MUTED)
	_picture.modulate = Color.WHITE if affordable else Color(0.42, 0.45, 0.48)
	disabled = not affordable
	set_pressed_no_signal(chosen)
