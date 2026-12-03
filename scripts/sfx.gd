## Bruitages des tours : un petit groupe de lecteurs partagés, avec une limite
## de cadence par son (vingt archers ne doivent pas faire un mur de bruit) et
## une légère variation de hauteur pour que deux tirs ne sonnent jamais pareil.
extends Node

const DIR := "res://assets/audio/sfx/"
const NAMES := ["arc", "fleche", "catapulte", "rocher", "piques", "fiole", "poison"]
## Volume de base de chaque son (dB), avant le réglage « Effets ».
const BASE_DB := {
	"arc": -9.0, "fleche": -15.0, "catapulte": -7.0, "rocher": -6.0,
	"piques": -9.0, "fiole": -11.0, "poison": -10.0,
}
## Écart minimal entre deux lectures du même son, et nombre de lectures simultanées.
const MIN_GAP := 0.06
const MAX_SAME := 3
const POOL := 14

var volume := 0.8
var muted := false
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _last := {}


func _ready() -> void:
	# Joue aussi en pause, pour l'essai du curseur « Effets ».
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var path: String = DIR + n + ".ogg"
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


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
	free_player.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
	free_player.play()
