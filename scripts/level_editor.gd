## Éditeur de niveaux : on dessine directement sur la vraie carte 3D, reconstruite après chaque
## modification. Les règles et le format sont dans custom_levels.gd ; les vagues et les réglages
## s'ouvrent dans level_editor_forms.gd. Chaque modification est enregistrée aussitôt.
extends Control

const CustomLevels := preload("res://scripts/custom_levels.gd")
const Levels := preload("res://scripts/levels.gd")
const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")
const FormsScript := preload("res://scripts/level_editor_forms.gd")
const CatalogScript := preload("res://scripts/level_editor_catalog.gd")
const Props := preload("res://scripts/props.gd")

const PANEL_X := 1040
const NOWHERE := Vector2i(-100, -100)
const HISTORY := 100

## Outils : identifiant, nom du bouton, mode d'emploi, icône.
const TOOLS := [
	["castle", "Château", "Cliquez là où placer le château à défendre. Les routes s'y raccordent toutes seules.",
			"tour"],
	["road", "Route", "Cliquez sur un bord de la carte (gauche, haut ou bas), puis de virage en virage jusqu'au "
			+ "château. On peut aussi glisser, ou finir sur une autre route pour la rejoindre.", "route"],
	["river", "Rivière", "Cliquez sur un bord, puis de virage en virage jusqu'à un autre bord. "
			+ "Un pont se crée là où elle croise une route tout droit.", "riviere"],
	["lake", "Lac", "Cliquez pour poser un petit lac, ou glissez pour l'agrandir.", "lac"],
	["decor", "Objets", "Cliquez pour poser, glissez pour en poser plusieurs. Molette ou R : tourner.", "objets"],
	["move", "Déplacer", "Cliquez sur un objet, une scène ou le château pour le prendre, puis là où le reposer.",
			"deplacer"],
	["erase", "Gomme", "Cliquez sur ce que vous voulez retirer : objet, scène, lac, rivière, route ou château.",
			"gomme"],
]

const OK_COLOR := Color(0.3, 1.0, 0.3, 0.45)
const BAD_COLOR := Color(1.0, 0.25, 0.2, 0.45)
const DRAFT_COLOR := Color(1.0, 0.8, 0.2, 0.7)
const NEXT_COLOR := Color(1.0, 0.95, 0.6, 0.4)

## Historique (annuler / rétablir) du niveau ouvert, gardé quand on va tester puis revenir.
static var _undo: Array = []
static var _redo: Array = []
static var _history_id := ""

var level := {}
var tool_name := "castle"

## Ce que pose l'outil « Objets » : un modèle (voir props.gd) ou une scène (MapBuilder.FOOT).
var kind := "forest/tree"

## Réglages du prochain objet : rotation en degrés, taille en %, hauteur en centièmes de case.
var turn := 0
var scale_percent := 55
var height := 0

## Aligner sur les cases ; empiler sur ce qui est dessous ; changer de rotation à chaque pose.
var aligned := false
var piling := false
var random_turn := true

## Route ou rivière en cours de tracé : cases voisines, à partir de l'entrée hors carte.
var draft: Array = []

var _main
var _hud
var _hover := NOWHERE
var _pressing := false
var _lake_from := NOWHERE
var _marks: Node3D
var _numbers: Node3D
var _tool_buttons := {}
var _brush: VBoxContainer
var _brush_rows: VBoxContainer
var _kind_button: Button
var _spins := {}
var _boxes := {}
var _help: Label
var _status: Label
var _message: Label
var _message_time := 0.0
var _title: LineEdit
var _theme_choice: OptionButton
var _undo_button: Button
var _redo_button: Button
var _test_button: Button
var _forms
var _catalog

## Point visé, en cases, et dernier objet posé pendant un glissement.
var _aim := Vector2(NOWHERE)
var _last_drop := Vector2(NOWHERE)

## Objet pris avec « Déplacer », pas encore reposé, et l'endroit où il a été pris.
var _carried := false
var _grabbed := Vector2(NOWHERE)
var _ghost: Node3D
var _ghost_kind := ""


