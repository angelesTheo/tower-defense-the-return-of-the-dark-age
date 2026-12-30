## Vérifie les outils ajoutés au jeu : débris (Jolt), villageois (LimboAI et Recast), effets (Effekseer).
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/extensions_test.gd
extends SceneTree

const Efx := preload("res://scripts/efx.gd")

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("OK    " if ok else "ECHEC ", what)
	if not ok:
		_failed += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	load("res://scripts/achievements.gd").sandbox = true
	load("res://scripts/hud.gd").start_mode = "play"
	var levels := load("res://scripts/levels.gd")
	levels.current = 4
	levels.sandbox_unlocked = 4
	var m = load("res://scenes/main.tscn").instantiate()
	m.show_intro = false
	m.auto_waves = false
	root.add_child(m)
	current_scene = m
	await _frames(5)
	await _check_debris(m)
	await _check_villagers(m)
	_check_effects(m)
	print("Résultat : ", "tout est bon" if _failed == 0 else "%d échec(s)" % _failed)
	quit(mini(_failed, 1))


func _check_debris(m) -> void:
	_check(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics", "Jolt est le moteur physique")
	m.debris.planks(Vector3(5, m.GROUND_Y, 5), 10)
	_check(m.debris.count() == 10, "10 planches lancées")
	await _frames(55)
	var bodies: Array = m.debris.get_children().filter(func(n): return n is RigidBody3D)
	_check(bodies.size() == 10 and bodies.all(func(b): return b.position.y > m.GROUND_Y - 0.05 and b.position.y < 1.0),
			"les planches retombent et restent sur le sol")
	m.debris.stones(Vector3(5, m.GROUND_Y, 5), 200)
	_check(m.debris.count() == m.debris.MAX_PIECES, "nombre de débris plafonné")
	await _frames(120)
	_check(m.debris.count() == 0, "les débris disparaissent")


func _check_villagers(m) -> void:
	_check(ClassDB.class_exists("BTPlayer"), "LimboAI est chargé")
	if not ClassDB.class_exists("BTPlayer"):
		return
	var village = load("res://scripts/villagers/villagers.gd").new()
	m.add_child(village)
	village.setup(m)
	var people: Array = village.get_children()
	_check(people.size() == village.COUNT, "%d villageois" % village.COUNT)
	var on_ground := true
	var moved := false
	for i in 900:
		await process_frame
		for v in people:
			var t := Vector2i(floori(v.position.x), floori(v.position.z))
			on_ground = on_ground and m.in_map(t) and not m.blocked.has(t)
			moved = moved or v.position.distance_to(village.gate) > 1.0
	_check(moved, "ils se promènent")
	_check(on_ground, "ils évitent l'eau, le décor et le château")
	# Une tour posée sur leur chemin est contournée.
	var from: Vector3 = village.gate
	var spot := Vector2i(-1, -1)
	for t in _free_tiles_near(m, from):
		spot = t
		break
	m.gold = 9999
	_check(m.try_build(spot, "pikemen"), "tour posée près de la porte")
	# Le moteur met la carte des passages à jour en arrière-plan : on lui laisse jusqu'à deux secondes.
	var target: Vector3 = m.tile_3d(spot)
	var closed := false
	var limit := Time.get_ticks_msec() + 2000
	while not closed and Time.get_ticks_msec() < limit:
		await _frames(1)
		var path: PackedVector3Array = village.path_to(from, target)
		closed = path.is_empty() or Vector2i(floori(path[-1].x), floori(path[-1].z)) != spot
	_check(closed, "la case de la tour est fermée")
	m.start_next_wave()
	await _frames(600)
	_check(people.all(func(v): return not v.visible), "ils s'abritent pendant la vague")
	m.wave_running = false
	await _frames(30)
	_check(people.all(func(v): return v.visible), "ils ressortent après la vague")
	village.queue_free()


func _free_tiles_near(m, pos: Vector3) -> Array:
	var home := Vector2i(floori(pos.x), floori(pos.z))
	var out := []
	for x in range(-3, 4):
		for y in range(-3, 4):
			if m.can_build(home + Vector2i(x, y)):
				out.append(home + Vector2i(x, y))
	return out


func _check_effects(m) -> void:
	_check(ClassDB.class_exists("EffekseerEmitter3D"), "Effekseer est chargé")
	for effect in Efx.DURATION:
		_check(load(Efx.DIR + effect + ".res") != null, "effet « %s » lisible" % effect)
	_check(Efx.play(m, "impact", Vector3.ZERO) == null, "sans écran, aucun effet n'est joué")
