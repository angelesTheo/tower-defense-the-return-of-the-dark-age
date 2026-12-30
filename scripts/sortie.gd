## Ferme le jeu proprement. Godot 4.8 se fige en quittant si des matières attendent encore d'être
## préparées pour la carte graphique (premier chargement) : on laisse d'abord passer cette file.
extends Node


## Chargé avec le jeu (autoload), ce nœud n'est retiré qu'à la fermeture. La file est servie dans
## l'ordre : quand cette tâche vide est finie, toutes celles d'avant ont été prises en charge.
func _exit_tree() -> void:
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func() -> void: pass, false))
