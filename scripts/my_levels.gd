## Écran « Mes niveaux » : liste des niveaux créés ou reçus, à jouer, modifier, partager
## ou supprimer. Ouvert depuis l'accueil (voir hud.gd).
extends ColorRect

const CustomLevels := preload("res://scripts/custom_levels.gd")
const Levels := preload("res://scripts/levels.gd")
const StarRow := preload("res://scripts/star_row.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")

const GREY := Color(0.85, 0.8, 0.72)
const RED := Color(1.0, 0.5, 0.4)

var _hud
var _list: VBoxContainer
var _count: Label
var _message: Label
var _dialog: Control


func setup(hud) -> void:
	_hud = hud
	color = Color(0.05, 0.03, 0.08, 0.93)
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var vb := VBoxContainer.new()
	vb.position = Vector2(60, 26)
	vb.custom_minimum_size = Vector2(1160, 0)
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	vb.add_child(head)
	var title: Label = _hud._label("Mes niveaux", 34, UiSkin.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count = _hud._label("", 17, GREY)
	head.add_child(_count)
	_add_button(head, "Coller un code", _ask_code, 170)
	_add_button(head, "Créer un niveau", _create, 190, true)
	vb.add_child(_hud._label("Dessinez vos propres batailles, puis envoyez leur code à vos amis. "
			+ "Ces niveaux ne changent ni vos étoiles de campagne, ni vos succès.", 16, GREY))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1160, 510)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	vb.add_child(foot)
	_add_button(foot, "Retour", _back, 200)
	_message = _hud._label("", 16, UiSkin.GOLD)
	foot.add_child(_message)
	refresh()


func _add_button(parent: Control, text: String, action: Callable, width: int, strong := false) -> Button:
	var b: Button = _hud._button(text, action)
	b.custom_minimum_size = Vector2(width, 38)
	_hud._style_menu_button(b, strong)
	parent.add_child(b)
	return b


func refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var levels := CustomLevels.list()
	_count.text = "%d niveau%s" % [levels.size(), "x" if levels.size() > 1 else ""]
	if levels.is_empty():
		_list.add_child(_hud._label("Aucun niveau pour l'instant. Cliquez sur « Créer un niveau » pour commencer.",
				19))
	for l in levels:
		_list.add_child(_row(l))


func _row(l: Dictionary) -> Control:
	var todo := CustomLevels.problems(l)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiSkin.frame("015", Color(0.2, 0.13, 0.08, 0.95),
			_hud.CHAPTER_COLORS[CustomLevels.chapter_of(l["theme"])], 10.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_label: Label = _hud._label(l["title"], 20, Color(1.0, 0.93, 0.8))
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(name_label)
	var n: int = l["waves"].size()
	var info := "%d vague%s · %d or · %d vies" % [n, "s" if n > 1 else "", l["gold"], l["lives"]]
	if l["author"] != "":
		info = "par %s · %s" % [l["author"], info]
	var info_label: Label = _hud._label(info if todo.is_empty() else "Inachevé : " + todo[0], 14,
			GREY if todo.is_empty() else RED)
	info_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(info_label)
	var stars: Control = StarRow.new().setup(l["best"], 3, 16)
	stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stars)
	_add_button(row, "Jouer", _play.bind(l), 90, true).disabled = not todo.is_empty()
	_add_button(row, "Modifier", _edit.bind(l), 100)
	_add_button(row, "Partager", _share.bind(l), 100).disabled = not todo.is_empty()
	_add_button(row, "Dupliquer", _copy.bind(l), 100)
	_add_button(row, "Supprimer", _ask_remove.bind(l), 110)
	return card


# --- Actions --------------------------------------------------------------------

func _create() -> void:
	if _full():
		return
	var l := CustomLevels.new_level()
	if _store(l):
		_edit(l)


func _full() -> bool:
	if CustomLevels.list().size() < CustomLevels.MAX_LEVELS:
		return false
	_message.text = "Vous avez déjà %d niveaux : supprimez-en un d'abord." % CustomLevels.MAX_LEVELS
	return true


