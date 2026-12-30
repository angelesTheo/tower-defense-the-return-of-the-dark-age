## Vérifie que le jeu se ferme même si des matières sont encore en préparation (voir scripts/sortie.gd).
## Lancement : godot --headless --path . -s tests/sortie_test.gd
extends SceneTree

const DELAI := 15.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if "quitter" in OS.get_cmdline_user_args():
		_quitter_en_plein_travail()
		return
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/sortie_test.gd",
			"--", "quitter"]
	var jeu := OS.create_process(OS.get_executable_path(), args)
	var fin := Time.get_ticks_msec() + int(DELAI * 1000)
	while OS.is_process_running(jeu) and Time.get_ticks_msec() < fin:
		await create_timer(0.1).timeout
	var fige := OS.is_process_running(jeu)
	if fige:
		OS.kill(jeu)
	print("ECHEC " if fige else "OK    ", "le jeu se ferme pendant une préparation en arrière-plan")
	quit(int(fige))


## Imite un joueur qui ferme la fenêtre au tout premier chargement.
func _quitter_en_plein_travail() -> void:
	for i in 12:
		WorkerThreadPool.add_task(OS.delay_msec.bind(150), false)
	quit()
