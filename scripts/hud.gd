## Interface : panneau latéral (or, vies, vagues, construction, amélioration),
## page d'accueil, tutoriel, réglage du volume et écrans de victoire / défaite.
extends CanvasLayer

const GameData := preload("res://scripts/game_data.gd")
const Levels := preload("res://scripts/levels.gd")
const PANEL_X := 1040
const Settings := preload("res://scripts/settings.gd")
const TutorialScript := preload("res://scripts/tutorial.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")
const Achievements := preload("res://scripts/achievements.gd")
const StarRow := preload("res://scripts/star_row.gd")
const Skills := preload("res://scripts/skills.gd")
const DefeatTips := preload("res://scripts/defeat_tips.gd")
const MUSIC_PATH := "res://assets/audio/ambiance.ogg"

## Volume de la musique au maximum du curseur.
const MUSIC_DB := -6.0
const GOLD := Color(0.95, 0.75, 0.35)

## Couleur de chaque chapitre (forêt, automne, cendre).
const CHAPTER_COLORS := [Color(0.55, 0.8, 0.45), Color(0.95, 0.6, 0.3), Color(0.75, 0.5, 0.9),
	Color(0.5, 0.78, 0.6), Color(0.65, 0.85, 1.0), Color(0.35, 0.75, 0.9), Color(0.95, 0.8, 0.45),
	Color(0.62, 0.66, 0.88), Color(1.0, 0.48, 0.3), Color(0.88, 0.38, 0.62)]

## Noms courts des tours, pour les boutons du panneau (deux par ligne).
const SHORT_NAMES := {"pikemen": "Piquiers", "archer": "Archers", "catapult": "Catapulte", "poison": "Alchimiste",
	"mage": "Mage", "bombard": "Bombarde", "trebuchet": "Trébuchet", "banner": "Étendard"}

## Chapitres affichés par page sur la carte de la campagne.
const CHAPTERS_PER_PAGE := 3

# --- Arbre de compétences ------------------------------------------------------

const TOWER_COLORS := {"pikemen": Color(0.45, 0.6, 0.95), "archer": Color(0.55, 0.8, 0.45),
		"catapult": Color(0.95, 0.65, 0.3), "poison": Color(0.7, 0.9, 0.35),
	"mage": Color(0.75, 0.55, 1.0), "bombard": Color(0.9, 0.45, 0.35), "trebuchet": Color(0.85, 0.75,
			0.5), "banner": Color(1.0, 0.85, 0.35)}

## Ce qu'affiche la scène au prochain chargement : "" (accueil), "brief" (récit du
## niveau), "play" (partie directe, après « Rejouer »), "map" (carte des niveaux),
## "tutorial" (premier niveau avec le tutoriel).
static var start_mode := ""

## Vitesse choisie par le joueur, reprise au niveau suivant (jusqu'à la fermeture du jeu).
static var chosen_speed := 1.0

var main

var _gold_label: Label
var _lives_label: Label
var _wave_label: Label
var _tower_buttons := {}
var _map_page := -1
var _info_title: Label
var _info_text: Label
var _upgrade_button: Button
var _sell_button: Button
var _target_button: Button
var _msg_label: Label
var _wave_button: Button
var _speed_button: Button
var _pause_button: Button
var _music: AudioStreamPlayer
var _volume := 0.7
var _muted := false
var _volume_sliders: Array = []
var _volume_labels: Array = []
var _sfx_volume := 0.8
var _sfx_sliders: Array = []
var _sfx_labels: Array = []
var _tutorial
var _panel: PanelContainer
var _title_time := 0.0
var _end_overlay: Control
var _end_title: Label
var _end_text: Label
var _intro_overlay: Control
var _map_overlay: Control
var _brief_overlay: Control
var _end_buttons: HBoxContainer
var _track := ""
var _fade: Tween
var _msg_timer := 0.0

## Décompte affiché au-dessus de la carte dans les 5 dernières secondes avant une vague.
var _countdown: Label
var _countdown_shown := -1

## Bandeau « Prochaine vague » en bas de la carte.
var _preview: PanelContainer
var _preview_foes: Label
var _preview_tip: Label

## Bandeau « Succès obtenu » et sa file d'attente.
var _ach_banner: PanelContainer
var _ach_title: Label
var _ach_queue: Array = []
var _ach_timer := 0.0
var _ach_overlay: Control
var _end_stars: CenterContainer
var _skills_overlay: Control
var _skills_tab := "pikemen"
var _admin_overlay: Control
var _pause_overlay: Control
var _new_tower_overlay: Control
var _pause_info: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Chaque écran ajouté à l'interface reçoit les cadres du pack Kenney.
	child_entered_tree.connect(func(n: Node) -> void:
		if n is Control:
			n.theme = UiSkin.theme())
	_build_panel()
	_build_countdown()
	_build_wave_preview()
	_build_achievement_banner()
	_end_overlay = _build_overlay()
	_pause_overlay = _build_pause()
	_intro_overlay = _build_intro()
	_brief_overlay = _build_brief()
	_map_overlay = _menu_root()
	_start_music()
	main.state_changed.connect(refresh)
	var mode := start_mode
	start_mode = ""
	if not main.show_intro:
		_play_track(main.level["music"])
	elif mode == "brief":
		_show_brief()
	elif mode == "map":
		_show_map()
	elif mode == "play":
		_play_track(main.level["music"])
		Engine.time_scale = chosen_speed
	elif mode == "tutorial":
		_start_game(true)
	else:
		_intro_overlay.visible = true
		get_tree().paused = true
		_play_track(MUSIC_PATH)
	refresh()


func _process(delta: float) -> void:
	# Sur la page d'accueil, la caméra balaie doucement la carte.
	_panel.visible = not _menu_open()
	_preview.visible = _panel.visible and not main.game_over and main.wave_index < main.total_waves()
	if _menu_open():
		_title_time += delta
		main.camera.h_offset = 1.55 + sin(_title_time * 0.25) * 0.9
	_update_countdown()
	_update_achievement_banner(delta)
	if _msg_timer > 0.0:
		_msg_timer -= delta / max(Engine.time_scale, 0.001)
		if _msg_timer <= 0.0:
			_msg_label.text = ""


func _build_countdown() -> void:
	_countdown = _label("", 46, GOLD)
	_countdown.add_theme_color_override("font_outline_color", Color(0.2, 0.08, 0.02))
	_countdown.add_theme_constant_override("outline_size", 10)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.position = Vector2(0, 40)
	_countdown.size = Vector2(PANEL_X, 70)
	_countdown.pivot_offset = Vector2(PANEL_X / 2.0, 35)
	_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown.visible = false
	add_child(_countdown)


