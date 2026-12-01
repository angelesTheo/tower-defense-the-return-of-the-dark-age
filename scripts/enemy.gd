## Ennemi qui suit le chemin jusqu'au château.
## La position logique (wpos) est en coordonnées monde ; le nœud est placé à l'écran.
extends Node2D

signal died(enemy)
signal reached_end(enemy)

const GameData := preload("res://scripts/game_data.gd")
const Sprites := preload("res://scripts/sprites.gd")

var kind := ""
var max_hp := 1.0
var hp := 1.0
var speed := 50.0
var armor := 0.0
var reward := 0
var lives_cost := 1
var alive := true
var wpos := Vector2.ZERO
## Distance parcourue : sert aux tours à viser l'ennemi le plus avancé.
var progress := 0.0

var _main
var _look: Dictionary
var _path := PackedVector2Array()
var _next := 1
var _slow_factor := 1.0
var _slow_timer := 0.0
var _hit_flash := 0.0
var _anim := 0.0
var _heading := 0.0


func setup(enemy_kind: String, hp_mult: float, path: PackedVector2Array, main_node) -> void:
	kind = enemy_kind
	_main = main_node
	var d: Dictionary = GameData.ENEMIES[kind]
	_look = GameData.ENEMY_LOOKS[kind]
	max_hp = d["hp"] * hp_mult
	hp = max_hp
	speed = d["speed"]
	armor = d["armor"]
	reward = d["reward"]
	lives_cost = d["lives"]
	_path = path
	wpos = path[0]
	position = _main.to_screen(wpos)
	_anim = randf() * 10.0
	if path.size() > 1:
		_heading = (path[1] - path[0]).angle()


func _process(delta: float) -> void:
	if not alive:
		return
	_anim += delta * speed / 8.0
	_hit_flash = max(0.0, _hit_flash - delta)
	if _slow_timer > 0.0:
		_slow_timer -= delta
	else:
		_slow_factor = 1.0
	var move := speed * _slow_factor * delta
	while move > 0.0 and _next < _path.size():
		var target := _path[_next]
		var dist := wpos.distance_to(target)
		if dist <= move:
			wpos = target
			progress += dist
			move -= dist
			_next += 1
		else:
			wpos += (target - wpos) / dist * move
			progress += move
			move = 0.0
	if _next >= _path.size():
		alive = false
		reached_end.emit(self)
		queue_free()
		return
	var new_pos: Vector2 = _main.to_screen(wpos)
	var v := new_pos - position
	if v.length_squared() > 0.0001:
		_heading = lerp_angle(_heading, v.angle(), 0.25)
	position = new_pos
	queue_redraw()


## Applique des dégâts. "pierce" (0 à 1) = part de l'armure ignorée.
func take_damage(amount: float, pierce: float) -> void:
	if not alive:
		return
	hp -= max(1.0, amount - armor * (1.0 - pierce))
	_hit_flash = 0.12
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


func head_height() -> float:
	return 22.0 * _look["scale"] / 0.5


func _draw() -> void:
	var sc: float = _look["scale"]
	var tint := Color.WHITE
	if _hit_flash > 0.0:
		tint = Color(1, 0.55, 0.55)
	elif _slow_timer > 0.0:
		tint = Color(0.7, 0.85, 1.0)
	draw_circle(Vector2(2, 3), 9.0 * sc / 0.5, Color(0, 0, 0, 0.22))
	if kind == "warlord":
		draw_circle(Vector2.ZERO, 22.0, Color(0.8, 0.05, 0.05, 0.22 + 0.08 * sin(_anim)))
	var sprite: String = _look["sprite"]
	if sprite.begins_with("str_"):
		# Bélier : tourné dans le sens de la marche, il avance par à-coups.
		var push := Vector2.from_angle(_heading) * sin(_anim * 0.6) * 2.0
		Sprites.draw_rotated(self, sprite, push, _heading + PI / 2.0, sc, tint)
	else:
		# Les soldats regardent vers le bas de l'image : on les tourne vers leur direction.
		var bob := Vector2(0, sin(_anim) * 1.2)
		Sprites.draw_rotated(self, sprite, bob, _heading - PI / 2.0, sc, tint)
	# Barre de vie.
	var w: float = 24.0 * maxf(sc / 0.5, 1.0)
	var top := -head_height() - 4.0
	draw_rect(Rect2(-w / 2, top, w, 4), Color(0.1, 0, 0, 0.8))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(-w / 2, top, w * ratio, 4), Color(1.0 - ratio, 0.2 + 0.7 * ratio, 0.15))
