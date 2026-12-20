## Bruitages des tours : un petit groupe de lecteurs partagés, avec une limite
## de cadence par son (vingt archers ne doivent pas faire un mur de bruit) et
## une légère variation de hauteur pour que deux tirs ne sonnent jamais pareil.
## Les fichiers (assets/audio/sfx/<nom>.ogg ou .wav) sont facultatifs : sans eux,
## le jeu reste muet et le curseur « Effets » n'apparaît pas. Chaque son est coupé
## en fondu après MAX_LEN secondes pour éviter les queues qui traînent.
extends Node

const DIR := "res://assets/audio/sfx/"
const NAMES := ["arc", "fleche", "catapulte", "rocher", "piques", "fiole", "poison"]

## Volume de base de chaque son (dB), avant le réglage « Effets ». Les fichiers sont
## déjà égalisés par tools/prepare_sfx.py ; les sons les plus fréquents sont plus discrets.
const BASE_DB := {
	"arc": -9.0, "fleche": -10.0, "catapulte": -6.0, "rocher": -6.0,
	"piques": -7.0, "fiole": -8.0, "poison": -7.0,
}

## Écart minimal entre deux lectures du même son, et nombre de lectures simultanées.
const MIN_GAP := 0.06
const MAX_SAME := 3
const POOL := 14
const MAX_LEN := 0.7
const FADE := 0.2

var volume := 0.8
var muted := false

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last := {}

## Tirages propres aux sons : ils ne doivent pas changer les coups critiques ni les
## étourdissements (le nombre de sons joués dépend de l'horloge).
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Joue aussi en pause, pour l'essai du curseur « Effets ».
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		for ext in [".ogg", ".wav"]:
			var path: String = DIR + n + ext
			if ResourceLoader.exists(path):
				_streams[n] = load(path)
				break
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func has_sounds() -> bool:
	return not _streams.is_empty()


func play(sound: String, pitch_spread := 0.08) -> void:
	if muted or volume <= 0.001 or not _streams.has(sound):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound, -1.0)) < MIN_GAP:
		return
	var same := 0
	var free_player: AudioStreamPlayer = null
	for p in _players:
		if p.playing:
			if p.get_meta("sound", "") == sound:
				same += 1
		elif free_player == null:
			free_player = p
	if same >= MAX_SAME or free_player == null:
		return
	_last[sound] = now
	free_player.stream = _streams[sound]
	free_player.set_meta("sound", sound)
	free_player.volume_db = float(BASE_DB[sound]) + linear_to_db(volume)
	free_player.pitch_scale = 1.0 + _rng.randf_range(-pitch_spread, pitch_spread)
	free_player.play()
	# Fondu de sortie : le son s'éteint proprement au lieu de résonner.
	if free_player.has_meta("fade"):
		var old: Tween = free_player.get_meta("fade")
		if old and old.is_valid():
			old.kill()
	var tw := create_tween()
	tw.tween_interval(MAX_LEN)
	tw.tween_property(free_player, "volume_db", -60.0, FADE)
	tw.tween_callback(free_player.stop)
	free_player.set_meta("fade", tw)