## Bandeau en bas de la carte, sur la forêt : il ne cache aucune case constructible et
## laisse passer les clics.
func _build_wave_preview() -> void:
	_preview = PanelContainer.new()
	var style := UiSkin.frame("011", Color(0.13, 0.09, 0.05, 0.9), UiSkin.EDGE, 8.0)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	_preview.add_theme_stylebox_override("panel", style)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.add_child(vb)
	_preview_foes = _label("", 17)
	_preview_tip = _label("", 14, GOLD)
	for l in [_preview_foes, _preview_tip]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)


## Composition de la prochaine vague, et indice sur son ennemi le plus dangereux.
func _refresh_wave_preview() -> void:
	var foes: Dictionary = main.next_wave_foes()
	if foes.is_empty():
		return
	var parts: Array = []
	for kind in foes:
		var n: int = foes[kind]
		parts.append("%d %s" % [n, GameData.ENEMY_PLURALS[kind] if n > 1 else GameData.ENEMIES[kind]["name"]])
	_preview_foes.text = "Prochaine vague (%d/%d) :  %s" % [main.wave_index + 1, main.total_waves(), "  ·  ".join(parts)]
	_preview_tip.visible = false
	for hint in GameData.WAVE_HINTS:
		if foes.has(hint[0]):
			_preview_tip.text = "Indice : " + hint[1]
			_preview_tip.visible = true
			break
	# Centré sur la carte, posé sur le bas de l'écran quelle que soit la longueur du texte.
	var wanted := _preview.get_combined_minimum_size()
	_preview.size = wanted
	_preview.position = Vector2((PANEL_X - wanted.x) / 2.0, 716.0 - wanted.y)


## Bandeau « Victoire ! » ou « Le château est tombé » juste avant l'écran de fin.
func show_end_banner(won: bool) -> void:
	_countdown.visible = false
	var l := _label("Victoire !" if won else "Le château est tombé…", 64 if won else 52,
		GOLD if won else Color(0.9, 0.35, 0.3))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.06, 0.02))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 250)
	l.size = Vector2(PANEL_X, 100)
	l.pivot_offset = Vector2(PANEL_X / 2.0, 50)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	l.scale = Vector2.ONE * 0.7
	add_child(l)
	var t := create_tween().set_parallel()
	t.tween_property(l, "modulate:a", 1.0, 0.5).set_delay(0.4)
	t.tween_property(l, "scale", Vector2.ONE, 0.6).set_delay(0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(1.1)
	t.chain().tween_callback(l.queue_free)


# --- Succès ---------------------------------------------------------------

func _build_achievement_banner() -> void:
	_ach_banner = PanelContainer.new()
	_ach_banner.add_theme_stylebox_override("panel", UiSkin.frame("027", Color(0.13, 0.09, 0.05, 0.96), GOLD, 14.0))
	_ach_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_banner.visible = false
	add_child(_ach_banner)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	_ach_banner.add_child(vb)
	var head := _label("Succès obtenu", 14, Color(0.85, 0.8, 0.7))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head)
	_ach_title = _label("", 24, GOLD)
	_ach_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_ach_title)


func show_achievement(a: Array) -> void:
	_ach_queue.append(a)


## Un succès à la fois, 3 secondes chacun, en haut de l'écran (y compris en pause).
func _update_achievement_banner(delta: float) -> void:
	if _ach_timer > 0.0:
		_ach_timer -= delta / maxf(Engine.time_scale, 0.001)
		if _ach_timer <= 0.0:
			_ach_banner.visible = false
		return
	if _ach_queue.is_empty():
		return
	var a: Array = _ach_queue.pop_front()
	_ach_title.text = a[1]
	_ach_banner.reset_size()
	var w := maxf(_ach_banner.get_combined_minimum_size().x, 320.0)
	_ach_banner.size = Vector2(w, 0)
	_ach_banner.position = Vector2((get_viewport().get_visible_rect().size.x - w) / 2.0, 22)
	move_child(_ach_banner, -1)
	_ach_banner.visible = true
	_ach_timer = 3.0


