## Réglages conservés entre deux parties (volume de la musique et des effets).
extends RefCounted

const PATH := "user://reglages.cfg"


static func load_volume() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return 0.7
	return clampf(float(cfg.get_value("son", "musique", 0.7)), 0.0, 1.0)


static func save_volume(v: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("son", "musique", v)
	cfg.save(PATH)


static func load_sfx() -> float:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return 0.8
	return clampf(float(cfg.get_value("son", "effets", 0.8)), 0.0, 1.0)


static func save_sfx(v: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("son", "effets", v)
	cfg.save(PATH)


static func load_muted() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return false
	return bool(cfg.get_value("son", "muet", false))


static func save_muted(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("son", "muet", on)
	cfg.save(PATH)
