## Tutoriel guidé : une bulle d'explication en haut à gauche de la carte, qui
## avance quand le joueur a fait ce qui est demandé (ou avec « Suivant »).
extends Control

const GameData := preload("res://scripts/game_data.gd")
## Case conseillée pour la première tour (herbe libre au bord du chemin).
const FIRST_TILE := Vector2i(3, 3)

var main
var _step := 0
var _title: Label
var _text: Label
var _next: Button
var _count: Label

## [titre, texte, condition pour passer à l'étape suivante ("" = bouton Suivant)].
var _steps := [
	["Bienvenue, commandant !",
		"Les armées des Ténèbres sortent de la forêt, à gauche, et suivent la route jusqu'à votre château, à droite.\nChaque ennemi qui l'atteint vous coûte des vies : à zéro, le château tombe.", ""],
	["Choisir une tour",
		"Cliquez sur « Tour d'archers » dans le panneau de droite (ou appuyez sur 1).\nLes archers tirent vite et loin.", "archer_selected"],
	["Construire",
		"Cliquez sur la case qui clignote, au bord du chemin.\nOn ne construit que sur l'herbe libre ; le cercle montre la portée de la tour.", "tower_built"],
	["Lancer la vague",
		"Votre défense est prête. Cliquez sur « Lancer la vague » (ou Espace) : les ennemis arrivent par la route.", "wave_started"],
	["Renforcer la ligne",
		"Chaque ennemi abattu rapporte de l'or. Ajoutez des Piquiers (touche 3) près d'un virage : ils frappent tous les ennemis proches et les ralentissent.", "pikemen_built"],
	["Améliorer",
		"Cliquez sur une de vos tours, puis sur « Améliorer » (ou U) : elle gagne un étage, plus de dégâts et de portée.\nLa revente rend 70 % de l'or investi.", "upgraded"],
	["Les autres tours",
		"La Catapulte écrase les groupes et perce les armures.\nL'Alchimiste lance du poison : il ignore l'armure, idéal contre les chevaliers noirs et le Seigneur des Ténèbres.", ""],
	["À vous de jouer !",
		"Tenez toutes les vagues pour remporter le niveau, puis poursuivez la campagne depuis la carte des niveaux.\nAstuce : Vitesse x2 et x3 accélèrent les longues vagues.", ""],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(430, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.07, 0.12, 0.9)
	style.border_color = Color(0.95, 0.75, 0.35)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var top := HBoxContainer.new()
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Color(0.95, 0.75, 0.35))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_count = Label.new()
	_count.add_theme_font_size_override("font_size", 13)
	_count.add_theme_color_override("font_color", Color(0.7, 0.65, 0.75))
	top.add_child(_count)
	vb.add_child(top)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(400, 0)
	_text.add_theme_font_size_override("font_size", 15)
	_text.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	vb.add_child(_text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	var skip := Button.new()
	skip.text = "Passer le tutoriel"
	skip.focus_mode = Control.FOCUS_NONE
	skip.flat = true
	skip.pressed.connect(finish)
	buttons.add_child(skip)
	_next = Button.new()
	_next.focus_mode = Control.FOCUS_NONE
	_next.custom_minimum_size = Vector2(110, 32)
	_next.pressed.connect(_advance)
	buttons.add_child(_next)
	vb.add_child(buttons)
	# Le tutoriel donne de quoi suivre toutes les étapes sans attendre.
	main.gold = maxi(main.gold, 240)
	main.state_changed.emit()
	_show()


func _show() -> void:
	var st: Array = _steps[_step]
	_title.text = st[0]
	_text.text = st[1]
	_count.text = "%d / %d" % [_step + 1, _steps.size()]
	_next.visible = st[2] == ""
	_next.text = "Terminer" if _step == _steps.size() - 1 else "Suivant"
	main.set_hint_tile(FIRST_TILE if st[2] == "tower_built" else Vector2i(-100, -100))


func _advance() -> void:
	if _step >= _steps.size() - 1:
		finish()
		return
	_step += 1
	_show()


func _process(_delta: float) -> void:
	var cond: String = _steps[_step][2]
	if cond != "" and _done(cond):
		_advance()


func _done(cond: String) -> bool:
	match cond:
		"archer_selected":
			return main.build_kind == "archer" or not main.towers.is_empty()
		"tower_built":
			return not main.towers.is_empty()
		"wave_started":
			return main.wave_running or main.wave_index > 0
		"pikemen_built":
			for tw in main.towers.values():
				if tw.kind == "pikemen":
					return true
		"upgraded":
			for tw in main.towers.values():
				if tw.level > 0:
					return true
	return false


func finish() -> void:
	main.set_hint_tile(Vector2i(-100, -100))
	queue_free()