## Écran des succès : liste en deux colonnes, obtenus en or, les autres avec leur avancement.
func _show_achievements() -> void:
	if _ach_overlay:
		_ach_overlay.queue_free()
	_ach_overlay = _menu_root(0.97)
	var vb := VBoxContainer.new()
	vb.position = Vector2(60, 30)
	vb.custom_minimum_size = Vector2(1160, 0)
	vb.add_theme_constant_override("separation", 12)
	_ach_overlay.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var t := _label("Succès", 34, GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(_label("Obtenus : %d / %d" % [Achievements.unlocked_count(), Achievements.LIST.size()], 17,
			Color(0.85, 0.8, 0.7)))
	head.add_child(StarRow.new().setup(1, 1, 18))
	head.add_child(_label("%d / %d" % [Achievements.total_stars(), Levels.count() * Achievements.MAX_STARS], 17,
			Color(0.85, 0.8, 0.7)))
	vb.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1160, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for a in Achievements.LIST:
		var got := Achievements.is_unlocked(a[0])
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(566, 0)
		var bg := Color(0.24, 0.16, 0.06, 0.96) if got else Color(0.12, 0.1, 0.1, 0.9)
		var sb := UiSkin.frame("015", bg, GOLD if got else Color(0.4, 0.33, 0.26), 4.0)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", sb)
		grid.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(_label(a[1], 18, Color(1.0, 0.86, 0.45) if got else Color(0.85, 0.8, 0.75)))
		col.add_child(_label(a[2], 14, Color(0.85, 0.8, 0.72) if got else Color(0.6, 0.57, 0.55)))
		var p := Achievements.progress(a)
		var state := _label("Obtenu" if got else "%d / %d" % [p[0], p[1]], 15, GOLD if got else Color(0.6, 0.57, 0.55))
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(state)
	var back := _button("Retour", _close_achievements)
	back.custom_minimum_size = Vector2(200, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_style_menu_button(back, false)
	vb.add_child(back)
	_ach_overlay.visible = true


func _close_achievements() -> void:
	_ach_overlay.visible = false


## Arbre de compétences : un onglet par tour, compétences rangées par palier (prix en
## étoiles). Un clic achète la compétence si les étoiles et les prérequis le permettent.
func _show_skills() -> void:
	if _skills_overlay:
		_skills_overlay.queue_free()
	Skills.fit_to_stars()
	_skills_overlay = _menu_root(0.97)
	var vb := VBoxContainer.new()
	vb.position = Vector2(60, 26)
	vb.custom_minimum_size = Vector2(1160, 0)
	vb.add_theme_constant_override("separation", 12)
	_skills_overlay.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var t := _label("Compétences", 34, GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(StarRow.new().setup(1, 1, 20))
	head.add_child(_label("%d étoiles disponibles" % Skills.stars_left(), 18, Color(1.0, 0.9, 0.6)))
	var reset := _button("Réinitialiser", func() -> void:
		Skills.reset()
		_show_skills())
	reset.custom_minimum_size = Vector2(150, 34)
	reset.tooltip_text = "Rend toutes les étoiles dépensées, gratuitement."
	_style_menu_button(reset, false)
	head.add_child(reset)
	vb.add_child(head)
	# Onglets : une tour par onglet ; les tours pas encore rencontrées sont verrouillées.
	var tabs := GridContainer.new()
	tabs.columns = 4
	tabs.add_theme_constant_override("h_separation", 10)
	tabs.add_theme_constant_override("v_separation", 6)
	vb.add_child(tabs)
	for kind in GameData.TOWER_ORDER:
		var known := Skills.tower_known(kind)
		var label: String = GameData.TOWERS[kind]["name"]
		if not known:
			label = "%s (niveau %d)" % [label, Skills.TOWER_UNLOCK[kind] + 1]
		var b := _button(label, func() -> void:
			_skills_tab = kind
			_show_skills())
		b.custom_minimum_size = Vector2(278, 40)
		b.disabled = not known
		_style_menu_button(b, kind == _skills_tab)
		tabs.add_child(b)
	if not Skills.tower_known(_skills_tab):
		_skills_tab = "pikemen"
	vb.add_child(_label(GameData.TOWERS[_skills_tab]["desc"], 15, Color(0.85, 0.8, 0.72)))
	for tier in [1, 2, 3, 4]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var tl := _label("Palier %d" % tier, 14, Color(0.7, 0.65, 0.6))
		tl.custom_minimum_size = Vector2(70, 0)
		tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tl)
		for s in Skills.LIST:
			if s[1] == _skills_tab and int(s[4]) == tier:
				row.add_child(_skill_card(s))
		vb.add_child(row)
	var back := _button("Retour", func() -> void:
		_skills_overlay.visible = false
		refresh())
	back.custom_minimum_size = Vector2(200, 40)
	_style_menu_button(back, false)
	vb.add_child(back)
	_skills_overlay.visible = true


func _skill_card(s: Array) -> Control:
	var got := Skills.owned(s[0])
	var ok := Skills.can_buy(s)
	var reqs := Skills.requirements_met(s)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(266, 100)
	var bg := Color(0.11, 0.1, 0.1, 0.92)
	if got:
		bg = Color(0.3, 0.2, 0.06, 0.98)
	elif ok:
		bg = Color(0.2, 0.14, 0.08, 0.96)
	var edge: Color = GOLD if got else (TOWER_COLORS[s[1]] if ok else Color(0.35, 0.3, 0.26))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb := UiSkin.frame("015", bg.lightened(0.12) if state == "hover" and ok else bg, edge, 4.0)
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(func() -> void:
		if Skills.buy(s[0]):
			_show_skills())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	b.add_child(vb)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top)
	var title_label := _label(s[2], 17, Color(1.0, 0.86,
			0.45) if got else (Color(1.0, 0.95, 0.85) if reqs else Color(0.6, 0.57, 0.55)))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(title_label)
	var price := StarRow.new().setup(int(s[4]) if not got else int(s[4]), int(s[4]), 13)
	top.add_child(price)
	var desc := _label(s[3], 13, Color(0.85, 0.8, 0.72) if reqs or got else Color(0.55, 0.52, 0.5))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(244, 0)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(desc)
	var state := "Acquise" if got else ""
	if not got and not reqs:
		var names := []
		for r in s[5]:
			names.append(Skills.get_skill(r)[2])
		state = "Requiert : " + ", ".join(names)
	elif not got and not ok:
		state = "Pas assez d'étoiles"
	if state != "":
		var st := _label(state, 12, GOLD if got else Color(0.75, 0.55, 0.45))
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(st)
	return b


# --- Mode admin -----------------------------------------------------------------

## Mode admin : mot de passe 12345. Ouvre tous les niveaux et toutes les tours, donne
## 99 étoiles de plus pour l'arbre ; en partie, G = +1000 or et V = victoire immédiate.
func _show_admin() -> void:
	if _admin_overlay:
		_admin_overlay.queue_free()
	_admin_overlay = _menu_root(0.85)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_admin_overlay.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _card_style(GOLD))
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(420, 0)
	card.add_child(vb)
	vb.add_child(_label("Mode admin", 30, GOLD))
	var info := _label("", 15)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(400, 0)
	vb.add_child(info)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	if Achievements.is_admin():
		info.text = ("Le mode admin est actif : tous les niveaux et toutes les tours sont ouverts, "
				+ "99 étoiles de plus pour les compétences.\nEn partie : G = +1000 or, V = victoire immédiate.\n"
				+ "Les victoires, étoiles et succès ne sont pas enregistrés.")
		var off := _button("Désactiver", func() -> void:
			Achievements.set_admin(false)
			Skills.clear_cache()
			Skills.fit_to_stars()
			_admin_overlay.visible = false
			refresh())
		off.custom_minimum_size = Vector2(160, 40)
		_style_menu_button(off, true)
		hb.add_child(off)
	else:
		info.text = "Mot de passe :"
		var pw := LineEdit.new()
		pw.secret = true
		pw.custom_minimum_size = Vector2(400, 38)
		vb.add_child(pw)
		var err := _label("", 14, Color(1.0, 0.45, 0.35))
		vb.add_child(err)
		var check := func(_t = "") -> void:
			if pw.text == Achievements.ADMIN_PASSWORD:
				Achievements.set_admin(true)
				Skills.clear_cache()
				_admin_overlay.visible = false
				refresh()
			else:
				err.text = "Mot de passe incorrect."
		pw.text_submitted.connect(check)
		var ok := _button("Valider", check)
		ok.custom_minimum_size = Vector2(160, 40)
		_style_menu_button(ok, true)
		hb.add_child(ok)
		pw.call_deferred("grab_focus")
	var close := _button("Fermer", func() -> void: _admin_overlay.visible = false)
	close.custom_minimum_size = Vector2(160, 40)
	_style_menu_button(close, false)
	hb.add_child(close)
	vb.add_child(hb)
	_admin_overlay.visible = true


func _update_countdown() -> void:
	var t: float = main.wave_countdown
	var shown: bool = not _menu_open() and not main.game_over and not main.wave_running \
		and main.can_start_wave() and main.auto_waves_active() and t <= 5.0
	_countdown.visible = shown
	if _wave_button and not main.wave_running and main.can_start_wave():
		var label := "Lancer la vague %d (Espace)" % (main.wave_index + 1)
		if main.auto_waves_active():
			label += " · %d s" % ceili(t)
		_wave_button.text = label
	if not shown:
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