func setup(main, hud) -> void:
	_main = main
	_hud = hud
	level = CustomLevels.opened
	if _history_id != level["id"]:
		_history_id = level["id"]
		_undo.clear()
		_redo.clear()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_marks = Node3D.new()
	_main.add_child(_marks)
	_numbers = Node3D.new()
	_main.add_child(_numbers)
	_build_panel()
	_message = _hud._label("", 20, UiSkin.GOLD)
	_message.add_theme_color_override("font_outline_color", UiSkin.OUTLINE)
	_message.add_theme_constant_override("outline_size", 8)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.position = Vector2(0, 16)
	_message.size = Vector2(PANEL_X, 34)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_message)
	_forms = FormsScript.new()
	_forms.setup(self, _hud)
	add_child(_forms)
	_catalog = CatalogScript.new()
	_catalog.setup(self, _hud)
	add_child(_catalog)
	_draw_border()
	select_tool("road" if CustomLevels.has_castle(level) else "castle")
	refresh()


# --- Panneau de droite ----------------------------------------------------------

func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(PANEL_X, 0)
	panel.size = Vector2(1280 - PANEL_X, 720)
	panel.clip_contents = true
	panel.add_theme_stylebox_override("panel", UiSkin.frame("panel", Color(UiSkin.SLATE, 1.0), UiSkin.EDGE, 12.0))
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	_title = LineEdit.new()
	_title.max_length = CustomLevels.TITLE_LENGTH
	_title.placeholder_text = "Nom du niveau"
	_title.text = level["title"]
	_title.text_changed.connect(set_text.bind("title"))
	vb.add_child(_title)
	_theme_choice = OptionButton.new()
	_theme_choice.focus_mode = Control.FOCUS_NONE
	_theme_choice.fit_to_longest_item = false
	_theme_choice.clip_text = true
	_theme_choice.tooltip_text = "Paysage du niveau"
	for chapter in Levels.CHAPTERS:
		_theme_choice.add_item(chapter["title"])
	_theme_choice.item_selected.connect(func(i: int) -> void: set_theme_name(Levels.CHAPTERS[i]["theme"]))
	vb.add_child(_theme_choice)
	var grid := GridContainer.new()
	grid.columns = 4
	vb.add_child(grid)
	for entry in TOOLS:
		var b := _button(grid, entry[1], _click_tool.bind(entry[0]))
		b.toggle_mode = true
		UiSkin.style_tile(b, entry[3])
		_tool_buttons[entry[0]] = b
	var clear := _button(grid, "Tout vider", clear_map)
	UiSkin.style_tile(clear, "corbeille")
	clear.tooltip_text = "Retire tout de la carte (Ctrl+Z pour revenir en arrière)."
	_help = _hud._label("", 14)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.custom_minimum_size = Vector2(200, 0)
	vb.add_child(_help)
	_build_brush(vb)
	_status = _hud._label("", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(200, 0)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	vb.add_child(_status)
	var history := HBoxContainer.new()
	vb.add_child(history)
	_undo_button = _button(history, "Annuler", undo)
	_undo_button.tooltip_text = "Ctrl+Z"
	UiSkin.set_icon(_undo_button, "recommencer")
	_redo_button = _button(history, "Rétablir", redo)
	_redo_button.tooltip_text = "Ctrl+Y"
	var forms := HBoxContainer.new()
	vb.add_child(forms)
	_button(forms, "Vagues", func() -> void: _open_form("waves"))
	_button(forms, "Réglages", func() -> void: _open_form("settings"))
	var last := HBoxContainer.new()
	vb.add_child(last)
	_test_button = _button(last, "Jouer", _test)
	_test_button.custom_minimum_size = Vector2(0, 42)
	_hud._style_menu_button(_test_button, true)
	_button(last, "Quitter", func() -> void:
		_put_back()
		_hud._goto_my_levels())


## Choix et réglages de l'objet à poser.
func _build_brush(vb: VBoxContainer) -> void:
	_brush = VBoxContainer.new()
	_brush.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_brush)
	_kind_button = _button(_brush, "", toggle_catalog)
	_kind_button.custom_minimum_size = Vector2(0, 64)
	_kind_button.expand_icon = true
	_kind_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kind_button.tooltip_text = "Ouvrir le catalogue"
	_brush_rows = VBoxContainer.new()
	_brush_rows.add_theme_constant_override("separation", 2)
	_brush.add_child(_brush_rows)
	for entry in [["turn", "Rotation", 0, 345, 15, "°"],
			["scale_percent", "Taille", Props.SIZES[0], Props.SIZES[1], 5, " %"],
			["height", "Hauteur", 0, Props.MAX_HEIGHT, 5, ""]]:
		var row := HBoxContainer.new()
		_brush_rows.add_child(row)
		var l: Label = _hud._label(entry[1], 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var box := SpinBox.new()
		box.min_value = entry[2]
		box.max_value = entry[3]
		box.step = entry[4]
		box.suffix = entry[5]
		box.value_changed.connect(func(v: float) -> void: set(entry[0], int(v)))
		row.add_child(box)
		_spins[entry[0]] = box
	for entry in [["aligned", "Aligner sur les cases"], ["piling", "Empiler sur l'objet dessous"],
			["random_turn", "Tourner au hasard"]]:
		var box := CheckBox.new()
		box.text = entry[1]
		box.focus_mode = Control.FOCUS_NONE
		box.add_theme_font_size_override("font_size", 14)
		box.toggled.connect(func(on: bool) -> void: set(entry[0], on))
		_brush_rows.add_child(box)
		_boxes[entry[0]] = box


## Contour du plateau : seules les cases à l'intérieur servent aux routes et aux tours.
func _draw_border() -> void:
	var w := float(CustomLevels.COLS)
	var h := float(CustomLevels.ROWS)
	var y: float = _main.GROUND_Y + 0.03
	for side in [[Vector3(w / 2, y, 0), Vector3(w, 0.02, 0.06)], [Vector3(w / 2, y, h), Vector3(w, 0.02, 0.06)],
			[Vector3(0, y, h / 2), Vector3(0.06, 0.02, h)], [Vector3(w, y, h / 2), Vector3(0.06, 0.02, h)]]:
		Kit.box(_main, side[1], side[0], Color(1.0, 0.9, 0.5, 0.7))
	# Quadrillage discret, pour repérer les cases sur l'herbe vide.
	var faint := Color(1.0, 1.0, 1.0, 0.16)
	for x in range(1, CustomLevels.COLS):
		Kit.box(_main, Vector3(0.025, 0.01, h), Vector3(x, y - 0.015, h / 2), faint)
	for z in range(1, CustomLevels.ROWS):
		Kit.box(_main, Vector3(w, 0.01, 0.025), Vector3(w / 2, y - 0.015, z), faint)


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b: Button = _hud._button(text, action)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 15)
	parent.add_child(b)
	return b


