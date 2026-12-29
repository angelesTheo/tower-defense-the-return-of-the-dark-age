## Convertit les effets Effekseer (assets/effects/*.efkefc) en ressources .res lues par le jeu.
## Remplace le module d'import de l'extension, qui fait planter l'éditeur Godot 4.8 (Effekseer 1.80.5.1).
## Lancement (avec un écran) : godot --path . -s tools/bake_effects.gd
extends SceneTree

const DIR := "res://assets/effects/"


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for file in DirAccess.get_files_at(DIR):
		if file.get_extension() != "efkefc":
			continue
		var effect: Resource = ClassDB.instantiate("EffekseerEffect")
		effect.call("import", DIR + file, true)
		var out := DIR + file.get_basename() + ".res"
		print(out, " : ", error_string(ResourceSaver.save(effect, out, ResourceSaver.FLAG_COMPRESS)))
	quit()