func flash(text: String) -> void:
	_msg_label.text = text
	_msg_timer = 2.5


# --- Construction de l'interface ------------------------------------------

func _label(text: String, size := 16, color := Color(0.95, 0.9, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	# Les grands titres prennent la police gothique du jeu.
	if size >= 20 and UiSkin.title_font():
		l.add_theme_font_override("font", UiSkin.title_font())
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
	var style := UiSkin.frame("011", Color(0.17, 0.12, 0.08), Color(0.62, 0.46, 0.26), 10.0)
	style.content_margin_left = 14
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	# Pas de titre du jeu ici : avec les 8 tours et la fiche d'une tour, chaque ligne
	# compte pour que le panneau tienne dans l'écran (voir tests/skills_test.gd).
	var purse := HBoxContainer.new()
	vb.add_child(purse)
	_gold_label = _label("", 18, Color(1.0, 0.85, 0.3))
	_gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lives_label = _label("", 18, Color(0.95, 0.45, 0.4))
	_wave_label = _label("", 18)
	purse.add_child(_gold_label)
	purse.add_child(_lives_label)
	vb.add_child(_wave_label)
	vb.add_child(HSeparator.new())

	var new_here := false
	for k in Skills.TOWER_INTRO:
		new_here = new_here or Skills.TOWER_UNLOCK[k] == main.level["index"]
	vb.add_child(_label("Construire  ·  nouvelle tour !" if new_here else "Construire", 16, Color(0.95, 0.75, 0.35)))
	# Deux boutons par ligne : le panneau garde sa hauteur avec les 8 tours.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	var i := 1
	for kind in GameData.TOWER_ORDER:
		var d: Dictionary = GameData.TOWERS[kind]
		var b := _button(_tower_button_text(kind), main.select_build.bind(kind))
		b.custom_minimum_size = Vector2(104, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		# La tour qui arrive dans ce niveau est signalée dans le panneau.
		if Skills.TOWER_UNLOCK[kind] == main.level["index"] and kind != "pikemen":
			UiSkin.style_button(b, "011", true)
			# Cadre doré, mais même police que les autres boutons du panneau.
			b.remove_theme_font_override("font")
			b.tooltip_text = "Nouvelle tour ! " + d["desc"]
		# Les tours pas encore débloquées dans la campagne n'apparaissent pas.
		b.visible = main.tower_available(kind)
		b.toggle_mode = true
		if b.tooltip_text == "":
			b.tooltip_text = d["desc"]
		b.tooltip_text = "%s (touche %d)\n%s" % [d["name"], i, b.tooltip_text]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(b)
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
	# Vente et cible sur la même ligne : le panneau n'a plus de hauteur à perdre.
	var row := HBoxContainer.new()
	vb.add_child(row)
	_target_button = _button("", main.cycle_target)
	for b in [_target_button, _sell_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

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
	for sfx in ([false, true] if main.sfx.has_sounds() else [false]):
		var vol := _volume_row(13, sfx)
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
	# Les écrans de fin s'affichent dans un cadre doré du pack.
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiSkin.frame("027", Color(0.11, 0.08, 0.07, 0.95), GOLD, 28.0))
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)
	return [root, vb]


func _build_overlay() -> Control:
	var parts := _overlay_base()
	var vb: VBoxContainer = parts[1]
	_end_title = _label("", 48)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text = _label("", 18)
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_end_title)
	_end_stars = CenterContainer.new()
	vb.add_child(_end_stars)
	vb.add_child(_end_text)
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_text.custom_minimum_size = Vector2(720, 0)
	_end_buttons = HBoxContainer.new()
	_end_buttons.add_theme_constant_override("separation", 12)
	_end_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_end_buttons)
	return parts[0]


## Menu pause : bien visible, avec retour à la carte ou au menu principal.
func _build_pause() -> Control:
	var parts := _overlay_base()
	var vb: VBoxContainer = parts[1]
	vb.custom_minimum_size = Vector2(380, 0)
	var t := _label("Pause", 52, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	_pause_info = _label("", 16, Color(0.85, 0.8, 0.72))
	_pause_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_pause_info)
	var entries := [["Reprendre", _toggle_pause, true], ["Recommencer le niveau", _replay, false],
		["Carte des niveaux", _goto_map, false], ["Menu principal", _goto_home, false]]
	for e in entries:
		var b := _button(e[0], e[1])
		b.custom_minimum_size = Vector2(340, 48 if e[2] else 42)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 22 if e[2] else 17)
		_style_menu_button(b, e[2])
		vb.add_child(b)
	for sfx in ([false, true] if main.sfx.has_sounds() else [false]):
		var vol := _volume_row(16, sfx)
		vol.custom_minimum_size = Vector2(340, 0)
		vol.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(vol)
	var hint := _label("Échap : reprendre", 13, Color(0.6, 0.57, 0.6))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)
	return parts[0]


