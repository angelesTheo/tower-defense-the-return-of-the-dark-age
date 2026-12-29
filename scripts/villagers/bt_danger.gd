## Condition LimboAI : une vague est en cours.
extends BTCondition


func _tick(_delta: float) -> Status:
	return SUCCESS if agent.village.danger() else FAILURE
