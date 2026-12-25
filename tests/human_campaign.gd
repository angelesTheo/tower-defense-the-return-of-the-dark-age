## Joue la campagne comme un humain (voir human_bot.gd) : à la souris, avec ses hésitations,
## ses erreurs, ses propres étoiles, et plusieurs essais par niveau.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/human_campaign.gd
##     [-- profil joueur premier dernier essais fichier]
##  profil : debutant, moyen ou habitue ; joueur : numéro (change tous ses tirages) ;
##  essais : 10 par défaut. Comme dans le jeu, on ne passe pas un niveau sans le gagner : à partir
##  du 3e échec, le joueur retourne gagner une étoile manquante sur un niveau déjà terminé.
##  fichier : résultats, une partie par ligne en JSON (à résumer avec tools/human_report.py).
extends "res://tests/simulate.gd"

const HumanBot := preload("res://tests/human_bot.gd")
const Achievements := preload("res://scripts/achievements.gd")
const Skills := preload("res://scripts/skills.gd")

const FPS := 60.0
const MAX_FRAMES := 60 * 60 * 40

## Nombre d'échecs à partir duquel le joueur va regagner des étoiles (hypothèse).
const REPLAY_AFTER := 3

var _screen: SubViewport


## La partie se joue dans un écran virtuel : sans affichage, Godot ne suit pas la souris
## de la fenêtre principale, mais bien celle d'un SubViewport.
func _new_game():
	paused = false
	Engine.time_scale = 1.0
	if _screen == null:
		_screen = SubViewport.new()
		_screen.size = Vector2i(1280, 720)
		root.add_child(_screen)
	var m = load("res://scenes/main.tscn").instantiate()
	m.show_intro = false
	_screen.add_child(m)
	await process_frame
	return m


## Le joueur bloqué rejoue un niveau déjà gagné, celui où il lui manque le plus d'étoiles, et
## en obtient une de plus. Cette partie-là n'est pas simulée.
func _win_back_star(level: int) -> void:
	var worst := -1
	for i in level:
		var stars: int = Achievements.best_stars(i)
		if stars > 0 and stars < Achievements.MAX_STARS and (worst < 0 or stars < Achievements.best_stars(worst)):
			worst = i
	if worst >= 0:
		Achievements._data().set_value("etoiles", "n%d" % worst, Achievements.best_stars(worst) + 1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var profile := args[0] if args.size() > 0 else "moyen"
	var player := int(args[1]) if args.size() > 1 else 0
	var first := int(args[2]) if args.size() > 2 else 0
	var last := int(args[3]) if args.size() > 3 else Levels.count() - 1
	var tries := int(args[4]) if args.size() > 4 else 10
	var out: FileAccess = null
	if args.size() > 5:
		DirAccess.make_dir_recursive_absolute(args[5].get_base_dir())
		out = FileAccess.open(args[5], FileAccess.WRITE)
		if out == null:
			printerr("Impossible d'écrire les résultats dans %s" % args[5])
			quit(1)
			return
	var human := HumanBot.new(profile, hash("%s-%d" % [profile, player]))
	var used := {}
	# En partant du milieu de la campagne : deux étoiles par niveau précédent, déjà dépensées
	# au fil des niveaux pour que chaque tour connue ait ses compétences.
	for i in first:
		Levels.sandbox_unlocked = i + 1
		Achievements._data().set_value("etoiles", "n%d" % i, 2)
		human.spend_stars(used)
	for i in range(first, last + 1):
		Levels.current = i
		Levels.sandbox_unlocked = i
		human.new_level()
		var won := false
		for attempt in tries:
			human.spend_stars(used)
			seed(hash([profile, player, i, attempt]))
			var m = await _new_game()
			human.start(m)
			var frames := 0
			while not m.game_over and frames < MAX_FRAMES:
				human.tick(1.0 / FPS)
				await process_frame
				frames += 1
			won = m.victory
			var kit := {}
			for tw in m.towers.values():
				kit[tw.kind] = kit.get(tw.kind, 0) + 1
				used[tw.kind] = used.get(tw.kind, 0) + 1
			var line := {"profile": profile, "player": player, "level": i + 1, "attempt": attempt + 1, "won": won,
				"lives": m.lives, "wave": m.wave_index, "waves": m.total_waves(), "towers": kit,
				"stars": Achievements.total_stars(), "gold_end": m.gold, "timeout": not m.game_over}
			line.merge(human.stats)
			if out:
				out.store_line(JSON.stringify(line))
				out.flush()
			print("%s niveau %3d essai %d : vies %2d, vague %d/%d, %.0f s, %d tours" % ["GAGNÉ" if won else "PERDU", i + 1,
					attempt + 1, m.lives, m.wave_index, m.total_waves(), human.stats["seconds"], m.towers.size()])
			m.queue_free()
			await process_frame
			if won:
				break
			human.remember_defeat()
			if attempt + 1 >= REPLAY_AFTER:
				_win_back_star(i)
	quit(0)
