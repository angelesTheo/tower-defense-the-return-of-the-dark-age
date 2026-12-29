## Action LimboAI : marche vers le coin choisi, ou court jusqu'à la porte du château.
extends BTAction

@export var fleeing := false

var _found := false


func _init(p_fleeing := false) -> void:
	fleeing = p_fleeing


func _enter() -> void:
	_found = agent.go_to(agent.village.gate if fleeing else agent.spot)


func _tick(delta: float) -> Status:
	if not _found:
		# Déjà à la porte, ou enfermé entre des tours : inutile d'insister.
		return SUCCESS if fleeing else FAILURE
	return SUCCESS if agent.advance(delta, fleeing) else RUNNING
