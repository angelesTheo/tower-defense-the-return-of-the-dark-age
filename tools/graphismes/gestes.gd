## Range les gestes calculés par gestes.py dans une texture que le jeu peut lire.
## Lancement : godot --headless --path . -s tools/graphismes/gestes.gd -- dossier_de_gestes.py
extends SceneTree

const SORTIE := "res://assets/models/personnages/gestes.res"


func _initialize() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dossier.path_join("gestes.json")))
	var pixels := FileAccess.get_file_as_bytes(dossier.path_join("gestes.bin"))
	var image := Image.create_from_data(int(infos["largeur"]), int(infos["hauteur"]), false, Image.FORMAT_RGBAF, pixels)
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta("gestes", infos["gestes"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SORTIE.get_base_dir()))
	var erreur := ResourceSaver.save(texture, SORTIE, ResourceSaver.FLAG_COMPRESS)
	print("gestes : ", image.get_size(), " ", error_string(erreur))
	quit()
