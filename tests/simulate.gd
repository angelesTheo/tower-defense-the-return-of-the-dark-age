## Test automatique : joue des parties complètes sans affichage.
## Lancement : godot --headless --fixed-fps 60 -s tests/simulate.gd
##  - scénario 1 : aucune tour, la partie doit être perdue ;
##  - scénario 2 : un joueur simple construit et améliore, il doit gagner.
extends SceneTree

const GameData := preload("res://scripts/game_data.gd")
const Levels := preload("res://scripts/levels.gd")

var failures := 0


func _initialize() -> void:
	# Les tests ne touchent pas à la sauvegarde du joueur.
	load("res://scripts/achievements.gd").sandbox = true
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
	var plan := ["pikemen", "archer", "archer", "pikemen", "catapult", "poison", "archer", "pikemen", "catapult",
			"poison", "archer", "catapult", "pikemen", "poison"]
	# On saute les tours pas encore débloquées à ce niveau.
	plan = plan.filter(func(k): return m.tower_available(k))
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


## Emplacements classés comme le ferait un joueur attentif : près des virages et des
## jonctions, en répartissant les tours entre les chemins quand il y a plusieurs entrées.
func _best_spots(m) -> Array:
	var lane_tiles: Array = []
	for pts in m.level["lanes"]:
		var tiles := {}
		for t in Levels.polyline_tiles(pts):
			tiles[t] = true
		lane_tiles.append(tiles)
	var cands: Array = []
	for x in m.COLS:
		for y in m.ROWS:
			var t := Vector2i(x, y)
			if m.can_build(t):
				cands.append([t, _coverage(t, lane_tiles)])
	var covered: Array = []
	covered.resize(lane_tiles.size())
	covered.fill(0.0)
	for t in m.towers.keys():
		var cov := _coverage(t, lane_tiles)
		for k in cov.size():
			covered[k] += cov[k]
	var order: Array = []
	while not cands.is_empty() and order.size() < 16:
		var best := -1
		var best_score := -1.0
		for ci in cands.size():
			var cov: Array = cands[ci][1]
			var score := 0.0
			for k in cov.size():
				score += cov[k] / (1.0 + covered[k] / 8.0)
			if score > best_score:
				best_score = score
				best = ci
		var pick: Array = cands[best]
		cands.remove_at(best)
		for k in pick[1].size():
			covered[k] += pick[1][k]
		order.append(pick[0])
	return order


## Nombre de cases de chaque chemin à portée (5 x 5) d'un emplacement.
func _coverage(t: Vector2i, lane_tiles: Array) -> Array:
	var cov: Array = []
	for tiles in lane_tiles:
		var n := 0.0
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				if tiles.has(t + Vector2i(dx, dy)):
					n += 1.0
		cov.append(n)
	return cov


func _check(cond: bool, msg: String) -> void:
	print(("OK    " if cond else "ÉCHEC ") + msg)
	if not cond:
		failures += 1


func _run() -> void:
	var m = await _new_game()
	_check(m.gold == GameData.START_GOLD and m.lives == GameData.START_LIVES, "état initial")
	_check(not m.can_build(Vector2i(2, 3)), "impossible de construire sur le chemin")
	var announced := 0
	for n in m.next_wave_foes().values():
		announced += n
	m.start_next_wave()
	_check(announced > 0 and announced == m._spawn_queue.size(), "la vague annoncée est celle qui arrive")
	for hint in GameData.Bestiary.WAVE_HINTS:
		for tower in GameData.TOWERS.values():
			_check(not hint[1].to_lower().contains(tower["name"].to_lower()), "l'indice (%s) ne nomme pas la tour %s"
					% [hint[0], tower["name"]])
	m.queue_free()
	await process_frame
	# En vitesse x1, x2 ou x3, une seconde réelle retire une seconde à l'attente (60 images par seconde).
	for speed in [1.0, 2.0, 3.0]:
		m = await _new_game()
		Engine.time_scale = speed
		await process_frame
		var before: float = m.wave_countdown
		for i in 60:
			await process_frame
		_check(absf(before - m.wave_countdown - 1.0) < 0.05, "vitesse x%d : l'attente des vagues n'accélère pas (%.2f s)"
				% [int(speed), before - m.wave_countdown])
		m.queue_free()
		await process_frame
	m = await _new_game()
	_check(not m.try_build(Vector2i(3, 3), "archer"), "pas d'archers au niveau 1 (ils arrivent au niveau 3)")
	_check(m.try_build(Vector2i(3, 3), "pikemen"), "construction de piquiers")
	_check(m.gold == GameData.START_GOLD - 90, "l'or est débité")
	m.select_tower(m.towers[Vector2i(3, 3)])
	m.upgrade_selected()
	_check(m.towers[Vector2i(3, 3)].level == 1 and m.gold == GameData.START_GOLD - 170, "amélioration de la tour")
	m.sell_selected()
	await process_frame
	_check(m.towers.is_empty() and m.gold == GameData.START_GOLD - 170 + int(170 * 0.7), "revente de la tour")
	# Le poison de l'alchimiste ignore l'armure : 10 dégâts/s pendant 1 s sur un chevalier (armure 7).
	var knight = load("res://scripts/enemy.gd").new()
	knight.setup("knight", 1.0, m.path_points, m)
	m.add_child(knight)
	knight.speed = 0.0
	var hp0: float = knight.hp
	knight.apply_poison(10.0, 1.0)
	for i in 70:
		await process_frame
	_check(absf((hp0 - knight.hp) - 10.0) < 0.5 and not knight.is_poisoned(),
			"le poison ignore l'armure (%.1f dégâts)" % (hp0 - knight.hp))
	m.queue_free()
	await process_frame

	m = await _new_game()
	await _play(m, false)
	_check(m.game_over and not m.victory, "sans tour : défaite (vague %d)" % m.wave_index)
	m.queue_free()
	await process_frame

	m = await _new_game()
	await _play(m, true)
	_check(m.game_over and m.victory, "avec le joueur automatique : victoire (vies %d, vague %d, %d tours)" % [m.lives,
			m.wave_index, m.towers.size()])
	m.queue_free()
	paused = false
	print("Terminé : %d échec(s)" % failures)
	quit(1 if failures > 0 else 0)
