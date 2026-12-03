## Test automatique : joue des parties complètes sans affichage.
## Lancement : godot --headless --fixed-fps 60 -s tests/simulate.gd
##  - scénario 1 : aucune tour, la partie doit être perdue ;
##  - scénario 2 : un joueur simple construit et améliore, il doit gagner.
extends SceneTree

const GameData := preload("res://scripts/game_data.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _new_game():
	paused = false
	Engine.time_scale = 1.0
	var m = load("res://scenes/main.tscn").instantiate()
	m.show_intro = false
	root.add_child(m)
	await process_frame
	return m


func _play(m, bot: bool) -> void:
	var frames := 0
	while not m.game_over and frames < 60 * 60 * 30:
		if bot and not m.wave_running:
			_spend(m)
		if m.can_start_wave():
			m.start_next_wave()
		await process_frame
		frames += 1


## Stratégie simple : suivre un plan de construction, sinon améliorer la tour la moins chère.
func _spend(m) -> void:
	var plan := ["archer", "archer", "archer", "pikemen", "catapult", "poison", "archer", "pikemen", "catapult", "poison", "archer", "catapult", "pikemen", "poison"]
	var spots := _best_spots(m)
	while true:
		var n: int = m.towers.size()
		if n < plan.size() and not spots.is_empty() and m.gold >= int(GameData.TOWERS[plan[n]]["cost"]):
			m.try_build(spots.pop_front(), plan[n])
			continue
		var best = null
		for tw in m.towers.values():
			if tw.can_upgrade() and (best == null or tw.upgrade_cost() < best.upgrade_cost()):
				best = tw
		# On garde de quoi construire la prochaine tour du plan tant qu'il en reste à poser.
		if best != null and m.gold >= best.upgrade_cost() and (n >= plan.size() or m.towers.size() >= 4):
			m.select_tower(best)
			m.upgrade_selected()
			continue
		break


func _best_spots(m) -> Array:
	var scored: Array = []
	for x in m.COLS:
		for y in m.ROWS:
			var t := Vector2i(x, y)
			if not m.can_build(t):
				continue
			var n := 0
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					if m.path_tiles.has(t + Vector2i(dx, dy)):
						n += 1
			scored.append([n, t])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	return scored.map(func(s): return s[1])


func _check(cond: bool, msg: String) -> void:
	print(("OK    " if cond else "ÉCHEC ") + msg)
	if not cond:
		failures += 1


func _run() -> void:
	var m = await _new_game()
	_check(m.gold == GameData.START_GOLD and m.lives == GameData.START_LIVES, "état initial")
	_check(not m.can_build(Vector2i(2, 3)), "impossible de construire sur le chemin")
	_check(m.try_build(Vector2i(3, 3), "archer"), "construction d'une tour d'archers")
	_check(m.gold == GameData.START_GOLD - 70, "l'or est débité")
	m.select_tower(m.towers[Vector2i(3, 3)])
	m.upgrade_selected()
	_check(m.towers[Vector2i(3, 3)].level == 1 and m.gold == GameData.START_GOLD - 135, "amélioration de la tour")
	m.sell_selected()
	await process_frame
	_check(m.towers.is_empty() and m.gold == GameData.START_GOLD - 135 + int(135 * 0.7), "revente de la tour")
	# Le poison de l'alchimiste ignore l'armure : 10 dégâts/s pendant 1 s sur un chevalier (armure 7).
	var knight = load("res://scripts/enemy.gd").new()
	knight.setup("knight", 1.0, m.path_points, m)
	m.add_child(knight)
	knight.speed = 0.0
	var hp0: float = knight.hp
	knight.apply_poison(10.0, 1.0)
	for i in 70:
		await process_frame
	_check(absf((hp0 - knight.hp) - 10.0) < 0.5 and not knight.is_poisoned(), "le poison ignore l'armure (%.1f dégâts)" % (hp0 - knight.hp))
	m.queue_free()
	await process_frame

	m = await _new_game()
	await _play(m, false)
	_check(m.game_over and not m.victory, "sans tour : défaite (vague %d)" % m.wave_index)
	m.queue_free()
	await process_frame

	m = await _new_game()
	await _play(m, true)
	_check(m.game_over and m.victory, "avec le joueur automatique : victoire (vies %d, vague %d, %d tours)" % [m.lives, m.wave_index, m.towers.size()])
	m.queue_free()
	paused = false
	print("Terminé : %d échec(s)" % failures)
	quit(1 if failures > 0 else 0)
