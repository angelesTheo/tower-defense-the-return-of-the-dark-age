## Ennemi qui suit le chemin jusqu'au château.
extends Node2D

signal died(enemy)
signal reached_end(enemy)

const GameData := preload("res://scripts/game_data.gd")

var kind := ""
var max_hp := 1.0
var hp := 1.0
var speed := 50.0
var armor := 0.0
var reward := 0
var lives_cost := 1
var radius := 10.0
var alive := true
## Distance parcourue : sert aux tours à viser l'ennemi le plus avancé.
var progress := 0.0

var _path := PackedVector2Array()
var _next := 1
var _slow_factor := 1.0
var _slow_timer := 0.0
var _hit_flash := 0.0
var _anim := 0.0


func setup(enemy_kind: String, hp_mult: float, path: PackedVector2Array) -> void:
	kind = enemy_kind
	var d: Dictionary = GameData.ENEMIES[kind]
	max_hp = d["hp"] * hp_mult
	hp = max_hp
	speed = d["speed"]
	armor = d["armor"]
	reward = d["reward"]
	lives_cost = d["lives"]
	radius = d["radius"]
	_path = path
	position = path[0]
	_anim = randf() * TAU


func _process(delta: float) -> void:
	if not alive:
		return
	_anim += delta * 8.0
	_hit_flash = max(0.0, _hit_flash - delta)
	if _slow_timer > 0.0:
		_slow_timer -= delta
	else:
		_slow_factor = 1.0
	var move := speed * _slow_factor * delta
	while move > 0.0 and _next < _path.size():
		var target := _path[_next]
		var dist := position.distance_to(target)
		if dist <= move:
			position = target
			progress += dist
			move -= dist
			_next += 1
		else:
			position += (target - position) / dist * move
			progress += move
			move = 0.0
	if _next >= _path.size():
		alive = false
		reached_end.emit(self)
		queue_free()
		return
	queue_redraw()


## Applique des dégâts. "pierce" (0 à 1) = part de l'armure ignorée.
func take_damage(amount: float, pierce: float) -> void:
	if not alive:
		return
	hp -= max(1.0, amount - armor * (1.0 - pierce))
	_hit_flash = 0.1
	if hp <= 0.0:
		alive = false
		died.emit(self)
		queue_free()
	else:
		queue_redraw()


func apply_slow(factor: float, duration: float) -> void:
	if _slow_timer <= 0.0 or factor < _slow_factor:
		_slow_factor = factor
	_slow_timer = max(_slow_timer, duration)


func _draw() -> void:
	var bob := sin(_anim) * 1.5
	var o := Vector2(0, bob)
	draw_circle(Vector2(2, radius * 0.6), radius * 0.9, Color(0, 0, 0, 0.25))
	match kind:
		"peasant":
			draw_line(o + Vector2(6, 6), o + Vector2(10, -14), Color(0.45, 0.3, 0.15), 2)
			draw_line(o + Vector2(7, -14), o + Vector2(13, -14), Color(0.6, 0.6, 0.6), 2)
			draw_circle(o, radius, Color(0.55, 0.40, 0.25))
			draw_circle(o + Vector2(0, -3), radius * 0.5, Color(0.85, 0.7, 0.55))
		"soldier":
			draw_circle(o, radius, Color(0.35, 0.35, 0.38))
			draw_rect(Rect2(o + Vector2(-5, -2), Vector2(10, 9)), Color(0.55, 0.12, 0.12))
			draw_circle(o + Vector2(0, -4), radius * 0.5, Color(0.65, 0.65, 0.68))
			draw_line(o + Vector2(-9, -12), o + Vector2(-9, 10), Color(0.5, 0.4, 0.3), 2)
		"rider":
			draw_set_transform(o, 0, Vector2(1.5, 0.9))
			draw_circle(Vector2.ZERO, radius, Color(0.40, 0.25, 0.12))
			draw_set_transform(Vector2.ZERO)
			draw_circle(o + Vector2(10, -4), 5, Color(0.40, 0.25, 0.12))
			draw_circle(o + Vector2(-2, -6), 6, Color(0.55, 0.12, 0.12))
			draw_circle(o + Vector2(-2, -10), 3.5, Color(0.65, 0.65, 0.68))
		"knight":
			draw_circle(o, radius, Color(0.18, 0.18, 0.22))
			draw_circle(o + Vector2(0, -3), radius * 0.6, Color(0.5, 0.5, 0.55))
			draw_line(o + Vector2(-4, -3), o + Vector2(4, -3), Color(0.05, 0.05, 0.05), 2)
			draw_rect(Rect2(o + Vector2(-14, -6), Vector2(6, 14)), Color(0.35, 0.05, 0.05))
		"ram":
			draw_rect(Rect2(o + Vector2(-18, -11), Vector2(36, 22)), Color(0.42, 0.28, 0.15))
			draw_rect(Rect2(o + Vector2(-18, -11), Vector2(36, 22)), Color(0.25, 0.16, 0.08), false, 2.0)
			draw_line(o + Vector2(-6, 0), o + Vector2(24, 0), Color(0.3, 0.2, 0.1), 6)
			draw_circle(o + Vector2(24, 0), 4, Color(0.4, 0.4, 0.42))
			for wx in [-12.0, 12.0]:
				draw_circle(o + Vector2(wx, 12), 5, Color(0.2, 0.14, 0.08))
		"warlord":
			draw_circle(o, radius + 4, Color(0.25, 0.0, 0.05, 0.5))
			draw_circle(o, radius, Color(0.12, 0.05, 0.08))
			draw_circle(o + Vector2(0, -4), radius * 0.55, Color(0.35, 0.33, 0.36))
			draw_colored_polygon(PackedVector2Array([o + Vector2(-8, -12), o + Vector2(-14, -24), o + Vector2(-3, -14)]), Color(0.85, 0.8, 0.7))
			draw_colored_polygon(PackedVector2Array([o + Vector2(8, -12), o + Vector2(14, -24), o + Vector2(3, -14)]), Color(0.85, 0.8, 0.7))
			draw_circle(o + Vector2(-3, -4), 1.8, Color(1, 0.2, 0.1))
			draw_circle(o + Vector2(3, -4), 1.8, Color(1, 0.2, 0.1))
	if _hit_flash > 0.0:
		draw_circle(o, radius, Color(1, 1, 1, 0.45))
	if _slow_timer > 0.0:
		draw_arc(o, radius + 3, 0, TAU, 20, Color(0.6, 0.8, 1.0, 0.7), 1.5)
	# Barre de vie.
	var w := radius * 2.4
	var top := -radius - 10.0
	draw_rect(Rect2(-w / 2, top, w, 4), Color(0.1, 0, 0))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(-w / 2, top, w * ratio, 4), Color(1.0 - ratio, 0.2 + 0.7 * ratio, 0.15))
