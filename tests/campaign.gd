## Équilibrage de la campagne : le joueur automatique de simulate.gd joue
## chaque niveau et doit le gagner.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/campaign.gd [-- premier dernier]
extends "res://tests/simulate.gd"

const Levels := preload("res://scripts/levels.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 0
	var last := int(args[1]) if args.size() > 1 else Levels.count() - 1
	for i in range(first, last + 1):
		Levels.current = i
		var m = await _new_game()
		Engine.time_scale = float(args[2]) if args.size() > 2 else 1.0
		await _play(m, true)
		_check(m.game_over and m.victory, "niveau %2d %-28s vies %2d/%d, vague %d/%d, %d tours" % [i + 1, m.level["title"], m.lives, m.level["lives"], m.wave_index, m.total_waves(), m.towers.size()])
		m.queue_free()
		await process_frame
	print("Terminé : %d échec(s)" % failures)
	quit(1 if failures > 0 else 0)
