## Test des niveaux créés par les joueurs : règles de dessin, enregistrement, partage, éditeur.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/editor_test.gd
extends SceneTree

const Achievements := preload("res://scripts/achievements.gd")
const CustomLevels := preload("res://scripts/custom_levels.gd")
const GameData := preload("res://scripts/game_data.gd")
const Levels := preload("res://scripts/levels.gd")
const HudScript := preload("res://scripts/hud.gd")
const Props := preload("res://scripts/props.gd")
const SmartBot := preload("res://tests/smart_bot.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	Achievements.sandbox = true
	CustomLevels.dir = "user://niveaux_test/"
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("ÉCHEC ", what)


func _run() -> void:
	_clean()
	_test_campaign_maps()
	_test_rules()
	_test_props()
	_test_castle()
	_test_files_and_codes()
	await _test_editor()
	await _test_from_scratch()
	await _test_villagers()
	await _test_game()
	_clean()
	print("Terminé : %d vérifications, %d échec(s)" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _clean() -> void:
	for l in CustomLevels.list():
		CustomLevels.remove(l["id"])


## Petit niveau complet et jouable, base des essais.
func _example() -> Dictionary:
	var l := CustomLevels.new_level()
	l["castle"] = Vector2i(13, 4)
	l["lanes"] = [[Vector2i(-1, 2), Vector2i(4, 2), Vector2i(4, 8), Vector2i(9, 8), Vector2i(9, 4), Vector2i(13, 4)]]
	l["decor"] = [["grove", Vector2i(1, 5)], ["watch", Vector2i(11, 1)]]
	l["props"] = [["castle/wall", 650, 250, 90, 55, 0], ["td/tile-hill", 1150, 850, 0, 100, 0]]
	CustomLevels.fill_waves(l, 2)
	return l


## Les 100 cartes de la campagne respectent les règles de l'éditeur.
func _test_campaign_maps() -> void:
	for i in Levels.count():
		var l := _example()
		for key in ["castle", "lanes", "rivers", "lakes", "decor"]:
			l[key] = Levels.LAYOUTS[i][key]
		check(CustomLevels.layout_error(l) == "", "carte %d : %s" % [i + 1, CustomLevels.layout_error(l)])
		var back := CustomLevels.from_code(CustomLevels.to_code(l))
		check(not back.is_empty() and back["lanes"] == l["lanes"] and back["rivers"] == l["rivers"]
				and back["lakes"] == l["lakes"], "carte %d : le code de partage redonne la même carte" % (i + 1))


func _test_rules() -> void:
	var l := _example()
	check(CustomLevels.problems(l).is_empty(), "le niveau d'exemple est jouable : %s" % [CustomLevels.problems(l)])
	var start := [Vector2i(-1, 5), Vector2i(0, 5)]
	l["lanes"] = []
	l["decor"] = []
	check(CustomLevels.problems(l).size() == 1, "sans route, le niveau n'est pas jouable")
	check(CustomLevels.extend(l, start, Vector2i(3, 9)).size() == 9, "un tracé peut prendre un virage")
	var road := CustomLevels.extend(l, start, Vector2i(15, 5))
	check(road[road.size() - 1] == Vector2i(13, 5), "la route s'arrête à la porte du château")
	check(CustomLevels.extend(l, CustomLevels.extend(l, start, Vector2i(4, 5)), Vector2i(2, 5)).is_empty(),
			"pas de demi-tour")
	l["lanes"] = [CustomLevels.corners(road)]
	var spring := [Vector2i(6, -1), Vector2i(6, 0)]
	check(not CustomLevels.extend(l, spring, Vector2i(6, 10), true).is_empty(), "une rivière franchit la route droite")
	var along := CustomLevels.extend(l, spring, Vector2i(6, 5), true)
	check(CustomLevels.extend(l, along, Vector2i(8, 5), true).is_empty(), "une rivière ne longe pas la route")
	l["rivers"] = [[Vector2i(6, -1), Vector2i(6, 11)]]
	check(CustomLevels.layout_error(l) == "", "rivière et pont acceptés")
	l["lakes"] = [Rect2i(5, 1, 3, 2)]
	check(CustomLevels.layout_error(l) != "", "pas de lac sur une rivière")
	l["lakes"] = [Rect2i(1, 1, 3, 2)]
	check(CustomLevels.layout_error(l) == "", "lac à l'écart accepté")
	check(not CustomLevels.decor_fits(l, ["mill", Vector2i(2, 2)]), "pas de décor dans l'eau")
	check(not CustomLevels.decor_fits(l, ["watch", Vector2i(12, 3)]), "pas de décor collé au château")
	check(CustomLevels.decor_fits(l, ["mill", Vector2i(8, 7)]), "décor accepté sur l'herbe")
	l["waves"][0] = []
	l["towers"] = ["banner"]
	check(CustomLevels.problems(l).size() == 2, "vague vide et tours qui n'attaquent pas signalées")


func _test_props() -> void:
	# Le catalogue contient tous les modèles du jeu, sans oubli ni doublon.
	var seen := {Props.FIRE: true}
	for pack in ["td", "castle", "forest"]:
		for file in DirAccess.get_files_at("res://assets/models/" + pack):
			if file.get_extension() == "glb":
				seen[pack + "/" + file.get_basename()] = true
	var listed := []
	for group in Props.CATALOG:
		listed += group[1].keys()
	for model in seen:
		check(listed.count(model) == 1, "%s est une fois au catalogue" % model)
	check(listed.size() == seen.size(), "%d objets au catalogue, %d modèles" % [listed.size(), seen.size()])
	check(Props.SMALL.all(func(m): return seen.has(m)), "petits objets connus")
	var l := _example()
	var free := CustomLevels.free_tiles(l)
	CustomLevels.add_prop(l, ["castle/tower-square-base", 250, 1050, 0, 55, 0])
	check(CustomLevels.free_tiles(l) == free - 1, "un gros objet occupe sa case")
	CustomLevels.add_prop(l, ["forest/plant", 50, 1050, 0, 55, 0])
	check(CustomLevels.free_tiles(l) == free - 1, "une plante n'empêche pas de bâtir")
	check(absi(CustomLevels.pile_height(l, Vector2(2.5, 10.5)) - 56) <= 1, "hauteur de la pile")
	check(CustomLevels.prop_at(l, Vector2(2.5, 10.5)) == 2 and CustomLevels.prop_at(l, Vector2(8.5, 1.5)) == -1,
			"objet visé")
	check(not CustomLevels.prop_fits(l, ["td/tile-hill", 250, 250, 0, 100, 0]), "pas de sol sur la route")
	check(not CustomLevels.prop_fits(l, ["forest/tree", 9000, 250, 0, 100, 0]), "pas d'objet hors du paysage")
	CustomLevels.add_prop(l, ["td/tile-corner-large", 1100, 900, 0, 100, 0])
	check(not l["props"].has(["td/tile-hill", 1150, 850, 0, 100, 0]), "un sol remplace celui qu'il recouvre")
	# Les niveaux enregistrés par la première version restent lisibles, avec leur forêt.
	var old := CustomLevels.to_data(_example())
	old["v"] = 1
	for key in ["props", "nature", "music"]:
		old.erase(key)
	var back := CustomLevels.from_data(old)
	check(back.get("nature") == true and back["props"] == [] and back["lanes"].size() == 1, "ancien niveau relu")
	l["music"] = 101
	check(ResourceLoader.exists(CustomLevels.music_of(l)), "musique de l'accueil")


func _test_castle() -> void:
	# Le château se pose partout : chaque route est raccordée ou retirée, jamais incorrecte.
	for x in CustomLevels.COLS - 1:
		for y in CustomLevels.ROWS - 1:
			var l := _example()
			l["lanes"].append([Vector2i(7, 11), Vector2i(7, 9), Vector2i(12, 9), Vector2i(12, 5), Vector2i(13, 5)])
			var lost := CustomLevels.move_castle(l, Vector2i(x, y))
			check(lost >= 0 and l["lanes"].size() == 2 - lost and CustomLevels.layout_error(l) == "",
					"château en (%d, %d) : %s" % [x, y, CustomLevels.layout_error(l)])
	var l := _example()
	check(CustomLevels.move_castle(l, Vector2i(13, 8)) == 0, "la route suit le château déplacé")
	# Le château posé sur l'entrée de la 2e route la supprime : la 3e garde ses ennemis.
	l = _example()
	l["lanes"].append([Vector2i(7, 11), Vector2i(7, 9), Vector2i(12, 9), Vector2i(12, 5), Vector2i(13, 5)])
	l["lanes"].append([Vector2i(11, -1), Vector2i(11, 5), Vector2i(13, 5)])
	l["waves"] = [[["peasant", 1, 0], ["soldier", 2, 1], ["rider", 3, 2]]]
	check(CustomLevels.move_castle(l, Vector2i(7, 9)) == 1 and l["lanes"][1][0] == Vector2i(11, -1)
			and l["waves"][0].map(func(g): return g[2]) == [0, 0, 1], "les vagues suivent leur route : %s" % [l["waves"]])


func _test_files_and_codes() -> void:
	var l := _example()
	l["title"] = "Le gué d'été"
	l["story"] = "Une « épreuve »."
	check(CustomLevels.save(l), "niveau enregistré")
	var back := CustomLevels.load_level(l["id"])
	check(back == l, "niveau relu à l'identique")
	CustomLevels.record_win(l["id"], 2)
	CustomLevels.record_win(l["id"], 1)
	check(CustomLevels.load_level(l["id"])["best"] == 2, "le meilleur résultat est gardé")
	var code := CustomLevels.to_code(l)
	var got := CustomLevels.from_code(" " + code.insert(30, "\r\n") + "\n")
	check(got.get("title") == l["title"] and got["id"] != l["id"] and got["best"] == 0,
			"code relu même coupé en deux lignes (%d caractères)" % code.length())
	for bad in ["", "bonjour", code.left(60), code.replace("TRDA1", "TRDA9"), "TRDA1-!!!!", "TRDA1-AAAA",
			CustomLevels.CODE_PREFIX + "A".repeat(30000)]:
		check(CustomLevels.from_code(bad).is_empty(), "code refusé : " + bad.left(20))
	# Données hostiles : rien ne plante, tout est borné.
	var data := CustomLevels.to_data(l)
	for key in data:
		for junk in [null, true, [["td/tile", "x", NAN, 1e300, -5, []]],
				[["castle/wall", 1e300, -1e300, 9e9, 0, -1]],
				-1, 1e300, NAN, "x", [], {}, [[]], [[[1, 2], [5, 9]]], [["a", "b", "c"]], [[-9e9, 9e9]]]:
			var d := data.duplicate(true)
			d[key] = junk
			var r := CustomLevels.from_data(d)
			check(r.is_empty() or CustomLevels.layout_error(r) == "", "donnée abîmée : %s = %s" % [key, junk])
	data["gold"] = 1e9
	data["waves"] = [[["peasant", 1e9, 7], ["dragon", 1, 0]]]
	var safe := CustomLevels.from_data(data)
	check(safe["gold"] == 5000 and safe["waves"] == [[["peasant", CustomLevels.MAX_COUNT, 0]]], "valeurs bornées")
	CustomLevels.remove(l["id"])
	check(CustomLevels.list().is_empty(), "niveau supprimé")


func _open(mode: String):
	paused = false
	Engine.time_scale = 1.0
	Levels.custom = CustomLevels.compile(CustomLevels.opened)
	HudScript.start_mode = mode
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	# La deuxième image a déjà mis l'interface à jour.
	await process_frame
	await process_frame
	return m


func _click(e, tiles: Array) -> void:
	for t in tiles:
		e.press(t)
		e.release(t)


func _test_editor() -> void:
	CustomLevels.opened = _example()
	var m = await _open("editor")
	var e = m.hud._editor
	var l: Dictionary = e.level
	check(m.editing and not m.hud.battle.visible, "l'éditeur remplace le panneau de jeu")
	e.select_tool("erase")
	_click(e, [Vector2i(4, 5)])
	check(l["lanes"].is_empty() and m.path_tiles.is_empty(), "gomme : la route est retirée de la carte")
	check(e._test_button.disabled, "sans route, on ne peut pas jouer")
	# Route en cliquant de virage en virage.
	e.select_tool("road")
	_click(e, [Vector2i(5, 5)])
	check(e.draft.is_empty(), "une route ne part pas du milieu")
	_click(e, [Vector2i(0, 9), Vector2i(3, 9), Vector2i(3, 5), Vector2i(13, 5)])
	check(l["lanes"].size() == 1 and m.path_tiles.has(Vector2i(8, 5)), "route dessinée au clic")
	# Deuxième route en glissant, qui rejoint la première.
	e.press(Vector2i(8, 0))
	for y in range(1, 6):
		e.hover(Vector2i(8, y))
	e.release(Vector2i(8, 5))
	check(l["lanes"].size() == 2 and l["lanes"][1] == [Vector2i(8, -1), Vector2i(8, 5), Vector2i(13, 5)],
			"route glissée qui rejoint la première : %s" % [l["lanes"]])
	e.select_tool("river")
	_click(e, [Vector2i(5, 0), Vector2i(5, 10)])
	check(l["rivers"].size() == 1 and not m.can_build(Vector2i(5, 2)), "rivière et pont")
	e.select_tool("lake")
	e.press(Vector2i(10, 7))
	e.release(Vector2i(12, 9))
	check(l["lakes"] == [Rect2i(10, 7, 3, 3)], "lac glissé")
	e.select_tool("decor")
	e.choose("mill")
	_click(e, [Vector2i(1, 1), Vector2i(1, 1)])
	check(l["decor"].has(["mill", Vector2i(1, 1)]), "décor posé")
	var before := l.duplicate(true)
	e.clear_map()
	check(m.path_tiles.is_empty() and not CustomLevels.has_castle(l), "tout vider")
	e.undo()
	check(l["decor"] == before["decor"] and l["lanes"] == before["lanes"], "annuler")
	e.redo()
	e.undo()
	check(l["decor"] == before["decor"], "rétablir puis annuler")
	e.set_theme_name("snow")
	check(m.level["theme"] == "snow", "changement de paysage")
	# Vagues et réglages.
	e._open_form("waves")
	e._forms._add_wave()
	e._forms._add_group()
	var n: int = l["waves"].size()
	e._forms._set_group(1, 2, 1)
	check(l["waves"][n - 1] == [["peasant", 8, 0], ["soldier", 5, 1]], "vague composée")
	e._forms._copy_wave()
	e._forms._remove_wave()
	check(l["waves"].size() == n, "vague dupliquée puis supprimée")
	e._forms.toggle("settings")
	e._forms._allow_tower(false, "banner")
	check(l["towers"].size() == 7, "tour interdite")
	e._forms.close()
	await _test_layout(e)
	e.select_tool("erase")
	_click(e, [Vector2i(8, 1)])
	check(l["lanes"].size() == 1 and l["waves"][n - 1][1][2] == 0, "les ennemis d'une route retirée passent ailleurs")
	check(CustomLevels.problems(l).is_empty(), "niveau prêt : %s" % [CustomLevels.problems(l)])
	check(CustomLevels.load_level(l["id"]) == l, "chaque modification est enregistrée")
	for t in 5:
		_click(e, [Vector2i(1, 9), Vector2i(5, 1), Vector2i(11, 8), Vector2i(2, 2), Vector2i(13, 5), Vector2i(6, 2)])
	check(l["lanes"].is_empty() and not CustomLevels.has_castle(l) and l["rivers"].is_empty()
			and l["lakes"].is_empty(), "carte vidée sans erreur")
	m.queue_free()
	await process_frame


## Une carte créée de A à Z, depuis une carte vide.
func _test_from_scratch() -> void:
	CustomLevels.opened = CustomLevels.new_level()
	var m = await _open("editor")
	var e = m.hud._editor
	var l: Dictionary = e.level
	check(m.path_tiles.is_empty() and m.blocked.keys().filter(m.in_map).is_empty() and m.tile_decor.is_empty(),
			"la carte de départ est vide")
	check(CustomLevels.from_code(CustomLevels.to_code(l)).get("castle") == CustomLevels.NO_CASTLE, "carte vide relue")
	e.select_tool("road")
	_click(e, [Vector2i(0, 5)])
	check(e.draft.is_empty(), "pas de route sans château")
	e.select_tool("castle")
	_click(e, [Vector2i(13, 4)])
	e.select_tool("road")
	_click(e, [Vector2i(0, 5), Vector2i(13, 5)])
	check(l["lanes"].size() == 1, "château puis route")
	# Chaque objet et chaque scène du catalogue se pose.
	e.toggle_catalog()
	for group in e._catalog._tabs:
		e._catalog._open_group(group)
	for group in Props.CATALOG:
		for model in group[1]:
			e.choose(model)
			var before: int = l["props"].size()
			_click(e, [Vector2i(4, 8)])
			check(l["props"].size() == before + 1 or Props.is_ground(model), "objet posé : " + model)
	m.build_world()
	check(CustomLevels.load_level(l["id"]) == l, "objets enregistrés")
	var code := CustomLevels.to_code(l)
	check(CustomLevels.from_code(code).get("props") == l["props"], "objets partagés (%d caractères)" % code.length())
	e.change(func() -> void: l["props"] = [])
	# Pose en glissant, hors du plateau compris ; un seul « Annuler » retire tout.
	e.choose("forest/tree")
	e.press(Vector2i(-3, 2))
	for x in range(-2, 4):
		e.aim(Vector2(x + 0.5, 2.5))
	e.release(Vector2i(3, 2), Vector2(3.5, 2.5))
	check(l["props"].size() == 7, "arbres posés en glissant : %d" % l["props"].size())
	e.undo()
	check(l["props"].is_empty(), "glissement annulé d'un coup")
	# Empiler, puis déplacer.
	e.choose("castle/tower-square-base")
	_click(e, [Vector2i(3, 8)])
	e.choose("castle/tower-square-top-roof")
	e.piling = true
	_click(e, [Vector2i(3, 8)])
	check(l["props"][1][5] > 50, "toit empilé sur la tour")
	check(not m.can_build(Vector2i(3, 8)) or m.editing, "case occupée")
	e.select_tool("move")
	_click(e, [Vector2i(3, 8)])
	check(l["props"].size() == 1 and e._carried and e.kind == "castle/tower-square-top-roof", "toit pris en main")
	e.cancel()
	check(l["props"].size() == 2 and e.tool_name == "move", "déplacement abandonné")
	_click(e, [Vector2i(3, 8), Vector2i(6, 9)])
	check(l["props"].size() == 2 and l["props"][1][1] == 650 and e.tool_name == "move", "toit déplacé")
	e.undo()
	check(l["props"][1][1] == 350, "déplacement annulé d'un coup")
	e.select_tool("erase")
	_click(e, [Vector2i(3, 8), Vector2i(3, 8)])
	check(l["props"].is_empty(), "objets gommés")
	_click(e, [Vector2i(13, 4)])
	check(not CustomLevels.has_castle(l) and l["lanes"].is_empty(), "château gommé avec sa route")
	m.queue_free()
	await process_frame


## Rien ne dépasse de l'écran, même avec le plus long mode d'emploi ou une vague bien remplie.
func _test_layout(e) -> void:
	e.set_text("Un nom de niveau vraiment très très long", "title")
	var panel: Control = e._title.get_parent().get_parent()
	for entry in e.TOOLS:
		e.select_tool(entry[0])
		await process_frame
		var need := panel.get_combined_minimum_size()
		check(need.x <= 240.0 and need.y <= 720.0, "outil %s : panneau trop grand %s" % [entry[1], need])
	e.select_tool("decor")
	e.choose("castle/wall-narrow-stairs-rail")
	await process_frame
	var tall := panel.get_combined_minimum_size()
	check(tall.x <= 240.0 and tall.y <= 720.0, "réglages d'un objet : panneau trop grand %s" % tall)
	e.toggle_catalog()
	await process_frame
	var wide: Vector2 = e._catalog.get_combined_minimum_size()
	check(wide.x <= 960.0 and wide.y <= 640.0, "catalogue trop grand %s" % wide)
	e._catalog.close()
	for form in ["waves", "settings"]:
		e._forms.toggle(form)
		if form == "waves":
			for k in CustomLevels.MAX_GROUPS:
				e._forms._add_group()
		await process_frame
		var need: Vector2 = e._forms.get_combined_minimum_size()
		check(need.x <= 960.0 and need.y <= 640.0, "fenêtre %s trop grande %s" % [form, need])
	e._forms.close()
	for k in CustomLevels.MAX_GROUPS:
		e.undo()


## Les villageois vivent aussi sur une carte presque vide, même avec un mur posé devant la porte.
func _test_villagers() -> void:
	if not ClassDB.class_exists("BTPlayer"):
		return
	for props in [[], [["castle/wall", 1250, 550, 0, 100, 0], ["castle/tower-square", 1150, 450, 0, 100, 0]]]:
		var l := CustomLevels.new_level()
		l["castle"] = Vector2i(13, 4)
		l["lanes"] = [[Vector2i(-1, 5), Vector2i(13, 5)]]
		l["waves"] = [[["peasant", 3, 0]]]
		l["props"] = props
		CustomLevels.opened = l
		var m = await _open("play")
		m.auto_waves = false
		var village = load("res://scripts/villagers/villagers.gd").new()
		m.add_child(village)
		village.setup(m)
		var people: Array = village.get_children()
		check(people.size() == village.COUNT and village.gate == m.tile_3d(Vector2i(12, 5)), "villageois à la porte")
		var moved := false
		var on_ground := true
		for i in 600:
			await process_frame
			for v in people:
				var t := Vector2i(floori(v.position.x), floori(v.position.z))
				on_ground = on_ground and m.in_map(t) and not m.blocked.has(t)
				moved = moved or v.position.distance_to(village.gate) > 1.0
		check(moved and on_ground, "les villageois se promènent autour des objets posés")
		m.start_next_wave()
		for i in 500:
			await process_frame
		check(people.all(func(v): return not v.visible) or not m.wave_running, "les villageois s'abritent")
		m.queue_free()
		await process_frame


## Un niveau de joueur se joue, se gagne, et ne change rien à la campagne.
func _test_game() -> void:
	CustomLevels.opened = _example()
	var l: Dictionary = CustomLevels.opened
	l["towers"] = ["archer", "catapult", "poison", "pikemen"]
	CustomLevels.save(l)
	var m = await _open("play")
	check(not m.tower_available("mage") and m.tower_available("archer"), "seules les tours choisies sont proposées")
	check(m.hud.battle.wave_label.text == "Vague 0/%d" % l["waves"].size(), "pas de numéro de niveau")
	Engine.time_scale = 4.0
	SmartBot.allowed = l["towers"]
	var frames := 0
	while not m.game_over and frames < 60 * 60 * 10:
		if frames % 15 == 0:
			SmartBot.spend(m)
		if m.can_start_wave():
			m.start_next_wave()
		await process_frame
		frames += 1
	check(m.victory, "le niveau d'exemple est gagnable (vague %d, %d vies)" % [m.wave_index, m.lives])
	check(CustomLevels.load_level(l["id"])["best"] > 0, "les étoiles du niveau sont gardées")
	check(Achievements.stat("kills") == 0 and Achievements.total_stars() == 0 and Levels.unlocked() == 0,
			"ni succès, ni étoiles, ni progression de campagne")
	m._show_end_screen()
	var labels: Array = m.hud._end_buttons.get_children().map(func(b): return b.text)
	check(labels == ["Rejouer", "Modifier ce niveau", "Mes niveaux"], "écran de fin : %s" % [labels])
	m.queue_free()
	await process_frame
	Levels.custom = {}
	paused = false
