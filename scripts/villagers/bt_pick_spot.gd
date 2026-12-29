## Action LimboAI : choisit un coin tranquille où se promener.
extends BTAction


func _tick(_delta: float) -> Status:
	agent.spot = agent.village.random_spot(agent.random())
	return SUCCESS
