## Vérifie les graphismes : modèles, gestes, portraits et icônes présents, terrain plat sous les
## cases à bâtir dans chaque paysage, et réglage de la qualité.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/graphismes_test.gd
extends SceneTree

const GameData := preload("res://scripts/game_data.gd")
const Figurine := preload("res://scripts/figurine.gd")
const Paysages := preload("res://scripts/decor/paysages.gd")
const TowerLook := preload("res://scripts/tower_look.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")
const Settings := preload("res://scripts/settings.gd")
const Vegetation := preload("res://scripts/decor/vegetation.gd")

const GENS := "res://assets/models/personnages/%s.glb"

var _failed := 0
var _count := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_count += 1
	if not ok:
		print("ECHEC ", what)
		_failed += 1


func _run() -> void:
	load("res://scripts/achievements.gd").sandbox = true
	_check_enemies()
	_check_towers()
	_check_scenery_people()
	_check_interface()
	_check_quality()
	await _check_landscapes()
	print("Terminé : %d vérifications, %d échec(s)" % [_count, _failed])
	quit(mini(_failed, 1))


func _gesture(name: String) -> bool:
	return Figurine._gestes().has(name)


func _check_enemies() -> void:
	var look := load("res://scripts/enemy_look.gd")
	for kind in GameData.ENEMIES:
		if look.MACHINES.has(kind):
			_check(ResourceLoader.exists("res://assets/models/%s.glb" % look.MACHINES[kind]["modele"]),
					"modèle de « %s »" % kind)
			continue
		_check(look.SKINS.has(kind), "apparence de « %s »" % kind)
		var skin: Dictionary = look.SKINS[kind]
		_check(_gesture(skin["marche"]), "marche de « %s »" % kind)
		_check(_gesture(skin.get("mort", "mort")), "chute de « %s »" % kind)
		for model: String in skin["modeles"]:
			_check(ResourceLoader.exists(GENS % model), "personnage « %s »" % model)
	for gesture in ["incante", "sonne", "releve"]:
		_check(_gesture(gesture), "geste des chefs « %s »" % gesture)
	for model in ["entrave_glace", "entrave_gravats"]:
		_check(ResourceLoader.exists("res://assets/models/decor/%s.glb" % model), "entrave « %s »" % model)


func _check_towers() -> void:
	for kind: String in GameData.TOWER_ORDER:
		_check(ResourceLoader.exists("res://assets/ui/tours/%s.png" % kind), "portrait de « %s »" % kind)
		for level in 3:
			_check(ResourceLoader.exists("res://assets/models/tours/%s_%d.glb" % [kind, level + 1]),
					"tour « %s » de niveau %d" % [kind, level + 1])
	for kind in TowerLook.SOLDATS:
		_check(ResourceLoader.exists(GENS % TowerLook.SOLDATS[kind]) and _gesture(TowerLook.REPOS[kind]),
				"soldats de « %s »" % kind)
	for kind in TowerLook.SERVANTS:
		var s: Array = TowerLook.SERVANTS[kind]
		_check(ResourceLoader.exists(GENS % s[0]) and _gesture(s[4]), "servant de « %s »" % kind)


## Les gens des scènes sont nommés dans le code : chaque nom doit être celui d'un modèle ou d'un geste.
func _check_scenery_people() -> void:
	var quoted := RegEx.create_from_string("\"([a-z_0-9]+)\"")
	var lines := FileAccess.get_file_as_string("res://scripts/decor/scenes.gd").split("\n")
	var seen := 0
	for i in lines.size():
		if not lines[i].strip_edges().begins_with("_gens(\""):
			continue
		var text := lines[i] + (lines[i + 1] if not lines[i].ends_with(")") else "")
		var names := quoted.search_all(text).map(func(r: RegExMatch) -> String: return r.get_string(1))
		_check(ResourceLoader.exists(GENS % names[0]), "personnage « %s » (scenes.gd, ligne %d)" % [names[0], i + 1])
		for g: String in names.slice(1):
			_check(_gesture(g), "geste « %s » (scenes.gd, ligne %d)" % [g, i + 1])
		seen += 1
	_check(seen > 20, "les gens des scènes sont lus")


func _check_interface() -> void:
	for label: String in UiSkin.LABEL_ICONS:
		_check(UiSkin.icon(UiSkin.LABEL_ICONS[label]) != null, "icône du bouton « %s »" % label)
	_check(FileAccess.file_exists("res://assets/ui/icones/LICENCE-game-icons.txt"), "licence des icônes")
	var home := FileAccess.get_file_as_string("res://scripts/hud.gd")
	_check(home.contains("game-icons.net (CC BY 3.0)"), "crédit des icônes à l'accueil")


## Le réglage est gardé sur le disque ; celui du joueur est remis en place à la fin.
func _check_quality() -> void:
	var quality := load("res://scripts/qualite.gd")
	# Vide si le fichier n'existe pas encore.
	var before := FileAccess.get_file_as_bytes(Settings.PATH)
	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.instance_count = 1000
	var shown := []
	for n in quality.CRANS.size():
		quality.choisir(n)
		_check(Settings.load_quality() == [n, true], "qualité « %s » enregistrée" % quality.NOMS[n])
		quality.eclaircir(grass)
		shown.append(grass.visible_instance_count)
	_check(shown[0] < shown[1] and shown[1] < shown[2] and shown[2] == 1000, "l'herbe suit la qualité : %s" % str(shown))
	if before.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	else:
		FileAccess.open(Settings.PATH, FileAccess.WRITE).store_buffer(before)


## Un niveau par paysage : le sol est plat là où l'on bâtit et où l'on marche, et l'herbe se fauche.
func _check_landscapes() -> void:
	var levels := load("res://scripts/levels.gd")
	load("res://scripts/hud.gd").start_mode = "play"
	var themes := {}
	for n in levels.count():
		var theme: String = levels.get_level(n)["theme"]
		if themes.has(theme):
			continue
		themes[theme] = true
		levels.current = n
		levels.sandbox_unlocked = n
		for species: String in Paysages.lire(theme)["arbres"]:
			var rng := RandomNumberGenerator.new()
			_check(Vegetation.essence(theme, rng) != "", "arbres de « %s » (%s)" % [theme, species])
		var m = load("res://scenes/main.tscn").instantiate()
		m.show_intro = false
		m.auto_waves = false
		root.add_child(m)
		await process_frame
		_check(_flat(m), "sol plat sous les tours et la route, paysage « %s »" % theme)
		m.free()
		await process_frame
	_check(themes.size() == 10, "10 paysages dans la campagne")


func _flat(m) -> bool:
	for x in m.COLS:
		for y in m.ROWS:
			var t := Vector2i(x, y)
			if not (m.can_build(t) or m.path_tiles.has(t)):
				continue
			for d: Vector2 in [Vector2(0.5, 0.5), Vector2(0.15, 0.15), Vector2(0.85, 0.85)]:
				if absf(m.terrain.hauteur(x + d.x, y + d.y) - m.GROUND_Y) > 0.06:
					print("   case ", t, " : hauteur ", m.terrain.hauteur(x + d.x, y + d.y))
					return false
	return true