## Le bouton « Objets » ouvre aussi le catalogue.
func _click_tool(id: String) -> void:
	var was_open: bool = _catalog.visible
	select_tool(id)
	if id == "decor" and not was_open:
		toggle_catalog()


func select_tool(id: String) -> void:
	if id != "decor":
		_put_back()
	tool_name = id
	draft.clear()
	_lake_from = NOWHERE
	_forms.close()
	_catalog.close()
	for entry in TOOLS:
		_tool_buttons[entry[0]].set_pressed_no_signal(entry[0] == id)
		if entry[0] == id:
			_help.text = entry[2]
	_brush.visible = id == "decor"
	# Hors du choix d'un décor, l'état du niveau occupe la place libre, en bas du panneau.
	_status.size_flags_vertical = Control.SIZE_FILL if id == "decor" else Control.SIZE_EXPAND_FILL
	_show_marks()


## Choisit l'objet ou la scène à poser, avec des réglages qui lui conviennent.
func choose(id: String) -> void:
	_put_back()
	kind = id
	if not _is_scene():
		var wild: bool = Props.CATALOG[0][1].has(id)
		scale_percent = Props.usual_size(id)
		height = 0
		turn = 0
		aligned = not wild
		random_turn = wild
	select_tool("decor")
	refresh()


func toggle_catalog() -> void:
	_put_back()
	_catalog.toggle()


func _is_scene() -> bool:
	return CustomLevels.DECOR_NAMES.has(kind)


func _open_form(which: String) -> void:
	_put_back()
	_catalog.close()
	draft.clear()
	_show_marks()
	_forms.toggle(which)


