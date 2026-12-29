## Effets de lumière et de magie faits avec Effekseer (assets/effects). Purement visuels :
## si l'extension manque, ou sans affichage (tests), le jeu tourne pareil sans eux.
extends RefCounted

const DIR := "res://assets/effects/"

## Nombre d'effets joués en même temps : au-delà, l'image devient illisible et ralentit.
const MAX_PLAYING := 12
const GROUP := "efx"

## Durée de jeu de chaque effet (certains tournent en boucle), puis temps laissé aux dernières étincelles.
const DURATION := {"eclair": 0.7, "impact": 0.6, "amelioration": 1.1}
const FADE_OUT := 0.5

static var _effects := {}


static func available() -> bool:
	return DisplayServer.get_name() != "headless" and ClassDB.class_exists("EffekseerEmitter3D")


## Joue l'effet "name" sous "parent". Renvoie son nœud, ou null s'il n'a pas pu être joué.
static func play(parent: Node3D, name: String, pos: Vector3, size := 1.0) -> Node3D:
	if not available() or parent.get_tree().get_node_count_in_group(GROUP) >= MAX_PLAYING:
		return null
	if not _effects.has(name):
		_effects[name] = load(DIR + name + ".res")
	if _effects[name] == null:
		return null
	var emitter: Node3D = ClassDB.instantiate("EffekseerEmitter3D")
	emitter.set("effect", _effects[name])
	emitter.set("autoplay", false)
	emitter.position = pos
	emitter.scale = Vector3.ONE * size
	emitter.add_to_group(GROUP)
	parent.add_child(emitter)
	emitter.call("play")
	# Le minuteur s'arrête avec la pause ; lié à l'effet, il disparaît avec lui si on quitte le niveau.
	var end := emitter.create_tween()
	end.tween_interval(DURATION.get(name, 1.0))
	end.tween_callback(emitter.call.bind("stop_root"))
	end.tween_interval(FADE_OUT)
	end.tween_callback(emitter.queue_free)
	return emitter
