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
var _dir := 3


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


func _process(delta: float) -> void:
	if not alive:
		return
	_anim += delta * speed / 6.0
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
		# 8 directions de sprite : 1 = droite, 3 = face, 5 = gauche, 7 = dos.
		_dir = (int(round(v.angle() / (PI / 4.0))) + 1 + 8) % 8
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
	return 26.0 if _look["sprite"] == "ram" else 40.0 * _look["scale"]


func _draw() -> void:
	var sc: float = _look["scale"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 9.0 * sc, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var tint: Color = _look["tint"]
	if _hit_flash > 0.0:
		tint = tint.lerp(Color(1, 0.6, 0.6), 0.6)
	if _slow_timer > 0.0:
		tint = tint.lerp(Color(0.6, 0.8, 1.0), 0.35)
	if _look["sprite"] == "ram":
		_draw_ram(tint)
	else:
		if kind == "warlord":
			draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, 22.0, Color(0.8, 0.05, 0.05, 0.25 + 0.1 * sin(_anim)))
			draw_set_transform(Vector2.ZERO)
		var frame := int(_anim) % 10
		Sprites.draw(self, "man_%d_run%d" % [_dir, frame], Vector2.ZERO, tint, sc)
	# Barre de vie.
	var w: float = 26.0 * maxf(sc, 1.0)
	var top := -head_height() - 8.0
	draw_rect(Rect2(-w / 2, top, w, 4), Color(0.1, 0, 0, 0.8))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(-w / 2, top, w * ratio, 4), Color(1.0 - ratio, 0.2 + 0.7 * ratio, 0.15))


## Bélier : chariot de bois avec un tronc ferré, orienté selon le déplacement.
func _draw_ram(tint: Color) -> void:
	var fwd := Vector2.from_angle((_dir - 1) * PI / 4.0)
	fwd.y *= 0.5
	fwd = fwd.normalized()
	var side := Vector2(-fwd.y, fwd.x)
	var wood := Color(0.45, 0.3, 0.16) * tint
	var dark := Color(0.28, 0.18, 0.09) * tint
	for s in [-1.0, 1.0]:
		for f in [-1.0, 1.0]:
			draw_circle(fwd * 10 * f + side * 9 * s, 4.5, dark)
	var body := PackedVector2Array([
		fwd * 16 + side * 9 + Vector2(0, -6), fwd * 16 - side * 9 + Vector2(0, -6),
		-fwd * 16 - side * 9 + Vector2(0, -6), -fwd * 16 + side * 9 + Vector2(0, -6)])
	draw_colored_polygon(body, wood)
	# Toit en bâtière : deux pans.
	var ridge_f := fwd * 15 + Vector2(0, -22)
	var ridge_b := -fwd * 15 + Vector2(0, -22)
	for sgn in [1.0, -1.0]:
		var pan := PackedVector2Array([fwd * 15 + side * 10 * sgn + Vector2(0, -8), ridge_f, ridge_b,
			-fwd * 15 + side * 10 * sgn + Vector2(0, -8)])
		draw_colored_polygon(pan, Color(0.55, 0.38, 0.2) * tint * (1.0 if sgn > 0 else 0.8))
	draw_polyline(PackedVector2Array([fwd * 15 + Vector2(0, -22), -fwd * 15 + Vector2(0, -22)]), dark, 2)
	# Tronc et tête de fer.
	var swing := sin(_anim * 0.5) * 3.0
	draw_line(-fwd * 10 + Vector2(0, -12), fwd * (24 + swing) + Vector2(0, -12), Color(0.38, 0.25, 0.12) * tint, 5)
	draw_circle(fwd * (24 + swing) + Vector2(0, -12), 4.0, Color(0.5, 0.5, 0.55))
