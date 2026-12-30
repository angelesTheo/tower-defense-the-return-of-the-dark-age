## Interface pendant la partie. En haut : l'or, les vies et la vague à gauche, les chefs ennemis au
## milieu, la vitesse et la pause à droite. En bas : la fiche de la tour choisie, les tours à construire
## au milieu, et la prochaine vague. La carte tient entre les deux bandes (voir main.frame_camera) :
## aucune case n'est cachée.
extends Control

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")
const TowerText := preload("res://scripts/tower_text.gd")
const TowerButton := preload("res://scripts/tower_button.gd")
const ChiefBars := preload("res://scripts/chief_bars.gd")

const SCREEN := Vector2(1280, 720)

## Bas de la bande du haut, et haut de celle du bas.
const TOP := 36.0
const BOTTOM := 611.0

## Largeur des fiches de part et d'autre des tours.
const SIDE := 354.0
const EDGE_GAP := 4.0

var main

var gold_label: Label
var lives_label: Label
var wave_label: Label
var tower_buttons := {}
var bar: PanelContainer
var sheet: PanelContainer
var info_title: Label
var info_state: Label
var info_text: RichTextLabel
var upgrade_button: Button
var sell_button: Button
var target_button: Button
var wave_card: PanelContainer
var wave_foes: Label
var wave_hint: Label
var wave_button: Button
var speed_button: Button
var pause_button: Button

var _hud
## Vague annoncée en ce moment : son texte n'est refait que quand elle change.
var _announced := []
var _message: Label
var _message_time := 0.0

## Décompte affiché au-dessus de la carte dans les 5 dernières secondes avant une vague.
var _countdown: Label
var _countdown_shown := -1
var _chiefs: ChiefBars


func setup(main_node, hud) -> void:
	main = main_node
	_hud = hud
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_build_top()
	_build_towers()
	_build_sheet()
	_build_wave_card()
	_countdown = _title(46, UiSkin.GOLD, Rect2(0, 50, SCREEN.x, 70))
	_countdown.visible = false
	_message = _title(20, UiSkin.GOLD, Rect2(0, BOTTOM - 34, SCREEN.x, 30))
	_chiefs = ChiefBars.new()
	_chiefs.main = main
	_chiefs.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_chiefs)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	if _message_time > 0.0:
		_message_time -= real
		if _message_time <= 0.0:
			_message.text = ""
	if not visible:
		return
	_update_countdown()
	if not get_tree().paused:
		_chiefs.tick(real)
	info_state.text = "Bloquée !" if is_instance_valid(main.selected_tower) and main.selected_tower.is_blocked() else ""


## Message bref, juste au-dessus des tours.
func flash(text: String) -> void:
	_message.text = text
	_message_time = 2.5
	_message.move_to_front()


# --- Construction ----------------------------------------------------------------

func _plate(pad: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiSkin.frame("panel", Color(UiSkin.SLATE, 0.95), UiSkin.EDGE, pad))
	add_child(p)
	return p


