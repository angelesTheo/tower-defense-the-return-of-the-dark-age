## Fenêtres de l'éditeur de niveaux : composition des vagues et réglages de la partie.
extends PanelContainer

const CustomLevels := preload("res://scripts/custom_levels.gd")
const GameData := preload("res://scripts/game_data.gd")
const Levels := preload("res://scripts/levels.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")

const GREY := UiSkin.SOFT

## Titres de la liste des ennemis (voir Bestiary.ENEMIES, "chief").
const RANKS := {"general": "Généraux", "boss": "Boss"}

var _editor
var _hud
var _which := ""
var _wave := 0

## Niveau de la campagne imité par « Remplir ».
var _like := 3
var _wave_buttons: Array = []
var _total: Label


func setup(editor, hud) -> void:
	_editor = editor
	_hud = hud
	visible = false
	position = Vector2(40, 40)
	size = Vector2(960, 640)
	add_theme_stylebox_override("panel", UiSkin.frame("card", Color(UiSkin.SLATE, 0.98), UiSkin.EDGE_LIGHT, 24.0))


func toggle(which: String) -> void:
	if visible and _which == which:
		close()
		return
	_which = which
	visible = true
	rebuild()


func close() -> void:
	visible = false


func rebuild() -> void:
	if not visible:
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)
	if _which == "waves":
		_build_waves(vb)
	else:
		_build_settings(vb)


# --- Éléments communs ---------------------------------------------------------------