func _test() -> void:
	_put_back()
	if CustomLevels.problems(level).is_empty():
		_hud.open_custom("play")


## Met à jour les boutons et la liste de ce qui manque au niveau.
func refresh() -> void:
	_show_brush()
	_theme_choice.select(CustomLevels.chapter_of(level["theme"]))
	_undo_button.disabled = _undo.is_empty()
	_redo_button.disabled = _redo.is_empty()
	var todo := CustomLevels.problems(level)
	_test_button.disabled = not todo.is_empty()
	_status.text = "Prêt à jouer. Tout est enregistré." if todo.is_empty() else "À faire : " + todo[0]
	_status.add_theme_color_override("font_color", UiSkin.GREEN if todo.is_empty() else UiSkin.RED)
	_show_numbers()


func _show_brush() -> void:
	_kind_button.text = "Catalogue :\n" + CatalogScript.title_of(kind)
	_kind_button.icon = CatalogScript.picture_of(kind)
	# Une scène a toujours la même taille ; un sol ne fait que tourner.
	_brush_rows.visible = not _is_scene()
	var floor_tile := Props.is_ground(kind)
	for key in _spins:
		_spins[key].set_value_no_signal(get(key))
		_spins[key].get_parent().visible = key == "turn" or not floor_tile
	for key in _boxes:
		_boxes[key].set_pressed_no_signal(get(key))
		_boxes[key].visible = not floor_tile


func say(text: String) -> void:
	_message.text = text
	_message_time = 3.5


# --- Modifications ---------------------------------------------------------------

## Applique une modification (une fonction qui change le niveau), l'enregistre et la rend
## annulable. "map" : la carte a changé, il faut la reconstruire. "same_step" : la modification
## prolonge la précédente, et s'annule avec elle.
func change(edit: Callable, map := true, same_step := false) -> void:
	if not same_step:
		_undo.append(level.duplicate(true))
	if _undo.size() > HISTORY:
		_undo.pop_front()
	_redo.clear()
	edit.call()
	_changed(map)


func _changed(map: bool) -> void:
	# Le niveau n'est plus celui qui a été gagné : ses étoiles sont à regagner.
	level["best"] = 0
	_save()
	if map:
		_main.level = CustomLevels.compile(level)
		_main.build_world()
	refresh()


func _save() -> void:
	if not CustomLevels.save(level):
		say("Le niveau n'a pas pu être enregistré sur cet appareil.")


func undo() -> void:
	_carried = false
	_travel(_undo, _redo)


func redo() -> void:
	_travel(_redo, _undo)


func _travel(from: Array, to: Array) -> void:
	if from.is_empty():
		return
	to.append(level.duplicate(true))
	var before: Dictionary = from.pop_back()
	draft.clear()
	# Le nom et le récit ne font pas partie de l'historique.
	for key in before:
		if not key in ["title", "author", "story"]:
			level[key] = before[key]
	_main.level = CustomLevels.compile(level)
	_main.apply_mood()
	_changed(true)
	_forms.rebuild()
	_show_marks()


func set_text(text: String, key: String) -> void:
	level[key] = text.strip_edges()
	if key == "title" and level[key] == "":
		level[key] = "Sans titre"
	_save()


func set_theme_name(id: String) -> void:
	if id == level["theme"]:
		return
	change(func() -> void: level["theme"] = id)
	_main.apply_mood()


func clear_map() -> void:
	select_tool("castle")
	change(func() -> void:
		for key in ["lanes", "rivers", "lakes", "decor", "props"]:
			level[key] = []
		_remove_castle())


## Sans château, les routes ne mènent nulle part : elles disparaissent avec lui.
func _remove_castle() -> void:
	level["castle"] = CustomLevels.NO_CASTLE
	level["lanes"] = []
	for wave in level["waves"]:
		for g in wave:
			g[2] = 0


# --- Dessin sur la carte -----------------------------------------------------------

func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message.text = ""
	var over_panel: bool = _forms.visible or _catalog.visible or get_viewport().get_mouse_position().x >= PANEL_X
	aim(Vector2(NOWHERE) if over_panel else _main.mouse_point())