func _store(l: Dictionary) -> bool:
	if CustomLevels.save(l):
		return true
	_message.text = "Le niveau n'a pas pu être enregistré sur cet appareil."
	return false


func _play(l: Dictionary) -> void:
	CustomLevels.opened = l
	_hud.open_custom("brief")


func _edit(l: Dictionary) -> void:
	CustomLevels.opened = l
	_hud.open_custom("editor")


func _copy(l: Dictionary) -> void:
	if not _full() and _store(CustomLevels.copy_of(l)):
		_message.text = "Niveau dupliqué."
		refresh()


func _back() -> void:
	visible = false
	_hud._back_to_title()


# --- Fenêtres --------------------------------------------------------------------

## Fenêtre au centre de l'écran. Renvoie la colonne où placer son contenu.
func _open_dialog(title: String) -> VBoxContainer:
	_close_dialog()
	_dialog = ColorRect.new()
	_dialog.color = Color(0, 0, 0, 0.7)
	_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dialog)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _hud._card_style(UiSkin.GOLD))
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(620, 0)
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var t: Label = _hud._label(title, 28, UiSkin.GOLD)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vb.add_child(t)
	return vb


func _close_dialog() -> void:
	if _dialog:
		_dialog.queue_free()
		_dialog = null


func _paragraph(parent: Control, text: String, tint := GREY) -> Label:
	var l: Label = _hud._label(text, 16, tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	parent.add_child(l)
	return l


func _code_box(parent: Control) -> TextEdit:
	var box := TextEdit.new()
	box.custom_minimum_size = Vector2(620, 170)
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	parent.add_child(box)
	return box


func _buttons(parent: Control) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	parent.add_child(hb)
	return hb


func _share(l: Dictionary) -> void:
	var vb := _open_dialog("Partager « %s »" % l["title"])
	_paragraph(vb, "Envoyez ce code à un ami : il le colle dans « Mes niveaux », bouton « Coller un code ».")
	var box := _code_box(vb)
	box.text = CustomLevels.to_code(l)
	box.editable = false
	var hb := _buttons(vb)
	var copy := _add_button(hb, "Copier le code", func() -> void: DisplayServer.clipboard_set(box.text), 190, true)
	copy.pressed.connect(func() -> void: copy.text = "Code copié !")
	_add_button(hb, "Fermer", _close_dialog, 140)


func _ask_code() -> void:
	if _full():
		return
	var vb := _open_dialog("Coller un code")
	_paragraph(vb, "Collez ici (Ctrl+V) le code d'un niveau reçu d'un autre joueur.")
	var box := _code_box(vb)
	var error := _paragraph(vb, "", RED)
	var hb := _buttons(vb)
	_add_button(hb, "Ajouter le niveau", func() -> void:
		if not import_code(box.text):
			error.text = "Ce code n'est pas valable. Vérifiez qu'il a été copié en entier.", 190, true)
	_add_button(hb, "Annuler", _close_dialog, 140)
	box.grab_focus()


## Ajoute le niveau décrit par un code. Renvoie false si le code n'est pas valable.
func import_code(code: String) -> bool:
	var l := CustomLevels.from_code(code)
	if l.is_empty():
		return false
	_close_dialog()
	if _store(l):
		_message.text = "« %s » a été ajouté à vos niveaux." % l["title"]
		refresh()
	return true


func _ask_remove(l: Dictionary) -> void:
	var vb := _open_dialog("Supprimer « %s » ?" % l["title"])
	_paragraph(vb, "Le niveau sera effacé de cet appareil. Cette action est définitive.")
	var hb := _buttons(vb)
	_add_button(hb, "Supprimer", func() -> void:
		CustomLevels.remove(l["id"])
		_close_dialog()
		_message.text = "Niveau supprimé."
		refresh(), 160, true)
	_add_button(hb, "Annuler", _close_dialog, 140)