func _head(vb: VBoxContainer, title: String) -> void:
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t: Label = _hud._label(title, 30, UiSkin.GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_button(head, "Fermer", close, 120)


func _button(parent: Control, text: String, action: Callable, width := 0) -> Button:
	var b: Button = _hud._button(text, action)
	b.custom_minimum_size = Vector2(width, 34)
	parent.add_child(b)
	return b


func _row(parent: Control) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	parent.add_child(hb)
	return hb


func _text(parent: Control, text: String, width := 0) -> Label:
	var l: Label = _hud._label(text, 16, GREY)
	l.custom_minimum_size = Vector2(width, 0)
	parent.add_child(l)
	return l


func _number(parent: Control, value: int, low: int, high: int, step: int, action: Callable) -> SpinBox:
	var box := SpinBox.new()
	box.min_value = low
	box.max_value = high
	box.step = step
	box.value = value
	box.custom_minimum_size = Vector2(110, 0)
	box.value_changed.connect(action)
	parent.add_child(box)
	return box


# --- Vagues --------------------------------------------------------------------------

func _build_waves(vb: VBoxContainer) -> void:
	var waves: Array = _editor.level["waves"]
	_wave = clampi(_wave, 0, maxi(0, waves.size() - 1))
	_head(vb, "Vagues d'ennemis")
	var fill := _row(vb)
	_text(fill, "Remplir comme au niveau")
	_number(fill, _like, 1, Levels.count(), 1, func(v: float) -> void: _like = int(v))
	_text(fill, "de la campagne")
	_button(fill, "Remplir", _fill, 110).tooltip_text = "Remplace toutes les vagues, l'or de départ et la résistance " \
			+ "des ennemis."
	vb.add_child(HSeparator.new())
	var body := _row(vb)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(230, 0)
	body.add_child(left)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(names)
	_wave_buttons = []
	for w in waves.size():
		var b := _button(names, "", _choose_wave.bind(w))
		b.toggle_mode = true
		b.set_pressed_no_signal(w == _wave)
		_wave_buttons.append(b)
	_button(left, "Ajouter une vague", _add_wave).disabled = waves.size() >= CustomLevels.MAX_WAVES
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	_total = null
	if not waves.is_empty():
		_build_wave(right, waves[_wave])
	_refresh_counts()


func _build_wave(right: VBoxContainer, wave: Array) -> void:
	var waves: Array = _editor.level["waves"]
	var head := _row(right)
	var t: Label = _hud._label("Vague %d" % (_wave + 1), 22, UiSkin.GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_button(head, "Dupliquer", _copy_wave, 100).disabled = waves.size() >= CustomLevels.MAX_WAVES
	_button(head, "Supprimer la vague", _remove_wave, 160)
	for i in wave.size():
		_build_group(right, wave, i)
	_button(right, "Ajouter un groupe d'ennemis", _add_group, 260).disabled = wave.size() >= CustomLevels.MAX_GROUPS
	_total = _text(right, "")


## Un groupe : type d'ennemi, nombre et route suivie.
func _build_group(parent: Control, wave: Array, i: int) -> void:
	var row := _row(parent)
	_foe_choice(row, wave[i][0], func(kind: String) -> void: _set_group(i, 0, kind))
	_number(row, wave[i][1], 1, CustomLevels.MAX_COUNT, 1, func(v: float) -> void: _set_group(i, 1, int(v)))
	var n_lanes: int = _editor.level["lanes"].size()
	if n_lanes > 1:
		_choice(row, range(n_lanes).map(func(k): return "Route %d" % (k + 1)), wave[i][2],
				func(k: int) -> void: _set_group(i, 2, k))
	_button(row, "Retirer", _remove_group.bind(i), 80)


## Tous les ennemis du jeu : les troupes, puis les généraux et les boss.
func _foe_choice(parent: Control, chosen: String, action: Callable) -> void:
	var o := _choice(parent, [], -1, Callable())
	var rank := ""
	for kind: String in GameData.ENEMIES:
		var chief: String = GameData.ENEMIES[kind].get("chief", "")
		if chief != rank:
			rank = chief
			o.add_separator(RANKS[rank])
		o.add_item(GameData.ENEMIES[kind]["name"])
		o.set_item_metadata(-1, kind)
		if kind == chosen:
			o.select(o.item_count - 1)
	o.item_selected.connect(func(k: int) -> void: action.call(o.get_item_metadata(k)))
	o.custom_minimum_size = Vector2(270, 34)


func _choice(parent: Control, names: Array, selected: int, action: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	for n in names:
		o.add_item(n)
	o.select(selected)
	if action.is_valid():
		o.item_selected.connect(action)
	parent.add_child(o)
	return o


func _refresh_counts() -> void:
	var waves: Array = _editor.level["waves"]
	for w in _wave_buttons.size():
		var n := CustomLevels.foes_in(waves[w])
		_wave_buttons[w].text = "Vague %d  ·  %d ennemi%s" % [w + 1, n, "s" if n > 1 else ""]
	if _total:
		_total.text = "Total : %d ennemis sur %d possibles." % [CustomLevels.foes_in(waves[_wave]),
				CustomLevels.MAX_FOES]


func _edit(action: Callable) -> void:
	_editor.change(action, false)
	rebuild()


func _choose_wave(w: int) -> void:
	_wave = w
	rebuild()


func _fill() -> void:
	_edit(func() -> void: CustomLevels.fill_waves(_editor.level, _like - 1))


func _add_wave() -> void:
	_wave = _editor.level["waves"].size()
	_edit(func() -> void: _editor.level["waves"].append([["peasant", 8, 0]]))


func _copy_wave() -> void:
	_wave += 1
	_edit(func() -> void: _editor.level["waves"].insert(_wave, _editor.level["waves"][_wave - 1].duplicate(true)))


func _remove_wave() -> void:
	_edit(func() -> void: _editor.level["waves"].remove_at(_wave))


func _add_group() -> void:
	_edit(func() -> void: _editor.level["waves"][_wave].append(["soldier", 5, 0]))


func _remove_group(i: int) -> void:
	_edit(func() -> void: _editor.level["waves"][_wave].remove_at(i))


## Sans reconstruire la fenêtre : le champ en cours de saisie garde le curseur.
func _set_group(i: int, field: int, value: Variant) -> void:
	_editor.change(func() -> void: _editor.level["waves"][_wave][i][field] = value, false)
	_refresh_counts()


# --- Réglages -------------------------------------------------------------------------

func _build_settings(vb: VBoxContainer) -> void:
	var l: Dictionary = _editor.level
	_head(vb, "Réglages du niveau")
	for entry in [["author", "Votre nom", CustomLevels.TITLE_LENGTH, "Affiché aux joueurs qui reçoivent le niveau"],
			["story", "Récit", CustomLevels.STORY_LENGTH, "Quelques phrases affichées avant la bataille"]]:
		var row := _row(vb)
		_text(row, entry[1], 220)
		var field := LineEdit.new()
		field.max_length = entry[2]
		field.placeholder_text = entry[3]
		field.text = l[entry[0]]
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.text_changed.connect(_editor.set_text.bind(entry[0]))
		row.add_child(field)
	for entry in [["gold", "Or de départ", 5, ""], ["lives", "Vies du château", 1, ""],
			["hp", "Résistance des ennemis", 1, "%%   (campagne : de %d %% au niveau 1 à %d %% au niveau 100)" % [
					roundi(Levels.HP_SCALE[0] * 100.0), roundi(Levels.HP_SCALE[-1] * 100.0)]]]:
		var row := _row(vb)
		_text(row, entry[1], 220)
		var limits: Array = CustomLevels.LIMITS[entry[0]]
		_number(row, l[entry[0]], limits[0], limits[1], entry[2], func(v: float) -> void:
			_editor.change(func() -> void: l[entry[0]] = int(v), false))
		_text(row, entry[3])
	var tune := _row(vb)
	_text(tune, "Musique", 220)
	var names := ["Selon le paysage"]
	for i in Levels.count():
		names.append("%d. %s" % [i + 1, Levels.STORIES[i][0]])
	names.append("Musique de l'accueil")
	_choice(tune, names, l["music"], func(i: int) -> void:
		_editor.change(func() -> void: l["music"] = i, false)
		# On l'entend tout de suite.
		_hud._play_track(CustomLevels.music_of(l))).custom_minimum_size = Vector2(320, 34)
	var nature := CheckBox.new()
	nature.focus_mode = Control.FOCUS_NONE
	nature.text = "Ajouter automatiquement une forêt et un camp ennemi autour de la carte"
	nature.button_pressed = l["nature"]
	nature.toggled.connect(func(on: bool) -> void: _editor.change(func() -> void: l["nature"] = on))
	vb.add_child(nature)
	vb.add_child(HSeparator.new())
	_text(vb, "Tours que le joueur pourra construire :")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 24)
	vb.add_child(grid)
	for kind in GameData.TOWER_ORDER:
		var box := CheckBox.new()
		box.focus_mode = Control.FOCUS_NONE
		box.text = GameData.TOWERS[kind]["name"]
		box.button_pressed = l["towers"].has(kind)
		box.toggled.connect(_allow_tower.bind(kind))
		grid.add_child(box)


func _allow_tower(on: bool, kind: String) -> void:
	var kept := GameData.TOWER_ORDER.filter(func(k): return on if k == kind else _editor.level["towers"].has(k))
	_editor.change(func() -> void: _editor.level["towers"] = kept, false)
