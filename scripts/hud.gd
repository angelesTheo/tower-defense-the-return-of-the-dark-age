## Interface : panneau latéral (or, vies, vagues, construction, amélioration),
## écran titre et écrans de victoire / défaite.
extends CanvasLayer

const GameData := preload("res://scripts/game_data.gd")
const PANEL_X := 1040
const MUSIC_PATH := "res://assets/audio/ambiance.ogg"
const MUSIC_DB := -10.0

var main

var _gold_label: Label
var _lives_label: Label
var _wave_label: Label
var _tower_buttons := {}
var _info_title: Label
var _info_text: Label
var _upgrade_button: Button
var _sell_button: Button
var _msg_label: Label
var _wave_button: Button
var _speed_button: Button
var _pause_button: Button
var _music_button: Button
var _music: AudioStreamPlayer
var _music_on := true
var _end_overlay: Control
var _end_title: Label
var _end_text: Label
var _intro_overlay: Control
var _msg_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_panel()
	_end_overlay = _build_overlay()
	_intro_overlay = _build_intro()
	_start_music()
	main.state_changed.connect(refresh)
	if main.show_intro:
		_intro_overlay.visible = true
		get_tree().paused = true
	refresh()


func _process(delta: float) -> void:
	if _msg_timer > 0.0:
		_msg_timer -= delta / max(Engine.time_scale, 0.001)
		if _msg_timer <= 0.0:
			_msg_label.text = ""


func flash(text: String) -> void:
	_msg_label.text = text
	_msg_timer = 2.5


# --- Construction de l'interface ------------------------------------------