## Grand texte posé sur la carte, qui laisse passer les clics.
func _title(px: int, tint: Color, place: Rect2) -> Label:
	var l: Label = _hud._label("", px, tint)
	l.add_theme_color_override("font_outline_color", UiSkin.OUTLINE)
	l.add_theme_constant_override("outline_size", 10 if px > 30 else 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = place.position
	l.size = place.size
	l.pivot_offset = place.size / 2.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _build_top() -> void:
	var purse := _plate(3.0)
	purse.position = Vector2(EDGE_GAP, 3)
	purse.custom_minimum_size = Vector2(0, TOP - 5)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	purse.add_child(row)
	gold_label = _hud._label("", 19, UiSkin.GOLD)
	lives_label = _hud._label("", 19, UiSkin.RED)
	wave_label = _hud._label("", 16)
	row.add_child(_gap(3))
	row.add_child(UiSkin.icon_rect("or", 22, UiSkin.GOLD))
	row.add_child(gold_label)
	row.add_child(_gap(6))
	row.add_child(UiSkin.icon_rect("vies", 18, UiSkin.RED))
	row.add_child(lives_label)
	row.add_child(_gap(6))
	row.add_child(UiSkin.icon_rect("vague", 18, UiSkin.SOFT))
	row.add_child(wave_label)
	row.add_child(_gap(5))
	var hold := HBoxContainer.new()
	hold.add_theme_constant_override("separation", int(EDGE_GAP))
	add_child(hold)
	speed_button = _hud._button("Vitesse x1", _hud._cycle_speed)
	pause_button = _hud._button("Pause", _hud._toggle_pause)
	pause_button.tooltip_text = "Pause, volume et réglages (Échap)"
	for b in [speed_button, pause_button]:
		b.custom_minimum_size = Vector2(114, TOP - 5)
		b.add_theme_font_size_override("font_size", 15)
		hold.add_child(b)
	hold.position = Vector2(SCREEN.x - 2 * (EDGE_GAP + 114), 3)


func _gap(width: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 0)
	return c


## Les tours à construire, en bas au milieu. Dans la campagne, celles à venir sont annoncées, verrouillées.
func _build_towers() -> void:
	bar = _plate(7.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	for i in GameData.TOWER_ORDER.size():
		var kind: String = GameData.TOWER_ORDER[i]
		var b: Button = TowerButton.new().setup(kind, i + 1,
				kind != "pikemen" and Skills.TOWER_UNLOCK[kind] == main.level["index"])
		b.pressed.connect(main.select_build.bind(kind))
		b.visible = main.tower_available(kind) or not main.level.has("towers")
		row.add_child(b)
		tower_buttons[kind] = b
	bar.size = Vector2(bar.get_combined_minimum_size().x, SCREEN.y - BOTTOM)
	bar.position = Vector2((SCREEN.x - bar.size.x) / 2.0, BOTTOM)


func _card(x: float) -> PanelContainer:
	var card := _plate(4.0)
	card.get_theme_stylebox("panel").content_margin_left = 9.0
	card.get_theme_stylebox("panel").content_margin_right = 9.0
	card.position = Vector2(x, BOTTOM)
	card.size = Vector2(SIDE, SCREEN.y - BOTTOM)
	return card


## Fiche de la tour choisie, à gauche : ce qu'elle fait, puis améliorer, changer de cible, vendre.
func _build_sheet() -> void:
	sheet = _card(EDGE_GAP)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	sheet.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	info_title = _hud._label("", 15, UiSkin.GOLD)
	info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info_title)
	info_state = _hud._label("", 14, UiSkin.RED)
	head.add_child(info_state)
	info_text = RichTextLabel.new()
	info_text.bbcode_enabled = true
	info_text.scroll_active = false
	info_text.fit_content = true
	info_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_text.add_theme_font_size_override("normal_font_size", 13)
	info_text.add_theme_color_override("default_color", UiSkin.TEXT)
	info_text.add_theme_constant_override("line_separation", -4)
	vb.add_child(info_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	vb.add_child(row)
	upgrade_button = _hud._button("Améliorer", main.upgrade_selected)
	target_button = _hud._button("", main.cycle_target)
	sell_button = _hud._button("Vendre", main.sell_selected)
	var icons := {upgrade_button: "ameliorer", target_button: "cible", sell_button: "vendre"}
	for b: Button in icons:
		UiSkin.style_button(b, false, 6.0, 3.0)
		UiSkin.set_icon(b, icons[b], 14)
		b.add_theme_constant_override("h_separation", 4)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 26)
		b.add_theme_font_size_override("font_size", 13)
		row.add_child(b)


## La prochaine vague, à droite : ses ennemis, un indice, et le bouton pour la lancer.
func _build_wave_card() -> void:
	wave_card = _card(SCREEN.x - EDGE_GAP - SIDE)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	wave_card.add_child(vb)
	wave_foes = _hud._label("", 13)
	wave_foes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wave_foes.add_theme_constant_override("line_spacing", -2)
	wave_foes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(wave_foes)
	wave_hint = _hud._label("", 12, UiSkin.GOLD)
	vb.add_child(wave_hint)
	wave_button = _hud._button("", main.start_next_wave)
	wave_button.custom_minimum_size = Vector2(0, 30)
	UiSkin.style_button(wave_button, true)
	wave_button.remove_theme_font_override("font")
	wave_button.add_theme_font_size_override("font_size", 15)
	vb.add_child(wave_button)


# --- Mise à jour -------------------------------------------------------------------

func refresh() -> void:
	gold_label.text = "%d" % main.gold
	lives_label.text = "%d" % main.lives
	wave_label.text = "Vague %d/%d" % [main.wave_index, main.total_waves()]
	if not main.level.has("custom"):
		wave_label.text = "Niveau %d  ·  %s" % [main.level["index"] + 1, wave_label.text]
	for kind in tower_buttons:
		# Prix et disponibilité suivent les compétences achetées et le mode admin.
		if main.tower_available(kind):
			var price: int = Skills.cost(kind)
			tower_buttons[kind].refresh(price, not main.game_over and main.gold >= price, main.build_kind == kind)
		else:
			tower_buttons[kind].lock(Skills.TOWER_UNLOCK[kind] + 1)
	_refresh_sheet()
	_refresh_wave()
	speed_button.text = "Vitesse x%d" % int(Engine.time_scale)
	var held: bool = get_tree().paused and not main.game_over and not _hud._menu_open()
	pause_button.text = "Reprendre" if held else "Pause"
	pause_button.icon = UiSkin.icon("lecture" if held else "pause")


func _refresh_sheet() -> void:
	var tw = main.selected_tower
	var picked := is_instance_valid(tw)
	sheet.visible = picked or main.build_kind != ""
	for b in [upgrade_button, sell_button]:
		b.visible = picked
	target_button.visible = picked and tw.can_target()
	if picked:
		info_title.text = "%s  ·  niveau %d/%d" % [tw.display_name(), tw.level + 1, tw.max_level() + 1]
		info_text.text = TowerText.stats(tw.stats(), Skills.stats(tw.kind, tw.level + 1) if tw.can_upgrade() else {})
		var price: int = tw.upgrade_cost()
		upgrade_button.text = "Améliorer · %d" % price if tw.can_upgrade() else "Niveau max"
		upgrade_button.tooltip_text = "Améliorer la tour pour %d or (touche U)" % price if tw.can_upgrade() else ""
		upgrade_button.disabled = not tw.can_upgrade() or main.gold < price
		if tw.can_target():
			var mode: String = GameData.TARGET_MODES[tw.target_mode]
			target_button.text = "Cible : %s" % mode
			target_button.tooltip_text = "Vise l'ennemi le plus %s à portée.\nCliquez pour changer (touche C)." % mode
		sell_button.text = "Vendre +%d" % tw.sell_value()
		sell_button.tooltip_text = "Vendre la tour pour %d or (touche Suppr)" % tw.sell_value()
	elif main.build_kind != "":
		var d: Dictionary = GameData.TOWERS[main.build_kind]
		info_title.text = d["name"]
		info_text.text = d["desc"] + "\n" + TowerText.stats(Skills.stats(main.build_kind, 0))


## Composition de la prochaine vague, et indice sur son ennemi le plus dangereux.
func _refresh_wave() -> void:
	wave_button.disabled = not main.can_start_wave()
	wave_button.text = "Vague %d/%d en cours…" % [main.wave_index, main.total_waves()] if main.wave_running \
			else "Lancer la vague %d (Espace)" % (main.wave_index + 1)
	if _announced == [main.level["index"], main.wave_index]:
		return
	_announced = [main.level["index"], main.wave_index]
	var foes: Dictionary = main.next_wave_foes()
	var parts: Array = []
	var hint := ""
	for kind in foes:
		var d: Dictionary = GameData.ENEMIES[kind]
		if d.has("chief"):
			parts.push_front(d["name"])
			hint = d["motto"] if hint == "" or d["chief"] == "boss" else hint
		else:
			parts.append(("%d %s" % [foes[kind], d["plural" if foes[kind] > 1 else "name"]]).replace(" ", TowerText.NBSP))
	wave_foes.text = "Vague %d : %s" % [main.wave_index + 1, "  ·  ".join(parts)] if not foes.is_empty() \
			else "C'est la dernière vague : tenez bon !"
	for h in GameData.Bestiary.WAVE_HINTS:
		if hint == "" and foes.has(h[0]):
			hint = "Indice : " + h[1]
	wave_hint.text = hint
	# Une très longue liste prend la place de l'indice, qui reste dans la bulle d'aide.
	var font: Font = UiSkin.body_font()
	var tall := font.get_multiline_string_size(wave_foes.text, HORIZONTAL_ALIGNMENT_LEFT, SIDE - 18.0, 13).y
	wave_hint.visible = hint != "" and tall < 2.5 * font.get_height(13)
	wave_card.tooltip_text = hint


func _update_countdown() -> void:
	var t: float = main.wave_countdown
	var waiting: bool = main.can_start_wave() and main.auto_waves_active()
	if waiting:
		wave_button.text = "Lancer la vague %d (Espace)  ·  %d s" % [main.wave_index + 1, ceili(t)]
	_countdown.visible = waiting and t <= 5.0
	if not _countdown.visible:
		_countdown_shown = -1
		return
	var n := ceili(t)
	if n == _countdown_shown:
		return
	_countdown_shown = n
	_countdown.text = "Vague %d dans %d…" % [main.wave_index + 1, n]
	# Petit battement à chaque seconde.
	_countdown.scale = Vector2.ONE * 1.25
	create_tween().tween_property(_countdown, "scale", Vector2.ONE, 0.25)


## Bandeau « Victoire ! » ou « Le château est tombé » juste avant l'écran de fin.
func show_end_banner(won: bool) -> void:
	_countdown.visible = false
	var l := _title(64 if won else 52, UiSkin.GOLD if won else UiSkin.RED, Rect2(0, 250, SCREEN.x, 100))
	l.text = "Victoire !" if won else "Le château est tombé…"
	l.modulate.a = 0.0
	l.scale = Vector2.ONE * 0.7
	var t := create_tween().set_parallel()
	t.tween_property(l, "modulate:a", 1.0, 0.5).set_delay(0.4)
	t.tween_property(l, "scale", Vector2.ONE, 0.6).set_delay(0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(1.1)
	t.chain().tween_callback(l.queue_free)
