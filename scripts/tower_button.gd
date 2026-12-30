## Case d'une tour dans la barre de construction, en bas de l'écran : portrait, nom, prix et touche du
## clavier ; un cadenas et le niveau d'arrivée si elle n'est pas encore débloquée.
## Les portraits sont photographiés dans le jeu par tools/portraits_tours.gd.
extends Button

const GameData := preload("res://scripts/game_data.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")

## Noms courts, qui tiennent sous le portrait.
const SHORT_NAMES := {"pikemen": "Piquiers", "archer": "Archers", "catapult": "Catapulte", "poison": "Alchimiste",
	"mage": "Mage", "bombard": "Bombarde", "trebuchet": "Trébuchet", "banner": "Étendard"}

const CASE := Vector2(64, 91)
const PICTURE := 54.0

## Fond des portraits.
const GROUND := Color(0.135, 0.19, 0.2, 0.97)

var _kind := ""
var _tip := ""
var _picture: TextureRect
var _name: Label
var _price: Label
var _key: Label
var _lock: TextureRect


static func portrait(kind: String) -> Texture2D:
	var path := "res://assets/ui/tours/%s.png" % kind
	return load(path) if ResourceLoader.exists(path) else null


## « key » : touche du clavier ; « fresh » : tour qui arrive dans ce niveau, signalée en doré.
func setup(kind: String, key: int, fresh: bool) -> Button:
	var d: Dictionary = GameData.TOWERS[kind]
	_kind = kind
	_tip = "%s (touche %d)\n%s%s" % [d["name"], key, "Nouvelle tour ! " if fresh else "", d["desc"]]
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = CASE
	var edge: Color = UiSkin.GOLD if fresh else UiSkin.EDGE
	_style("normal", GROUND, edge, 2 if fresh else 1)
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
	_picture.size = Vector2(CASE.x - 4, PICTURE)
	add_child(_picture)
	_lock = UiSkin.icon_rect("cadenas", 22, UiSkin.SOFT)
	_lock.position = Vector2((CASE.x - 22) / 2.0, (PICTURE - 18) / 2.0)
	_lock.size = Vector2(22, 22)
	_lock.visible = false
	add_child(_lock)
	_key = _line(str(key), 12, UiSkin.SOFT, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
	_name = _line(SHORT_NAMES[kind], 12, UiSkin.TEXT, PICTURE - 2)
	_price = _line("", 16, UiSkin.GOLD, PICTURE + 13)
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
	l.position = Vector2(4 if side == HORIZONTAL_ALIGNMENT_LEFT else 0, y)
	l.size = Vector2(CASE.x, 20)
	add_child(l)
	return l


## Prix du moment, tour abordable ou non, et tour choisie.
func refresh(price: int, affordable: bool, chosen: bool) -> void:
	_lock.visible = false
	_key.visible = true
	tooltip_text = _tip
	_price.text = str(price)
	_price.add_theme_font_size_override("font_size", 16)
	_price.add_theme_color_override("font_color", UiSkin.GOLD if affordable else UiSkin.RED)
	_name.add_theme_color_override("font_color", UiSkin.TEXT if affordable else UiSkin.MUTED)
	_picture.modulate = Color.WHITE if affordable else Color(0.42, 0.45, 0.48)
	disabled = not affordable
	set_pressed_no_signal(chosen)


## Tour pas encore débloquée : sa silhouette et le niveau où elle arrive.
func lock(level_number: int) -> void:
	_lock.visible = true
	_key.visible = false
	tooltip_text = "%s : arrive au niveau %d" % [GameData.TOWERS[_kind]["name"], level_number]
	_price.text = "niveau %d" % level_number
	_price.add_theme_font_size_override("font_size", 12)
	_price.add_theme_color_override("font_color", UiSkin.MUTED)
	_name.add_theme_color_override("font_color", UiSkin.MUTED)
	_picture.modulate = Color(0.12, 0.14, 0.16)
	disabled = true
	set_pressed_no_signal(false)
