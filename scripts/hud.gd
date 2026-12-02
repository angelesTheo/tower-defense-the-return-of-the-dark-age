## Interface : panneau latéral (or, vies, vagues, construction, amélioration),
## page d'accueil, tutoriel, réglage du volume et écrans de victoire / défaite.
extends CanvasLayer

const GameData := preload("res://scripts/game_data.gd")
const PANEL_X := 1040
const Settings := preload("res://scripts/settings.gd")
const TutorialScript := preload("res://scripts/tutorial.gd")
const MUSIC_PATH := "res://assets/audio/ambiance.ogg"
## Volume de la musique au maximum du curseur.
const MUSIC_DB := -6.0
const GOLD := Color(0.95, 0.75, 0.35)

## Après « Rejouer », on relance directement la partie sans repasser par l'accueil.
static var skip_title := false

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
var _music: AudioStreamPlayer
var _volume := 0.7
var _muted := false
var _volume_sliders: Array = []
var _volume_labels: Array = []
var _tutorial
var _panel: PanelContainer
var _title_time := 0.0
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
	if main.show_intro and not skip_title:
		_intro_overlay.visible = true
		get_tree().paused = true
	skip_title = false
	refresh()


func _process(delta: float) -> void:
	# Sur la page d'accueil, la caméra balaie doucement la carte.
	_panel.visible = not _intro_overlay.visible
	if _intro_overlay.visible:
		_title_time += delta
		main.camera.h_offset = 1.55 + sin(_title_time * 0.25) * 0.9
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
	_panel = panel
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
	var vol := _volume_row(13)
	vol.tooltip_text = "M : couper ou remettre le son"
	vb.add_child(vol)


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
	var b := _button("Rejouer", _replay)
	b.custom_minimum_size = Vector2(220, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
	var menu := _button("Menu principal", main.restart)
	menu.custom_minimum_size = Vector2(220, 40)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(menu)
	return parts[0]


func _replay() -> void:
	skip_title = true
	main.restart()


## Page d'accueil : titre, histoire, boutons Jouer / Tutoriel / Quitter et volume.
## La carte reste visible derrière, la caméra la balaie lentement.
func _build_intro() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	# Voile dégradé : sombre à gauche pour le texte, plus léger vers la carte.
	var grad := Gradient.new()
	grad.set_color(0, Color(0.05, 0.03, 0.08, 0.93))
	grad.set_color(1, Color(0.05, 0.03, 0.08, 0.2))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.3, 0)
	gt.fill_to = Vector2(1, 0)
	var veil := TextureRect.new()
	veil.texture = gt
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(veil)

	var vb := VBoxContainer.new()
	vb.position = Vector2(90, 90)
	vb.custom_minimum_size = Vector2(520, 0)
	vb.add_theme_constant_override("separation", 14)
	root.add_child(vb)
	vb.add_child(_label("TOWER DEFENSE MÉDIÉVAL", 16, Color(0.75, 0.68, 0.85)))
	var t := _label("The Return of\nthe Dark Age", 60, GOLD)
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.02))
	t.add_theme_constant_override("outline_size", 10)
	vb.add_child(t)
	var story := _label(
		"Les armées du Seigneur des Ténèbres sortent de la forêt et marchent sur votre château. " +
		"Bâtissez vos défenses le long de la route et tenez %d vagues." % GameData.WAVES.size(), 18, Color(0.92, 0.88, 0.8))
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size = Vector2(480, 0)
	vb.add_child(story)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	vb.add_child(gap)
	for entry in [["Jouer", _start_game.bind(false), 54, 24], ["Tutoriel", _start_game.bind(true), 44, 19], ["Quitter", get_tree().quit.bind(0), 40, 17]]:
		var b := _button(entry[0], entry[1])
		b.custom_minimum_size = Vector2(300, entry[2])
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", entry[3])
		_style_menu_button(b, entry[0] == "Jouer")
		vb.add_child(b)
	var vol := _volume_row(17)
	vol.custom_minimum_size = Vector2(300, 0)
	vol.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(vol)
	var credits := _label("Modèles 3D : Kenney, KayKit (Kay Lousberg), Quaternius (CC0) · Musique originale", 12, Color(0.65, 0.6, 0.7))
	credits.position = Vector2(90, 684)
	root.add_child(credits)
	return root


## Boutons de l'accueil : fond sombre, liseré doré, plus clair au survol.
func _style_menu_button(b: Button, main_button: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color(0.16, 0.1, 0.06, 0.92), "hover": Color(0.3, 0.19, 0.08, 0.95), "pressed": Color(0.45, 0.3, 0.1, 1.0)}[state]
		if main_button and state == "normal":
			sb.bg_color = Color(0.4, 0.25, 0.07, 0.95)
		sb.border_color = GOLD if main_button or state != "normal" else Color(0.55, 0.42, 0.25)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.5))


# --- Musique -------------------------------------------------------------

## Boucle d'ambiance (composée par tools/compose_music.py). Elle continue
## pendant la pause et l'accueil, et démarre en fondu.
func _start_music() -> void:
	_volume = Settings.load_volume()
	_music = AudioStreamPlayer.new()
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	_sync_volume_widgets()
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var stream = load(MUSIC_PATH)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", _target_db(), 2.5)


func _target_db() -> float:
	var v := 0.0 if _muted else _volume
	return -80.0 if v <= 0.001 else MUSIC_DB + linear_to_db(v)


## Ligne « Musique » avec un curseur de volume (0 à 100 %).
func _volume_row(font: int) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.add_child(_label("Musique", font))
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(60, 20)
	slider.value_changed.connect(_on_volume_slider)
	hb.add_child(slider)
	var pct := _label("", font)
	pct.custom_minimum_size = Vector2(38, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(pct)
	_volume_sliders.append(slider)
	_volume_labels.append(pct)
	_sync_volume_widgets()
	return hb


func _on_volume_slider(value: float) -> void:
	set_music_volume(value / 100.0)


func set_music_volume(v: float) -> void:
	_volume = clampf(v, 0.0, 1.0)
	_muted = false
	Settings.save_volume(_volume)
	_apply_volume()


func _apply_volume() -> void:
	if _music:
		_music.volume_db = _target_db()
	_sync_volume_widgets()


func _sync_volume_widgets() -> void:
	for sl in _volume_sliders:
		sl.set_value_no_signal(round(_volume * 100.0))
	for l in _volume_labels:
		l.text = "muet" if _muted or _volume <= 0.001 else "%d %%" % int(round(_volume * 100.0))


## Touche M : coupe ou remet le son sans perdre le réglage.
func toggle_music() -> void:
	_muted = not _muted
	_apply_volume()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_music()
		get_viewport().set_input_as_handled()


# --- Actions -------------------------------------------------------------

func _start_game(tutorial := false) -> void:
	_intro_overlay.visible = false
	main.camera.h_offset = 1.55
	get_tree().paused = false
	if tutorial:
		_tutorial = TutorialScript.new()
		_tutorial.main = main
		add_child(_tutorial)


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
	if s.has("poison_time"):
		return "Poison : %d/s pendant %.1f s\nPortée : %d   Cadence : %.2f s\nZone : %d, ignore l'armure" % [s["damage"], s["poison_time"], s["range"], s["rate"], s["splash"]]
	var t := "Dégâts : %d   Portée : %d\nCadence : %.2f s" % [s["damage"], s["range"], s["rate"]]
	if s.has("splash"):
		t += "\nZone : %d" % s["splash"]
	if s.has("slow"):
		t += "\nRalentit à %d %%" % int(s["slow"] * 100)
	return t