## À l'arrivée d'une nouvelle tour, une fiche l'explique avant la première vague.
func _show_new_tower() -> bool:
	var kind := ""
	for k in Skills.TOWER_INTRO:
		if Skills.TOWER_UNLOCK[k] == main.level["index"]:
			kind = k
	if kind == "" or main.wave_index > 0:
		return false
	var d: Dictionary = GameData.TOWERS[kind]
	var parts := _overlay_base()
	_new_tower_overlay = parts[0]
	var vb: VBoxContainer = parts[1]
	vb.custom_minimum_size = Vector2(560, 0)
	var t := _label("Nouvelle tour : %s" % d["name"], 40, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var why: String = Skills.TOWER_INTRO[kind].split(". ", true, 1)[1]
	var how := "Touche %d ou bouton « %s » du panneau. " % [GameData.TOWER_ORDER.find(kind) + 1, d["name"]] \
			+ "Ses compétences sont maintenant dans l'écran Compétences."
	for txt in [why, d["desc"], how]:
		var l := _label(txt, 18 if txt == why else 16, Color(0.95, 0.91, 0.84) if txt == why else Color(0.8, 0.76, 0.7))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(560, 0)
		vb.add_child(l)
	var ok := _button("Compris !", func() -> void:
		_new_tower_overlay.queue_free()
		_new_tower_overlay = null
		get_tree().paused = false
		refresh())
	ok.custom_minimum_size = Vector2(240, 48)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.add_theme_font_size_override("font_size", 22)
	_style_menu_button(ok, true)
	vb.add_child(ok)
	_new_tower_overlay.visible = true
	get_tree().paused = true
	return true


func _goto_home() -> void:
	start_mode = ""
	main.restart()


func _replay() -> void:
	start_mode = "play"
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
	vb.position = Vector2(90, 50)
	vb.custom_minimum_size = Vector2(520, 0)
	vb.add_theme_constant_override("separation", 10)
	root.add_child(vb)
	vb.add_child(_label("TOWER DEFENSE MÉDIÉVAL", 16, Color(0.75, 0.68, 0.85)))
	var t := _label("The Return of\nthe Dark Age", 60, GOLD)
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.02))
	t.add_theme_constant_override("outline_size", 10)
	vb.add_child(t)
	var story := _label(
		"Les armées du Seigneur des Ténèbres sortent de la forêt et marchent sur votre château. "
				+ "Dix chapitres, cent batailles : menez la reconquête, de la Forêt de Brumeval "
				+ "jusqu'à la Citadelle des Ténèbres.",
		18, Color(0.92, 0.88, 0.8))
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size = Vector2(480, 0)
	vb.add_child(story)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	vb.add_child(gap)
	var entries := [["Jouer", _show_map, 54, 24], ["Tutoriel", _start_tutorial, 44, 19],
			["Succès", _show_achievements, 40, 17]]
	# Dans un navigateur, quitter ne ferait rien : on ferme simplement l'onglet.
	if not OS.has_feature("web"):
		entries.append(["Quitter", get_tree().quit.bind(0), 40, 17])
	for entry in entries:
		var b := _button(entry[0], entry[1])
		b.custom_minimum_size = Vector2(300, entry[2])
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.add_theme_font_size_override("font_size", entry[3])
		_style_menu_button(b, entry[0] == "Jouer")
		vb.add_child(b)
	for sfx in ([false, true] if main.sfx.has_sounds() else [false]):
		var vol := _volume_row(17, sfx)
		vol.custom_minimum_size = Vector2(300, 0)
		vol.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		vb.add_child(vol)
	var credits := _label("Modèles 3D et cadres : Kenney, KayKit (Kay Lousberg), Quaternius (CC0) · "
			+ "Polices : Pirata One, Alegreya (OFL) · Sons : Sonniss GDC · Musique originale", 12, Color(0.65, 0.6, 0.7))
	credits.position = Vector2(90, 684)
	root.add_child(credits)
	# Accès discret au mode admin, en bas à droite (pour tester les niveaux).
	var admin := _button("Admin", _show_admin)
	admin.custom_minimum_size = Vector2(90, 28)
	admin.add_theme_font_size_override("font_size", 13)
	_style_menu_button(admin, false)
	admin.position = Vector2(1280 - 90 - 24, 720 - 28 - 16)
	root.add_child(admin)
	return root


## Boutons de l'accueil : fond sombre, liseré doré, plus clair au survol.
func _style_menu_button(b: Button, main_button: bool) -> void:
	UiSkin.style_button(b, "011" if main_button else "009", main_button)


# --- Musique -------------------------------------------------------------

## Boucle d'ambiance (composée par tools/compose_music.py). Elle continue
## pendant la pause et l'accueil, et démarre en fondu.
func _start_music() -> void:
	_volume = Settings.load_volume()
	_muted = Settings.load_muted()
	_sfx_volume = Settings.load_sfx()
	_music = AudioStreamPlayer.new()
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	_apply_volume()


## Joue une boucle en fondu : ambiance.ogg sur l'accueil et la carte,
## la musique propre au niveau pendant le récit et la partie.
func _play_track(path: String) -> void:
	if not ResourceLoader.exists(path):
		path = MUSIC_PATH
	if path == _track or not ResourceLoader.exists(path):
		return
	_track = path
	var stream = load(path)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_music.stream = stream
	_music.volume_db = minf(-40.0, _target_db())
	_music.play()
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", _target_db(), 2.0)


func _target_db() -> float:
	var v := 0.0 if _muted else _volume
	return -80.0 if v <= 0.001 else MUSIC_DB + linear_to_db(v)


