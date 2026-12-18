## Équilibrage de la campagne : le joueur automatique de simulate.gd joue
## chaque niveau et doit le gagner.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/campaign.gd [-- premier dernier vitesse pv types série]
## « pv » multiplie les points de vie des ennemis : sert à mesurer la marge du joueur
## (plus le bot gagne encore avec des ennemis renforcés, plus le niveau est facile).
extends "res://tests/simulate.gd"

const Levels := preload("res://scripts/levels.gd")
const SmartBot := preload("res://tests/smart_bot.gd")
const STARS_PER_LEVEL := 2.5


## Le joueur de référence (smart_bot.gd) dépense son or à tout moment, même pendant
## les vagues, et lance la vague suivante dès que la précédente est repoussée.
func _play(m, _bot: bool) -> void:
	var frames := 0
	while not m.game_over and frames < 60 * 60 * 30:
		if SmartBot.allowed == ["simple"]:
			# Joueur « moyen » de simulate.gd : plan de construction fixe, entre les vagues.
			if not m.wave_running:
				_spend(m)
		elif frames % 15 == 0:
			SmartBot.spend(m)
		if m.can_start_wave():
			m.start_next_wave()
		await process_frame
		frames += 1


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 0
	var last := int(args[1]) if args.size() > 1 else Levels.count() - 1
	# 5e argument : types de tours autorisés, séparés par des virgules (ex. "archer").
	if args.size() > 4 and args[4] != "all":
		SmartBot.allowed = Array(args[4].split(","))
	# 6e argument : série de tirages aléatoires (coups critiques, étourdissements…).
	var series := int(args[5]) if args.size() > 5 else 0
	load("res://scripts/achievements.gd").sandbox = true
	for i in range(first, last + 1):
		Levels.current = i
		# Le bot joue avec les tours et les compétences qu'aurait un bon joueur arrivé ici :
		# niveaux précédents terminés, environ 2,5 étoiles par niveau dépensées en compétences.
		Levels.sandbox_unlocked = i
		SmartBot.buy_skills(int(STARS_PER_LEVEL * i))
		var base_mult: float = Levels.get_level(i)["hp_mult"]
		if args.size() > 3:
			Levels.get_level(i)["hp_mult"] = base_mult * float(args[3])
		# Mêmes tirages pour un niveau donné, quel que soit l'ordre des niveaux joués.
		seed(1000 + 37 * i + 7919 * series)
		var m = await _new_game()
		Engine.time_scale = float(args[2]) if args.size() > 2 else 1.0
		await _play(m, true)
		var kit := ""
		for tw in m.towers.values():
			kit += " %s%d" % [tw.kind.substr(0, 2), tw.level + 1]
		_check(m.game_over and m.victory, "niveau %2d %-28s vies %2d/%d, vague %d/%d, %d tours :%s" % [i + 1, m.level["title"], m.lives, m.level["lives"], m.wave_index, m.total_waves(), m.towers.size(), kit])
		Levels.get_level(i)["hp_mult"] = base_mult
		m.queue_free()
		await process_frame
	print("Terminé : %d échec(s)" % failures)
	quit(1 if failures > 0 else 0)
