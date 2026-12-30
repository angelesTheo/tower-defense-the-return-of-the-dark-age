## Prend des captures d'un ou plusieurs niveaux, pour juger le rendu ou illustrer le README.
## Lancement (sous Linux sans écran, ajouter « xvfb-run -a » devant) :
##   godot --path . --fixed-fps 60 -s tools/capture.gd -- level=0 out=/tmp/carte.png towers=1 secs=12
## Options : level (0 à 99, ou plusieurs : 0,14,23), size=1920x1080, towers=1 (pose des tours),
## tier=0..2 (leur niveau), wave (première vague lancée), secs (durée simulée avant la photo),
## cam=x,z,distance,angle,cap (gros plan, ou plusieurs séparés par « + »), hud=1 (garde l'interface),
## ennemis=wolf,boar… (posés le long de la route, tous les "pas" mètres depuis "depart"),
## fiche=mage (choisit une tour posée de ce type), pose=mage (tour prête à construire),
## qualite=0..2 (voir qualite.gd), regle=soleil_force:2.5,contraste:1.1 (essaie d'autres valeurs du
## paysage, voir paysages.gd).
## Avec plusieurs niveaux ou plusieurs vues, leur numéro s'ajoute au nom de l'image.
extends SceneTree

const ORDER := ["archer", "pikemen", "catapult", "poison", "mage", "bombard", "trebuchet", "banner"]

var opts := {"level": "0", "out": "/tmp/capture.png", "size": "1280x720", "towers": "0", "tier": "1",
	"wave": "0", "secs": "0", "hud": "0", "cam": "", "regle": "", "qualite": "2",
	"ennemis": "", "pas": "1.0", "depart": "2.0", "fiche": "", "pose": ""}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opts[kv[0]] = kv[1]
	load("res://scripts/achievements.gd").sandbox = true
	var qualite = load("res://scripts/qualite.gd")
	qualite.surveille = false
	qualite.cran = int(opts["qualite"])
	_run.call_deferred()


func _run() -> void:
	var size: PackedStringArray = opts["size"].split("x")
	var px := Vector2i(int(size[0]), int(size[1]))
	DisplayServer.window_set_size(px)
	root.size = px
	var niveaux: PackedStringArray = opts["level"].split(",")
	for n in niveaux:
		var nom: String = opts["out"].get_basename() + ("_" + n if niveaux.size() > 1 else "")
		await _photographier(int(n), nom)
	quit()


## Pendant la simulation, rien n'est dessiné (sous Vulkan, seule la 3D est coupée : sans aucun dessin,
## chaque image attendrait 30 ms).
func _dessiner(oui: bool) -> void:
	if RenderingServer.get_current_rendering_driver_name() == "vulkan":
		root.disable_3d = not oui
	else:
		RenderingServer.render_loop_enabled = oui


func _photographier(niveau: int, nom: String) -> void:
	_dessiner(false)
	var levels = load("res://scripts/levels.gd")
	levels.current = niveau
	var paysage: Dictionary = load("res://scripts/decor/paysages.gd").lire(levels.to_play()["theme"])
	for r in opts["regle"].split(",", false):
		paysage[r.get_slice(":", 0)] = str_to_var(r.get_slice(":", 1).replace(";", ","))
	var hud_script = load("res://scripts/hud.gd")
	hud_script.start_mode = "play"
	var m = load("res://scenes/main.tscn").instantiate()
	m.show_intro = false
	root.add_child(m)
	await process_frame
	m.auto_waves = false
	# Sans carte graphique, dessiner l'interface coûte cher : on ne la montre que pour la photo.
	m.hud.visible = false
	if int(opts["towers"]) > 0:
		_place_towers(m)
	if int(opts["wave"]) > 0 or float(opts["secs"]) > 0.0:
		m.wave_index = maxi(0, int(opts["wave"]) - 1)
		m.start_next_wave()
	var kinds: PackedStringArray = opts["ennemis"].split(",", false)
	for i in kinds.size():
		var e = m._spawn_enemy(kinds[i], 0)
		e.advance((float(opts["depart"]) + float(opts["pas"]) * (kinds.size() - 1 - i)) * m.TILE)
	for i in int(float(opts["secs"]) * 60.0):
		await process_frame
	print("simulé à ", Time.get_ticks_msec() / 1000, " s")
	m.cancel_actions()
	for tw in m.towers.values():
		if tw.kind == opts["fiche"]:
			m.select_tower(tw)
	if opts["pose"] != "":
		m.select_build(opts["pose"])
	m.hud.visible = opts["hud"] != "0"
	m.reperes.visible = opts["hud"] != "0"
	_dessiner(true)
	var vues: PackedStringArray = opts["cam"].split("+")
	for v in vues.size():
		if vues[v] != "":
			_cadrer(m.camera, vues[v].split(","))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var fichier := nom + ("_%d" % (v + 1) if vues.size() > 1 else "") + ".png"
		root.get_texture().get_image().save_png(fichier)
		print("capture ", fichier, " ", px_text(), " à ", Time.get_ticks_msec() / 1000, " s")
	m.free()
	await process_frame


func px_text() -> String:
	return "%dx%d" % [root.size.x, root.size.y]


func _cadrer(camera: Camera3D, c: PackedStringArray) -> void:
	var target := Vector3(float(c[0]), 0.4, float(c[1]))
	var pitch := deg_to_rad(float(c[3]) if c.size() > 3 else 45.0)
	var yaw := deg_to_rad(float(c[4]) if c.size() > 4 else 0.0)
	camera.h_offset = 0.0
	camera.near = 0.5
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.look_at_from_position(target + dir * float(c[2]), target)


## Une tour de chaque type, réparties sur les meilleures cases près du chemin.
func _place_towers(m) -> void:
	m.gold = 100000
	var spots: Array = []
	for x in m.COLS:
		for y in m.ROWS:
			var t := Vector2i(x, y)
			if not m.can_build(t):
				continue
			var near := 0
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					near += 1 if m.path_tiles.has(t + Vector2i(dx, dy)) else 0
			if near > 0:
				spots.append([near, t])
	spots.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1].x * 31 % 17 < b[1].x * 31 % 17))
	var done: Array = []
	var k := 0
	for s in spots:
		if k >= ORDER.size() * int(opts["towers"]):
			break
		var t: Vector2i = s[1]
		if done.any(func(o): return absi(o.x - t.x) + absi(o.y - t.y) < 2):
			continue
		var kind: String = ORDER[k % ORDER.size()]
		var tw = load("res://scripts/tower.gd").new()
		tw.setup(kind, m, t)
		m._units.add_child(tw)
		m.towers[t] = tw
		for n in m.tile_decor.get(t, []):
			n.queue_free()
		m.tile_decor.erase(t)
		for u in int(opts["tier"]):
			tw.upgrade(0)
		done.append(t)
		k += 1
	m.gold = 385  # une bourse plausible sur la photo