func _label(text: String, size := 16, color := Color(0.95, 0.9, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(PANEL_X, 0)
	panel.size = Vector2(1280 - PANEL_X, 720)
	panel.clip_contents = true
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.17, 0.12, 0.08)
	style.border_color = Color(0.45, 0.32, 0.18)
	style.border_width_left = 4
	style.content_margin_left = 14
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var title := _label("The Return of the\nDark Age", 20, Color(0.95, 0.75, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	vb.add_child(HSeparator.new())
	_gold_label = _label("", 18, Color(1.0, 0.85, 0.3))
	_lives_label = _label("", 18, Color(0.95, 0.45, 0.4))
	_wave_label = _label("", 18)
	vb.add_child(_gold_label)
	vb.add_child(_lives_label)
	vb.add_child(_wave_label)
	vb.add_child(HSeparator.new())

	vb.add_child(_label("Construire", 16, Color(0.95, 0.75, 0.35)))
	var i := 1
	for kind in GameData.TOWER_ORDER:
		var d: Dictionary = GameData.TOWERS[kind]
		var b := _button("%d. %s (%d or)" % [i, d["name"], d["cost"]], main.select_build.bind(kind))
		b.toggle_mode = true
		b.tooltip_text = d["desc"]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(b)
		_tower_buttons[kind] = b
		i += 1
	vb.add_child(HSeparator.new())

	_info_title = _label("", 16, Color(0.95, 0.75, 0.35))
	_info_text = _label("", 14)
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_text.custom_minimum_size = Vector2(200, 0)
	vb.add_child(_info_title)
	vb.add_child(_info_text)
	_upgrade_button = _button("Améliorer", main.upgrade_selected)
	_sell_button = _button("Vendre", main.sell_selected)
	vb.add_child(_upgrade_button)
	vb.add_child(_sell_button)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	_msg_label = _label("", 14, Color(1.0, 0.9, 0.6))
	_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_label.custom_minimum_size = Vector2(200, 40)
	vb.add_child(_msg_label)
	_wave_button = _button("", main.start_next_wave)
	_wave_button.custom_minimum_size = Vector2(0, 40)
	vb.add_child(_wave_button)
	var hb2 := HBoxContainer.new()
	_speed_button = _button("Vitesse x1", _cycle_speed)
	_pause_button = _button("Pause", _toggle_pause)
	_speed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb2.add_child(_speed_button)
	hb2.add_child(_pause_button)
	vb.add_child(hb2)
	_music_button = _button("Musique : oui (M)", toggle_music)
	vb.add_child(_music_button)
	vb.add_child(_label("Clic droit / Échap : annuler\nMaj+clic : poser plusieurs tours", 12, Color(0.7, 0.65, 0.55)))


func _overlay_base() -> Array:
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.7)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	center.add_child(vb)
	return [root, vb]


func _build_overlay() -> Control:
	var parts := _overlay_base()
	var vb: VBoxContainer = parts[1]
	_end_title = _label("", 48)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text = _label("", 18)
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_end_title)
	vb.add_child(_end_text)
	var b := _button("Rejouer", main.restart)
	b.custom_minimum_size = Vector2(220, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	return parts[0]


func _build_intro() -> Control:
	var parts := _overlay_base()
	var vb: VBoxContainer = parts[1]
	var t := _label("The Return of the Dark Age", 44, Color(0.95, 0.75, 0.35))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var txt := _label(
		"Les armées du Seigneur des Ténèbres marchent sur votre château.\n" +
		"Construisez des tours le long du chemin et tenez %d vagues.\n\n" % GameData.WAVES.size() +
		"Archers : rapides, longue portée.   Catapulte : dégâts de zone, perce l'armure.\n" +
		"Piquiers : courte portée, frappent tous les ennemis proches et les ralentissent.\n\n" +
		"Raccourcis : 1-2-3 construire, Espace vague suivante, U améliorer, Suppr vendre.", 17)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(txt)
	var b := _button("Jouer", _start_game)
	b.custom_minimum_size = Vector2(220, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	return parts[0]


# --- Musique -------------------------------------------------------------

## Boucle d'ambiance (composée par tools/compose_music.py). Elle continue
## pendant la pause et l'écran titre, et démarre en fondu.
func _start_music() -> void:
	_music = AudioStreamPlayer.new()
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var stream = load(MUSIC_PATH)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", MUSIC_DB, 2.5)


func toggle_music() -> void:
	_music_on = not _music_on
	_music.stream_paused = not _music_on
	_music_button.text = "Musique : %s (M)" % ("oui" if _music_on else "non")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_music()
		get_viewport().set_input_as_handled()


# --- Actions -------------------------------------------------------------

func _start_game() -> void:
	_intro_overlay.visible = false
	get_tree().paused = false


func _cycle_speed() -> void:
	if main.game_over:
		return
	var s := Engine.time_scale
	Engine.time_scale = 2.0 if s < 1.5 else (3.0 if s < 2.5 else 1.0)
	refresh()


func _toggle_pause() -> void:
	if main.game_over or _intro_overlay.visible:
		return
	get_tree().paused = not get_tree().paused
	refresh()


func show_end(won: bool) -> void:
	_end_overlay.visible = true
	if won:
		_end_title.text = "Victoire !"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		_end_text.text = "Le château tient bon. Les Ténèbres reculent… pour cette fois.\nVies restantes : %d / %d" % [main.lives, GameData.START_LIVES]
	else:
		_end_title.text = "Défaite"
		_end_title.add_theme_color_override("font_color", Color(0.9, 0.3, 0.25))
		_end_text.text = "Le château est tombé à la vague %d sur %d." % [main.wave_index, main.total_waves()]


func refresh() -> void:
	_gold_label.text = "Or : %d" % main.gold
	_lives_label.text = "Vies : %d" % main.lives
	_wave_label.text = "Vague : %d / %d" % [main.wave_index, main.total_waves()]
	for kind in _tower_buttons:
		var b: Button = _tower_buttons[kind]
		b.set_pressed_no_signal(main.build_kind == kind)
		b.disabled = main.game_over or main.gold < int(GameData.TOWERS[kind]["cost"])
	var tw = main.selected_tower
	if is_instance_valid(tw):
		var s: Dictionary = tw.stats()
		_info_title.text = "%s — niv. %d/%d" % [tw.display_name(), tw.level + 1, tw.max_level() + 1]
		_info_text.text = _stats_text(tw.kind, s)
		_upgrade_button.visible = true
		_sell_button.visible = true
		if tw.can_upgrade():
			_upgrade_button.text = "Améliorer — %d or (U)" % tw.upgrade_cost()
			_upgrade_button.disabled = main.gold < tw.upgrade_cost()
		else:
			_upgrade_button.text = "Niveau max"
			_upgrade_button.disabled = true
		_sell_button.text = "Vendre — +%d or (Suppr)" % tw.sell_value()
	elif main.build_kind != "":
		var d: Dictionary = GameData.TOWERS[main.build_kind]
		_info_title.text = d["name"]
		_info_text.text = d["desc"] + "\n" + _stats_text(main.build_kind, d["levels"][0]) + "\nCliquez sur une case libre."
		_upgrade_button.visible = false
		_sell_button.visible = false
	else:
		_info_title.text = ""
		_info_text.text = "Choisissez une tour à construire, ou cliquez sur une tour pour l'améliorer."
		_upgrade_button.visible = false
		_sell_button.visible = false
	if main.wave_running:
		_wave_button.text = "Vague %d en cours…" % main.wave_index
	elif main.wave_index >= main.total_waves():
		_wave_button.text = "Dernière vague"
	else:
		_wave_button.text = "Lancer la vague %d (Espace)" % (main.wave_index + 1)
	_wave_button.disabled = not main.can_start_wave()
	_speed_button.text = "Vitesse x%d" % int(Engine.time_scale)
	_pause_button.text = "Reprendre" if get_tree().paused and not main.game_over and not _intro_overlay.visible else "Pause"


func _stats_text(kind: String, s: Dictionary) -> String:
	var t := "Dégâts : %d   Portée : %d\nCadence : %.2f s" % [s["damage"], s["range"], s["rate"]]
	if s.has("splash"):
		t += "\nZone : %d" % s["splash"]
	if s.has("slow"):
		t += "\nRalentit à %d %%" % int(s["slow"] * 100)
	return t