func _unhandled_input(event: InputEvent) -> void:
	if _forms.visible or _catalog.visible:
		if event.is_action_pressed("ui_cancel"):
			_forms.close()
			_catalog.close()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			# Un clic sur la carte termine la saisie du nom.
			get_viewport().gui_release_focus()
			if event.pressed:
				press(_main.mouse_tile(), _main.mouse_point())
			else:
				release(_main.mouse_tile(), _main.mouse_point())
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			cancel()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			spin(15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			spin(-15)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			cancel()
		elif event.keycode == KEY_R:
			spin(-45 if event.shift_pressed else 45)
		elif event.is_command_or_control_pressed():
			if event.keycode == KEY_Y or (event.keycode == KEY_Z and event.shift_pressed):
				redo()
			elif event.keycode == KEY_Z:
				undo()


func cancel() -> void:
	if _carried:
		select_tool("move")
	draft.clear()
	_pressing = false
	_lake_from = NOWHERE
	_show_marks()


## Tourne l'objet à poser.
func spin(degrees: int) -> void:
	if tool_name != "decor" or _is_scene():
		return
	turn = posmod(turn + degrees, 360)
	_show_brush()
	_show_ghost()


## Suit le point visé par la souris, en cases.
func aim(point: Vector2) -> void:
	if point != _aim:
		_aim = point
		if _pressing and tool_name == "decor" and not _is_scene() and not _carried and _far_enough():
			_place_prop(true)
		if tool_name in ["erase", "move"]:
			_show_marks()
		else:
			_show_ghost()
	hover(Vector2i(point.floor()))


func hover(t: Vector2i) -> void:
	if t == _hover:
		return
	_hover = t
	if _pressing and not draft.is_empty() and CustomLevels.in_map(t):
		_extend(t, false)
	_show_marks()


## Clic sur une case ; "point" précise l'endroit visé, son milieu par défaut.
func press(t: Vector2i, point := Vector2.INF) -> void:
	_aim = Vector2(t) + Vector2(0.5, 0.5) if point == Vector2.INF else point
	# Les objets se posent aussi autour du plateau, le reste non.
	if not CustomLevels.in_map(t) and not tool_name in ["decor", "move", "erase"]:
		return
	_pressing = true
	match tool_name:
		"road", "river":
			if draft.is_empty():
				_start(t)
			else:
				_extend(t, true)
		"castle":
			_place_castle(t)
		"lake":
			_lake_from = t
		"decor":
			if _is_scene():
				_place_decor(t)
			else:
				_place_prop(false)
		"move":
			_pick_up(t)
		"erase":
			_erase(t)
	_show_marks()


func release(t: Vector2i, point := Vector2.INF) -> void:
	_pressing = false
	if tool_name == "lake" and _lake_from != NOWHERE:
		_place_lake(_lake_rect(t))
		_lake_from = NOWHERE
	elif tool_name == "road" and draft.size() > 2:
		_finish_road()
	elif tool_name == "river" and draft.size() > 2:
		_finish_river()
	elif _carried and point != Vector2.INF and point.distance_to(_grabbed) > 0.4:
		# Objet pris puis glissé : on le repose là où on relâche.
		_aim = point
		if _is_scene():
			_place_decor(t)
		else:
			_place_prop(false)
	_show_marks()


func _start(t: Vector2i) -> void:
	var river := tool_name == "river"
	if not river and not CustomLevels.has_castle(level):
		say("Posez d'abord le château : toutes les routes y mènent.")
		return
	var full: bool = level["rivers"].size() >= CustomLevels.MAX_RIVERS if river \
			else level["lanes"].size() >= CustomLevels.MAX_LANES
	if full:
		say("Pas plus de %s." % ("%d rivières" % CustomLevels.MAX_RIVERS if river
				else "%d routes" % CustomLevels.MAX_LANES))
		return
	var outside := CustomLevels.outside_of(t, river)
	if outside == t:
		say("Une rivière part d'un bord de la carte." if river
				else "Une route part du bord gauche, du haut ou du bas de la carte.")
		return
	if CustomLevels.castle_rect(level).has_point(t) or CustomLevels.lake_tiles(level).has(t):
		say("Cette case est déjà prise.")
		return
	draft = [outside, t]


## Prolonge le tracé jusqu'à la case voulue ; revenir sur ses pas l'efface jusque-là.
func _extend(t: Vector2i, explain: bool) -> void:
	var at := draft.find(t)
	if at >= 1:
		draft = draft.slice(0, at + 1)
		return
	var longer := CustomLevels.extend(level, draft, t, tool_name == "river")
	if not longer.is_empty():
		draft = longer
	elif explain:
		say("Impossible de passer par là (eau, demi-tour, ou pont qui n'est pas droit).")


func _finish_road() -> void:
	var end: Vector2i = draft[draft.size() - 1]
	var tiles := draft.duplicate()
	if not CustomLevels.castle_rect(level).has_point(end):
		var joined := []
		for pts in level["lanes"]:
			var lane: Array = Levels.polyline_tiles(pts)
			var at := lane.find(end)
			if at >= 1:
				joined = lane.slice(at + 1)
				break
		if joined.is_empty():
			return
		tiles += joined
	_commit("lanes", tiles)


func _finish_river() -> void:
	var end: Vector2i = draft[draft.size() - 1]
	var outside := CustomLevels.outside_of(end, true)
	# Dans un coin, la rivière sort tout droit.
	var ahead: Vector2i = end * 2 - draft[draft.size() - 2]
	if not CustomLevels.in_map(ahead):
		outside = ahead
	if outside != end and outside != draft[0]:
		_commit("rivers", draft + [outside])


func _commit(key: String, tiles: Array) -> void:
	var after := level.duplicate(true)
	after[key].append(CustomLevels.corners(tiles))
	var why := CustomLevels.layout_error(after)
	if why != "":
		say(why)
		return
	draft.clear()
	change(func() -> void:
		level[key] = after[key]
		CustomLevels.drop_covered_decor(level))


func _castle_at(t: Vector2i) -> Vector2i:
	return t.clamp(Vector2i.ZERO, Vector2i(CustomLevels.COLS - 2, CustomLevels.ROWS - 2))


func _place_castle(t: Vector2i) -> void:
	var after := level.duplicate(true)
	var lost := CustomLevels.move_castle(after, _castle_at(t))
	if lost < 0:
		say("Le château ne peut pas être posé sur l'eau.")
		return
	change(func() -> void: level.merge(after, true))
	if lost > 0:
		say("Une route n'a pas pu être raccordée : redessinez-la." if lost == 1
				else "%d routes n'ont pas pu être raccordées : redessinez-les." % lost)


func _lake_rect(t: Vector2i) -> Rect2i:
	if not CustomLevels.in_map(t):
		t = t.clamp(Vector2i.ZERO, Vector2i(CustomLevels.COLS - 1, CustomLevels.ROWS - 1))
	var from := _lake_from if _lake_from != NOWHERE else t
	var r := Rect2i(from, Vector2i.ONE).merge(Rect2i(t, Vector2i.ONE))
	r.size = r.size.max(Vector2i(2, 2))
	r.position = r.position.min(Vector2i(CustomLevels.COLS, CustomLevels.ROWS) - r.size)
	return r


func _place_lake(r: Rect2i) -> void:
	if level["lakes"].size() >= CustomLevels.MAX_LAKES:
		say("Pas plus de %d lacs." % CustomLevels.MAX_LAKES)
		return
	var after := level.duplicate(true)
	after["lakes"].append(r)
	var why := CustomLevels.layout_error(after)
	if why != "":
		say(why)
		return
	change(func() -> void:
		level["lakes"].append(r)
		CustomLevels.drop_covered_decor(level))


## Le décor est centré sur la case visée.
func _decor_at(t: Vector2i) -> Array:
	var foot: Vector2i = CustomLevels.MapBuilder.FOOT[kind]
	var most := Vector2i(CustomLevels.COLS, CustomLevels.ROWS) - foot
	return [kind, (t - (foot - Vector2i.ONE) / 2).clamp(Vector2i.ZERO, most)]


func _place_decor(t: Vector2i) -> void:
	var item := _decor_at(t)
	if level["decor"].size() >= CustomLevels.MAX_DECOR:
		say("Pas plus de %d décors." % CustomLevels.MAX_DECOR)
	elif not CustomLevels.decor_fits(level, item):
		say("Cette scène ne tient pas ici : il lui faut de l'herbe libre, loin du château.")
	else:
		change(func() -> void: level["decor"].append(item), true, _carried)
		_dropped()


## Après la pose d'un objet déplacé, on revient à l'outil « Déplacer ».
func _dropped() -> void:
	if _carried:
		_carried = false
		select_tool("move")


## Annule un déplacement en cours : l'objet retourne à sa place.
func _put_back() -> void:
	if _carried:
		undo()


## L'objet tel qu'il serait posé au point visé.
func _prop_here() -> Array:
	var at := Props.snap(kind, _aim, turn) if aligned or Props.is_ground(kind) else _aim
	if Props.is_ground(kind):
		return [kind, roundi(at.x * 100), roundi(at.y * 100), roundi(turn / 90.0) * 90 % 360, 100, 0]
	var base := CustomLevels.pile_height(level, at) if piling else 0
	return [kind, roundi(at.x * 100), roundi(at.y * 100), turn, scale_percent, mini(base + height, Props.MAX_HEIGHT)]


## En glissant, les objets se suivent sans se chevaucher.
func _far_enough() -> bool:
	var here := _prop_here()
	var wide := Props.area(here).size
	return Vector2(here[1], here[2]).distance_to(_last_drop) >= maxf(25.0, minf(wide.x, wide.y) * 90.0)


func _place_prop(same_step: bool) -> void:
	var prop := _prop_here()
	if level["props"].size() >= CustomLevels.MAX_PROPS:
		say("Pas plus de %d objets." % CustomLevels.MAX_PROPS)
		return
	if not CustomLevels.prop_fits(level, prop):
		if not same_step:
			say("Un sol ne se pose ni sur une route ni sur une rivière." if Props.is_ground(kind)
					else "C'est trop loin de la carte.")
		return
	# Reposer le même objet au même endroit ne ferait que le doubler.
	if level["props"].has(prop):
		return
	_last_drop = Vector2(prop[1], prop[2])
	var floor_tile := Props.is_ground(kind)
	change(func() -> void: CustomLevels.add_prop(level, prop), floor_tile, same_step or _carried)
	if not floor_tile:
		_main.add_prop(prop)
	if random_turn and not _carried and not floor_tile:
		turn = randi() % 24 * 15
		_show_brush()
	_dropped()


## Prend l'objet, la scène ou le château visé pour le poser ailleurs.
func _pick_up(t: Vector2i) -> void:
	var found := _under(t)
	if found.is_empty():
		return
	if found[0] == "castle":
		select_tool("castle")
		return
	if not found[0] in ["props", "decor"]:
		say("Une route, une rivière ou un lac ne se déplace pas : retirez-le avec la gomme et redessinez-le.")
		return
	var item: Array = level[found[0]][found[1]]
	change(func() -> void: level[found[0]].remove_at(found[1]))
	kind = item[0]
	if found[0] == "props":
		turn = item[3]
		scale_percent = item[4]
		height = item[5]
		aligned = false
		piling = false
	select_tool("decor")
	_carried = true
	_grabbed = _aim
	refresh()


## Ce que la gomme retirerait sur une case : [liste, position, cases], ou [] s'il n'y a rien.
func _under(t: Vector2i) -> Array:
	var p := CustomLevels.prop_at(level, _aim)
	if p >= 0 and not Props.is_ground(level["props"][p][0]):
		return ["props", p, Props.tiles(level["props"][p])]
	for i in level["decor"].size():
		var r := CustomLevels.decor_rect(level["decor"][i])
		if r.has_point(t):
			return ["decor", i, CustomLevels.rect_tiles(r)]
	for i in level["lakes"].size():
		if level["lakes"][i].has_point(t):
			return ["lakes", i, CustomLevels.rect_tiles(level["lakes"][i])]
	if CustomLevels.castle_rect(level).has_point(t):
		return ["castle", 0, CustomLevels.rect_tiles(CustomLevels.castle_rect(level))]
	for key in ["lanes", "rivers"]:
		# La dernière route dessinée d'abord : c'est souvent elle qu'on veut reprendre.
		for i in range(level[key].size() - 1, -1, -1):
			var tiles: Array = Levels.polyline_tiles(level[key][i])
			if tiles.has(t):
				return [key, i, tiles.filter(CustomLevels.in_map)]
	return ["props", p, Props.tiles(level["props"][p])] if p >= 0 else []


func _erase(t: Vector2i) -> void:
	var found := _under(t)
	if found.is_empty():
		return
	if found[0] == "castle":
		change(_remove_castle)
		say("Château retiré, avec les routes qui y menaient.")
		return
	change(func() -> void:
		level[found[0]].remove_at(found[1])
		if found[0] == "lanes":
			CustomLevels.fix_lane_numbers(level, found[1]))


# --- Repères sur la carte ------------------------------------------------------------

func _show_marks() -> void:
	if _marks == null:
		return
	for c in _marks.get_children():
		_marks.remove_child(c)
		c.queue_free()
	for t in draft:
		_mark(t, DRAFT_COLOR)
	_show_ghost()
	if tool_name in ["erase", "move"]:
		var found := _under(_hover)
		for t in ([] if found.is_empty() else found[2]):
			_mark(t, BAD_COLOR if tool_name == "erase" else NEXT_COLOR)
	if not CustomLevels.in_map(_hover):
		return
	match tool_name:
		"road", "river":
			if draft.is_empty():
				var starts := CustomLevels.outside_of(_hover, tool_name == "river") != _hover
				_mark(_hover, OK_COLOR if starts else BAD_COLOR)
			else:
				var next := CustomLevels.extend(level, draft, _hover, tool_name == "river")
				if next.is_empty() and not draft.has(_hover):
					_mark(_hover, BAD_COLOR)
				for t in next.slice(draft.size()):
					_mark(t, NEXT_COLOR)
		"castle":
			_mark_rect(Rect2i(_castle_at(_hover), Vector2i(2, 2)), OK_COLOR)
		"lake":
			_mark_rect(_lake_rect(_hover), Color(0.3, 0.6, 1.0, 0.5))
		"decor":
			if _is_scene():
				var item := _decor_at(_hover)
				_mark_rect(CustomLevels.decor_rect(item), OK_COLOR if CustomLevels.decor_fits(level, item)
						else BAD_COLOR)


## Aperçu translucide de l'objet à poser.
func _show_ghost() -> void:
	var prop := _prop_here() if tool_name == "decor" and not _is_scene() else []
	var shown: bool = not prop.is_empty() and CustomLevels.prop_fits(level, prop) and not _catalog.visible
	if shown and _ghost_kind != kind:
		if _ghost:
			_ghost.queue_free()
		_ghost = Props.make(_main, kind)
		Models.fantome(_ghost, Color(0.8, 1.0, 0.8, 0.6))
		_ghost_kind = kind
	if _ghost:
		_ghost.visible = shown
	if shown:
		Props.place(_ghost, prop)
		# Un peu plus haut, pour ne pas se confondre avec le sol qu'il recouvre.
		_ghost.position.y += 0.01


func _mark(t: Vector2i, tint: Color) -> void:
	Kit.box(_marks, Vector3(0.94, 0.03, 0.94), _main.tile_3d(t, _main.GROUND_Y + 0.03), tint)


func _mark_rect(r: Rect2i, tint: Color) -> void:
	for t in CustomLevels.rect_tiles(r):
		_mark(t, tint)


## Numéro de chaque route à son entrée : les vagues s'y rapportent.
func _show_numbers() -> void:
	for c in _numbers.get_children():
		_numbers.remove_child(c)
		c.queue_free()
	var used := {}
	for i in level["lanes"].size():
		var t: Vector2i = level["lanes"][i][0]
		var label := Label3D.new()
		label.text = str(i + 1)
		label.font = UiSkin.title_font()
		label.font_size = 96
		label.outline_size = 28
		label.outline_modulate = UiSkin.OUTLINE
		label.modulate = UiSkin.GOLD
		label.pixel_size = 0.008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		# Deux routes parties de la même case : les numéros se suivent.
		var inward: Vector2i = t.clamp(Vector2i.ZERO, Vector2i(CustomLevels.COLS - 1, CustomLevels.ROWS - 1))
		label.position = _main.tile_3d(inward, 0.7) + Vector3(0.6 * used.get(t, 0), 0, 0)
		used[t] = used.get(t, 0) + 1
		_numbers.add_child(label)
