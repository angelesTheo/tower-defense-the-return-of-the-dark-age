## Vérifie que les 3 étoiles (voir Levels.THREE_STARS_LIVES) sont à la portée du joueur, niveau par niveau.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/stars.gd -- mode premier dernier séries étoiles fichier
##  mode : « reference » (smart_bot.gd, toutes ses stratégies : est-ce faisable ?), un profil de
##  human_bot.gd (debutant, moyen, habitue : un humain y arrive-t-il en 10 essais ?) ou
##  « campagne-<profil> » : un seul joueur, numéro « séries », enchaîne les niveaux en rejouant
##  chacun jusqu'aux 3 étoiles, avec les étoiles qu'il a vraiment gagnées ;
##  séries : tirages aléatoires par stratégie, ou nombre de joueurs simulés ;
##  étoiles : étoiles gagnées par niveau précédent, déjà dépensées en compétences (2 par défaut) ;
##  fichier : résultats, une partie par ligne en JSON.
extends "res://tests/human_campaign.gd"

const Campaign := preload("res://tests/campaign.gd")
const SmartBot := preload("res://tests/smart_bot.gd")
const TRIES := 10
const REFERENCE_SPEED := 3.0

var _out: FileAccess


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if args.size() > 0 else "reference"
	var first := int(args[1]) if args.size() > 1 else 0
	var last := int(args[2]) if args.size() > 2 else Levels.count() - 1
	var series := int(args[3]) if args.size() > 3 else 2
	var per_level := float(args[4]) if args.size() > 4 else 2.0
	if args.size() > 5:
		DirAccess.make_dir_recursive_absolute(args[5].get_base_dir())
		_out = FileAccess.open(args[5], FileAccess.WRITE)
	if mode.begins_with("campagne-"):
		await _campaign(mode.trim_prefix("campagne-"), series, first, last, per_level)
		quit(0)
		return
	for i in range(first, last + 1):
		Levels.current = i
		Levels.sandbox_unlocked = i
		for n in series:
			if mode == "reference":
				await _reference(i, n, int(per_level * i))
			else:
				await _human(mode, i, n, per_level)
	quit(0)


## Toutes les stratégies du joueur de référence ; la partie s'arrête dès que les 3 étoiles sont perdues.
func _reference(i: int, n: int, budget: int) -> void:
	for plan in Campaign.STRATEGIES:
		SmartBot.saves = plan[1]
		SmartBot.allowed = GameData.TOWER_ORDER.filter(func(k: String) -> bool: return not plan[2].has(k))
		SmartBot.buy_skills(budget)
		seed(1000 + 37 * i + 7919 * n)
		var m = await super._new_game()
		Engine.time_scale = REFERENCE_SPEED
		var frames := 0
		while not m.game_over and m.lives >= m.level["star_lives"] and frames < MAX_FRAMES:
			if frames % 10 == 0:
				SmartBot.spend(m)
			if m.can_start_wave():
				m.start_next_wave()
			await process_frame
			frames += 1
		_note(m, {"mode": "reference", "player": n, "level": i + 1, "plan": plan[0], "budget": budget})
		m.queue_free()
		await process_frame


## Étoiles déjà gagnées et dépensées avant le niveau « i » : « per_level » par niveau en moyenne,
## même si le nombre n'est pas entier.
func _give_stars(human, i: int, per_level: float, used: Dictionary) -> void:
	Achievements._data().clear()
	Skills.clear_cache()
	for k in i:
		Levels.sandbox_unlocked = k + 1
		Achievements._data().set_value("etoiles", "n%d" % k, int(per_level * (k + 1)) - int(per_level * k))
		human.spend_stars(used)


## Un joueur humain simulé qui arrive au niveau « i » avec « per_level » étoiles par niveau.
func _human(profile: String, i: int, n: int, per_level: float) -> void:
	var human := HumanBot.new(profile, hash("%s-%d-%d" % [profile, n, i]))
	var used := {}
	_give_stars(human, i, per_level, used)
	await _until_perfect(human, profile, i, n, used)


## Un joueur humain simulé qui enchaîne les niveaux et garde ses étoiles et son expérience.
func _campaign(profile: String, n: int, first: int, last: int, per_level: float) -> void:
	var human := HumanBot.new(profile, hash("%s-%d" % [profile, n]))
	var used := {}
	_give_stars(human, first, per_level, used)
	for i in range(first, last + 1):
		await _until_perfect(human, profile, i, n, used)


## Recommence le niveau jusqu'aux 3 étoiles, TRIES essais au plus. Le joueur apprend de chaque
## partie où il a perdu des vies, gagnée ou non.
func _until_perfect(human, profile: String, i: int, n: int, used: Dictionary) -> void:
	Levels.current = i
	Levels.sandbox_unlocked = i
	human.new_level()
	for attempt in TRIES:
		human.spend_stars(used)
		seed(hash([profile, n, i, attempt]))
		var m = await super._new_game()
		human.start(m)
		var frames := 0
		while not m.game_over and frames < MAX_FRAMES:
			human.tick(1.0 / FPS)
			await process_frame
			frames += 1
		for tw in m.towers.values():
			used[tw.kind] = used.get(tw.kind, 0) + 1
		var perfect := _three_stars(m)
		_note(m, {"mode": profile, "player": n, "level": i + 1, "attempt": attempt + 1,
				"stars": Achievements.total_stars(),
				"leaks": human.stats["leaks"].duplicate(), "leak_waves": human.stats["leak_waves"].duplicate()})
		m.queue_free()
		await process_frame
		if perfect:
			break
		human.remember_defeat()


func _three_stars(m) -> bool:
	return m.victory and m.lives >= m.level["star_lives"]


func _note(m, line: Dictionary) -> void:
	var kit := {}
	for tw in m.towers.values():
		kit[tw.kind] = kit.get(tw.kind, 0) + 1
	line.merge({"won": m.victory, "lives": m.lives, "max": m.level["lives"],
			"star_lives": m.level["star_lives"], "wave": m.wave_index,
			"waves": m.total_waves(), "towers": kit, "gold": m.gold})
	if _out:
		_out.store_line(JSON.stringify(line))
		_out.flush()
	var perfect := _three_stars(m)
	print("%s niveau %3d vies %2d/%d, vague %d/%d %s" % ["PARFAIT" if perfect else "-------",
			line["level"], m.lives, m.level["lives"], m.wave_index, m.total_waves(),
			line.get("plan", line.get("attempt"))])