## Ligne « Musique » (ou « Effets ») avec un curseur de volume (0 à 100 %).
func _volume_row(font: int, sfx := false) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var name_label := _label("Effets" if sfx else "Musique", font)
	name_label.custom_minimum_size = Vector2(84 if font > 14 else 62, 0)
	hb.add_child(name_label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(60, 20)
	slider.value_changed.connect(_on_sfx_slider if sfx else _on_volume_slider)
	hb.add_child(slider)
	var pct := _label("", font)
	pct.custom_minimum_size = Vector2(38, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(pct)
	(_sfx_sliders if sfx else _volume_sliders).append(slider)
	(_sfx_labels if sfx else _volume_labels).append(pct)
	_sync_volume_widgets()
	return hb


func _on_volume_slider(value: float) -> void:
	set_music_volume(value / 100.0)


func set_music_volume(v: float) -> void:
	_volume = clampf(v, 0.0, 1.0)
	_set_muted(false)
	Settings.save_volume(_volume)
	_apply_volume()


func _on_sfx_slider(value: float) -> void:
	_sfx_volume = clampf(value / 100.0, 0.0, 1.0)
	_set_muted(false)
	Settings.save_sfx(_sfx_volume)
	_apply_volume()
	# Petit tir d'essai pour entendre le réglage.
	main.sfx.play("arc", 0.0)


func _apply_volume() -> void:
	if _music:
		_music.volume_db = _target_db()
	if main and main.sfx:
		main.sfx.volume = _sfx_volume
		main.sfx.muted = _muted
	_sync_volume_widgets()


func _sync_volume_widgets() -> void:
	for sl in _volume_sliders:
		sl.set_value_no_signal(round(_volume * 100.0))
	for l in _volume_labels:
		l.text = "muet" if _muted or _volume <= 0.001 else "%d %%" % int(round(_volume * 100.0))
	for sl in _sfx_sliders:
		sl.set_value_no_signal(round(_sfx_volume * 100.0))
	for l in _sfx_labels:
		l.text = "muet" if _muted or _sfx_volume <= 0.001 else "%d %%" % int(round(_sfx_volume * 100.0))


## Touche M : coupe ou remet le son sans perdre le réglage.
func toggle_music() -> void:
	_set_muted(not _muted)
	_apply_volume()


## La coupure du son est enregistrée : elle reste d'un niveau à l'autre.
func _set_muted(on: bool) -> void:
	if on != _muted:
		_muted = on
		Settings.save_muted(on)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_M:
		toggle_music()
		get_viewport().set_input_as_handled()
	elif event.keycode in [KEY_ESCAPE, KEY_P]:
		# Échap annule d'abord une construction ou une sélection en cours,
		# sinon ouvre (ou ferme) le menu pause.
		if event.keycode == KEY_ESCAPE and not get_tree().paused \
				and (main.build_kind != "" or main.selected_tower != null):
			return
		if main.game_over or _menu_open() or _end_overlay.visible:
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()


# --- Actions -------------------------------------------------------------

## Le tutoriel se joue toujours sur le premier niveau.
func _start_tutorial() -> void:
	if main.level["index"] != 0:
		Levels.current = 0
		start_mode = "tutorial"
		main.restart()
		return
	_start_game(true)


func _start_game(tutorial := false) -> void:
	_intro_overlay.visible = false
	_brief_overlay.visible = false
	_map_overlay.visible = false
	_play_track(main.level["music"])
	main.camera.h_offset = 1.55
	get_tree().paused = false
	if not tutorial:
		Engine.time_scale = chosen_speed
		_show_new_tower()
	if tutorial:
		_tutorial = TutorialScript.new()
		_tutorial.main = main
		add_child(_tutorial)
	refresh()


func _cycle_speed() -> void:
	if main.game_over:
		return
	var s := Engine.time_scale
	chosen_speed = 2.0 if s < 1.5 else (3.0 if s < 2.5 else 1.0)
	Engine.time_scale = chosen_speed
	refresh()


func _toggle_pause() -> void:
	if main.game_over or _menu_open():
		return
	get_tree().paused = not get_tree().paused
	_pause_overlay.visible = get_tree().paused
	if _pause_overlay.visible:
		var lv: Dictionary = main.level
		_pause_info.text = "Niveau %d · %s\nVague %d / %d · %d vies" % [lv["index"] + 1, lv["title"],
			main.wave_index, main.total_waves(), main.lives]
	refresh()


func show_end(won: bool) -> void:
	_pause_overlay.visible = false
	_end_overlay.visible = true
	var lv: Dictionary = main.level
	var i: int = lv["index"]
	for c in _end_buttons.get_children():
		c.queue_free()
	var buttons := []
	for c in _end_stars.get_children():
		c.queue_free()
	_end_stars.visible = won
	if won:
		var stars: int = Achievements.stars_for(main.lives, lv["lives"], lv["star_lives"])
		_end_stars.add_child(StarRow.new().setup(stars, Achievements.MAX_STARS, 46))
		_end_title.text = "Victoire !"
		_end_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		var txt := "Niveau %d, %s : le château tient bon.\nVies restantes : %d / %d" % [i + 1, lv["title"], main.lives,
				lv["lives"]]
		if stars < Achievements.MAX_STARS:
			txt += "\n" + _three_stars_goal(lv)
		if Levels.is_chapter_end(i):
			var ch: int = lv["chapter"]
			txt += "\n\nFin du chapitre %d · %s\n%s" % [ch + 1, Levels.CHAPTERS[ch]["title"],
					Levels.CHAPTERS[ch]["outro"]]
			if i == Levels.count() - 1:
				_end_title.text = "L'Âge Sombre est vaincu !"
		if Achievements.is_admin():
			txt += "\n\nMode admin : cette victoire n'est pas enregistrée."
		_end_text.text = txt + _achievements_text()
		if i + 1 < Levels.count():
			buttons.append(["Niveau suivant", _next_level, true])
		buttons.append(["Rejouer", _replay, false])
	else:
		_end_title.text = "Défaite"
		_end_title.add_theme_color_override("font_color", Color(0.9, 0.3, 0.25))
		_end_text.text = "Le château est tombé à la vague %d sur %d.\n" % [main.wave_index, main.total_waves()] \
				+ DefeatTips.text(main.leaks, main.final_gold) + _achievements_text()
		buttons.append(["Réessayer", _replay, true])
	buttons.append(["Carte des niveaux", _goto_map, false])
	for e in buttons:
		var b := _button(e[0], e[1])
		b.custom_minimum_size = Vector2(220, 48)
		b.add_theme_font_size_override("font_size", 19)
		_style_menu_button(b, e[2])
		_end_buttons.add_child(b)


## Ce qu'il faut réussir pour les 3 étoiles, affiché avant le niveau et après une victoire.
func _three_stars_goal(lv: Dictionary) -> String:
	if lv["star_lives"] >= lv["lives"]:
		return "3 étoiles : ne perdre aucune vie."
	return "3 étoiles : garder au moins %d vies sur %d." % [lv["star_lives"], lv["lives"]]


func _achievements_text() -> String:
	if main.new_achievements.is_empty():
		return ""
	var names := []
	for a in main.new_achievements:
		names.append(a[1])
	return "\n\nSuccès obtenus : " + ", ".join(names)


func refresh() -> void:
	_refresh_wave_preview()
	_gold_label.text = "Or : %d" % main.gold
	_lives_label.text = "Vies : %d" % main.lives
	_wave_label.text = "Niveau %d · Vague %d/%d" % [main.level["index"] + 1, main.wave_index, main.total_waves()]
	for kind in _tower_buttons:
		var b: Button = _tower_buttons[kind]
		# Prix et disponibilité suivent les compétences achetées et le mode admin.
		b.text = _tower_button_text(kind)
		b.visible = main.tower_available(kind)
		b.set_pressed_no_signal(main.build_kind == kind)
		b.disabled = main.game_over or main.gold < Skills.cost(kind)
	var tw = main.selected_tower
	if is_instance_valid(tw):
		var s: Dictionary = tw.stats()
		_info_title.text = "%s — niv. %d/%d" % [tw.display_name(), tw.level + 1, tw.max_level() + 1]
		_info_text.text = _stats_text(s, Skills.stats(tw.kind, tw.level + 1) if tw.can_upgrade() else {})
		_upgrade_button.visible = true
		_sell_button.visible = true
		if tw.can_upgrade():
			_upgrade_button.text = "Améliorer — %d or (U)" % tw.upgrade_cost()
			_upgrade_button.disabled = main.gold < tw.upgrade_cost()
		else:
			_upgrade_button.text = "Niveau max"
			_upgrade_button.disabled = true
		_target_button.visible = tw.can_target()
		if tw.can_target():
			_target_button.text = "Cible : %s" % GameData.TARGET_MODES[tw.target_mode]
			_target_button.tooltip_text = "Vise l'ennemi le plus %s à portée.\nCliquez pour changer (touche C)." \
					% GameData.TARGET_MODES[tw.target_mode]
		_sell_button.text = ("Vendre +%d" if tw.can_target() else "Vendre — +%d or (Suppr)") % tw.sell_value()
		_sell_button.tooltip_text = "Vendre la tour pour %d or (touche Suppr)" % tw.sell_value()
	elif main.build_kind != "":
		var d: Dictionary = GameData.TOWERS[main.build_kind]
		_info_title.text = d["name"]
		_info_text.text = d["desc"] + "\n" + _stats_text(Skills.stats(main.build_kind, 0))
		_upgrade_button.visible = false
		_target_button.visible = false
		_sell_button.visible = false
	else:
		_info_title.text = ""
		_info_text.text = "Choisissez une tour à construire, ou cliquez sur une tour pour l'améliorer."
		_upgrade_button.visible = false
		_target_button.visible = false
		_sell_button.visible = false
	if main.wave_running:
		_wave_button.text = "Vague %d en cours…" % main.wave_index
	elif main.wave_index >= main.total_waves():
		_wave_button.text = "Dernière vague"
	else:
		_wave_button.text = "Lancer la vague %d (Espace)" % (main.wave_index + 1)
	_wave_button.disabled = not main.can_start_wave()
	_speed_button.text = "Vitesse x%d" % int(Engine.time_scale)
	_pause_button.text = "Reprendre" if get_tree().paused and not main.game_over and not _menu_open() else "Pause"


func _tower_button_text(kind: String) -> String:
	return "%d %s %d" % [GameData.TOWER_ORDER.find(kind) + 1, SHORT_NAMES[kind], Skills.cost(kind)]


## Statistiques d'une tour. Avec "next" (celles du niveau suivant), chaque valeur qui change
## s'affiche « avant → après » : on voit ce qu'apporte l'amélioration avant de la payer.
func _stats_text(s: Dictionary, next := {}) -> String:
	if s.has("aura_dmg"):
		return "Ne tire pas : renforce les tours proches\nDégâts : +%s %%\nArmure ignorée : +%s %%\nPortée : %s" % [
				_gain(s, next, "aura_dmg", "%d", 100.0), _gain(s, next, "aura_pierce", "%d", 100.0),
				_gain(s, next, "range")]
	if s.has("poison_time"):
		return "Poison : %s/s\nDurée : %s s\nPortée : %s\nCadence : %s s\nZone : %s\nArmure rongée : %s %%" % [
				_gain(s, next, "damage"), _gain(s, next, "poison_time", "%.1f"), _gain(s, next, "range"),
				_gain(s, next, "rate", "%.2f"), _gain(s, next, "splash"),
				_gain(s, next, "melt", "%d", 100.0)]
	# Avec les flèches, dégâts et portée ne tiennent plus sur la même ligne.
	var t := "Dégâts : %s%sPortée : %s\nCadence : %s s" % [_gain(s, next, "damage"), "   " if next.is_empty() else "\n",
			_gain(s, next, "range"), _gain(s, next, "rate", "%.2f")]
	if s.has("splash"):
		t += "\nZone : %s" % _gain(s, next, "splash")
	if s.has("slow"):
		t += "\nRalentit à %s %% (%s s)" % [_gain(s, next, "slow", "%d", 100.0),
				_gain(s, next, "slow_time", "%.1f")]
	if s.has("chain"):
		t += "\nRebonds : %s (%d %% de force)" % [_gain(s, next, "chain"), int(round(s["falloff"] * 100))]
	if s.get("frost", 0.0) > 0.0:
		t += "\nGivre : ralentit de %d %%" % int(round(s["frost"] * 100))
	if s.get("crit", 0.0) > 0.0:
		t += "\nCritique : %d %%" % int(round(s["crit"] * 100))
	if s.get("stun", 0.0) > 0.0:
		t += "\nÉtourdit : %d %%" % int(round(s["stun"] * 100))
	return t


## Valeur d'une statistique, suivie de « → valeur au niveau suivant » si elle change.
func _gain(s: Dictionary, next: Dictionary, key: String, format := "%d", factor := 1.0) -> String:
	var values := []
	for d in [s, next]:
		if d.has(key):
			var v: float = d[key] * factor
			values.append(format % (roundi(v) if format == "%d" else v))
	if values.size() == 2 and values[0] != values[1]:
		return "%s → %s" % values
	return values[0]


# --- Campagne : carte des niveaux et récit avant chaque niveau ------------

func _menu_open() -> bool:
	return _intro_overlay.visible or _map_overlay.visible or _brief_overlay.visible \
		or (_ach_overlay != null and _ach_overlay.visible) \
		or (_skills_overlay != null and _skills_overlay.visible) \
		or (_admin_overlay != null and _admin_overlay.visible) \
		or (_new_tower_overlay != null and is_instance_valid(_new_tower_overlay))


## Fond sombre plein écran pour la carte des niveaux et le récit.
func _menu_root(alpha := 0.82) -> Control:
	var root := ColorRect.new()
	root.color = Color(0.05, 0.03, 0.08, alpha)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	return root


func _card_style(border: Color, bg := Color(0.13, 0.09, 0.07, 0.95)) -> StyleBox:
	return UiSkin.frame("027", bg, border, 20.0)


## Carte des niveaux : une colonne par chapitre, dix niveaux chacun.
## Un niveau s'ouvre quand le précédent est gagné ; la progression est sauvegardée.
func _show_map() -> void:
	if _map_overlay:
		_map_overlay.queue_free()
	_map_overlay = _menu_root(0.85)
	_intro_overlay.visible = false
	_brief_overlay.visible = false
	_end_overlay.visible = false
	get_tree().paused = true
	_play_track(MUSIC_PATH)
	var done := Levels.unlocked()
	var open := Levels.open_count()
	var vb := VBoxContainer.new()
	vb.position = Vector2(60, 18)
	vb.custom_minimum_size = Vector2(1160, 0)
	vb.add_theme_constant_override("separation", 10)
	_map_overlay.add_child(vb)
	var head := HBoxContainer.new()
	var t := _label("Carte de la campagne", 34, GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_theme_constant_override("separation", 14)
	head.add_child(_label("Niveaux gagnés : %d / %d" % [mini(done, Levels.count()), Levels.count()], 17,
			Color(0.85, 0.8, 0.7)))
	head.add_child(StarRow.new().setup(1, 1, 18))
	head.add_child(_label("%d / %d" % [Achievements.total_stars(), Levels.count() * Achievements.MAX_STARS], 17,
			Color(0.85, 0.8, 0.7)))
	var sk := _button("Compétences", _show_skills)
	sk.custom_minimum_size = Vector2(150, 34)
	_style_menu_button(sk, true)
	head.add_child(sk)
	var ach := _button("Succès", _show_achievements)
	ach.custom_minimum_size = Vector2(120, 34)
	_style_menu_button(ach, false)
	head.add_child(ach)
	if Achievements.is_admin():
		head.add_child(_label("Mode admin", 15, Color(1.0, 0.45, 0.35)))
	vb.add_child(head)
	# Une page de 3 chapitres ; on ouvre celle du prochain niveau à jouer.
	var pages := ceili(float(Levels.CHAPTERS.size()) / CHAPTERS_PER_PAGE)
	if _map_page < 0:
		_map_page = int(Levels.chapter_of(mini(done, Levels.count() - 1)) / CHAPTERS_PER_PAGE)
	_map_page = clampi(_map_page, 0, pages - 1)
	var first_ch := _map_page * CHAPTERS_PER_PAGE
	var last_ch := mini(first_ch + CHAPTERS_PER_PAGE, Levels.CHAPTERS.size()) - 1
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 14)
	vb.add_child(nav)
	var prev := _button("‹ Chapitres précédents", func() -> void:
		_map_page -= 1
		_show_map())
	prev.custom_minimum_size = Vector2(230, 32)
	prev.disabled = _map_page == 0
	_style_menu_button(prev, false)
	nav.add_child(prev)
	var chapters := "Chapitre %d" % (first_ch + 1)
	if last_ch > first_ch:
		chapters = "Chapitres %d à %d" % [first_ch + 1, last_ch + 1]
	var pl := _label("%s  ·  page %d / %d" % [chapters, _map_page + 1, pages], 16, Color(0.85, 0.8, 0.7))
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav.add_child(pl)
	var nxt := _button("Chapitres suivants ›", func() -> void:
		_map_page += 1
		_show_map())
	nxt.custom_minimum_size = Vector2(230, 32)
	nxt.disabled = _map_page >= pages - 1
	_style_menu_button(nxt, false)
	nav.add_child(nxt)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	vb.add_child(cols)
	for ch in range(first_ch, last_ch + 1):
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(374, 0)
		card.add_theme_stylebox_override("panel", _card_style(CHAPTER_COLORS[ch]))
		cols.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		cv.add_child(_label("Chapitre %d" % (ch + 1), 14, CHAPTER_COLORS[ch]))
		cv.add_child(_label(Levels.CHAPTERS[ch]["title"], 21, Color(1.0, 0.93, 0.8)))
		for k in Levels.LEVELS_PER_CHAPTER:
			var i := ch * Levels.LEVELS_PER_CHAPTER + k
			var b := _button("%d. %s" % [i + 1, Levels.STORIES[i][0]], _choose_level.bind(i))
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(0, 38)
			b.add_theme_font_size_override("font_size", 16)
			b.disabled = i > open
			_style_level_button(b, i < done, i == done)
			if i > open:
				b.tooltip_text = "Gagnez le niveau précédent pour ouvrir celui-ci."
			elif i < done:
				var stars: Control = StarRow.new().setup(Achievements.best_stars(i), 3, 16)
				b.add_child(stars)
				var sw: float = stars.custom_minimum_size.x
				stars.anchor_left = 1.0
				stars.anchor_right = 1.0
				stars.anchor_top = 0.5
				stars.anchor_bottom = 0.5
				stars.offset_left = -sw - 12
				stars.offset_right = -12
				stars.offset_top = -8
				stars.offset_bottom = 8
			cv.add_child(b)
	var back := _button("Retour", _back_to_title)
	back.custom_minimum_size = Vector2(200, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_style_menu_button(back, false)
	vb.add_child(back)
	_map_overlay.visible = true


## Niveau gagné : liseré doré. Prochain niveau à jouer : fond plus clair. Verrouillé : grisé.
func _style_level_button(b: Button, won: bool, next: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var bg := Color(0.42, 0.26, 0.08, 0.98) if next else Color(0.2, 0.13, 0.08, 0.95)
		if state == "hover":
			bg = bg.lightened(0.15)
		if state == "disabled":
			bg = Color(0.12, 0.11, 0.12, 0.8)
		var edge := GOLD if won or next else Color(0.4, 0.32, 0.24)
		var sb := UiSkin.frame("015", bg, edge, 4.0)
		sb.content_margin_left = 12
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45) if won else Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.42, 0.42))


func _back_to_title() -> void:
	_map_overlay.visible = false
	_intro_overlay.visible = true
	_play_track(MUSIC_PATH)


## Charge le niveau choisi (en rechargeant la scène si ce n'est pas celui affiché).
func _choose_level(i: int) -> void:
	if i == main.level["index"] and main.wave_index == 0 and not main.game_over:
		_map_overlay.visible = false
		_show_brief()
		return
	Levels.current = i
	start_mode = "brief"
	main.restart()


## Récit avant le niveau (précédé de l'introduction du chapitre pour son premier niveau).
func _build_brief() -> Control:
	var root := _menu_root(0.6)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var lv: Dictionary = main.level
	var ch: int = lv["chapter"]
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 0)
	card.add_theme_stylebox_override("panel", _card_style(CHAPTER_COLORS[ch], Color(0.1, 0.07, 0.09, 0.95)))
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	vb.add_child(_label("Chapitre %d · %s" % [ch + 1, Levels.CHAPTERS[ch]["title"]], 16, CHAPTER_COLORS[ch]))
	if Levels.is_chapter_start(lv["index"]):
		var intro := _label(Levels.CHAPTERS[ch]["intro"], 17, Color(0.85, 0.8, 0.9))
		intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		intro.custom_minimum_size = Vector2(640, 0)
		vb.add_child(intro)
		vb.add_child(HSeparator.new())
	var t := _label("Niveau %d : %s" % [lv["index"] + 1, lv["title"]], 32, GOLD)
	t.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0.02))
	t.add_theme_constant_override("outline_size", 6)
	vb.add_child(t)
	var story := _label(lv["story"], 19, Color(0.95, 0.91, 0.84))
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size = Vector2(640, 0)
	vb.add_child(story)
	vb.add_child(_label(_three_stars_goal(lv), 17, GOLD))
	for kind in Skills.TOWER_INTRO:
		if Skills.TOWER_UNLOCK[kind] == lv["index"]:
			var news := _label(Skills.TOWER_INTRO[kind], 17, GOLD)
			news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			news.custom_minimum_size = Vector2(640, 0)
			vb.add_child(news)
	vb.add_child(_label("%d vagues   ·   %d pièces d'or   ·   %d vies" % [main.total_waves(), lv["gold"], lv["lives"]],
			15, Color(0.75, 0.7, 0.65)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var go := _button("Défendre !", _start_game.bind(false))
	go.custom_minimum_size = Vector2(240, 50)
	go.add_theme_font_size_override("font_size", 22)
	_style_menu_button(go, true)
	hb.add_child(go)
	var map := _button("Carte des niveaux", _show_map)
	map.custom_minimum_size = Vector2(220, 50)
	_style_menu_button(map, false)
	hb.add_child(map)
	return root


func _show_brief() -> void:
	_intro_overlay.visible = false
	_brief_overlay.visible = true
	get_tree().paused = true
	_play_track(main.level["music"])


func _next_level() -> void:
	Levels.current = main.level["index"] + 1
	start_mode = "brief"
	main.restart()


func _goto_map() -> void:
	start_mode = "map"
	main.restart()
