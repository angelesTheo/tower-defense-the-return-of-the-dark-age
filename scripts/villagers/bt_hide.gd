## Action LimboAI : à l'abri dans le château tant que dure le danger.
extends BTAction


func _enter() -> void:
	agent.visible = false


func _exit() -> void:
	agent.visible = true


func _tick(_delta: float) -> Status:
	return RUNNING if agent.village.danger() else SUCCESS
