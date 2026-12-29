## Débris qui volent et rebondissent : éclats de pierre des rochers et des boulets, planches des
## béliers et des tours de siège détruits. Simulés par Jolt Physics, le moteur physique intégré à Godot.
## Purement visuel : rien ici ne touche aux ennemis ni aux tours.
extends Node3D

const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")

## Au-delà, les nouveaux débris sont ignorés (parties en vitesse x3, grosses vagues).
const MAX_PIECES := 60
const LIFETIME := 1.6
const FADE := 0.4

## Débris entre eux et avec le sol seulement.
const LAYER := 1 << 9

const STONE := [Color(0.62, 0.6, 0.56), Color(0.5, 0.48, 0.45)]
const WOOD := [Color(0.42, 0.3, 0.19), Color(0.55, 0.39, 0.24)]

var _pieces: Array = []


func setup(ground_y: float) -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = LAYER
	ground.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	ground.position.y = ground_y
	add_child(ground)


func stones(pos: Vector3, count := 5) -> void:
	for i in count:
		_throw(pos, Vector3.ONE * [0.06, 0.08, 0.1][i % 3], STONE[i % 2], 1.3, 2.4)


func planks(pos: Vector3, count := 10) -> void:
	for i in count:
		_throw(pos + Vector3(0, 0.25, 0), Vector3(0.05, 0.04, [0.2, 0.3][i % 2]), WOOD[i % 2], 1.4, 2.8)


func count() -> int:
	return _pieces.size()


func _throw(pos: Vector3, size: Vector3, color: Color, side: float, up: float) -> void:
	if _pieces.size() >= MAX_PIECES:
		return
	var rng := Models.visual_rng
	var body := RigidBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = LAYER
	body.mass = 0.5
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var look := Kit.box(body, size, Vector3.ZERO, color)
	var angle := rng.randf() * TAU
	var out := Vector3(cos(angle), 0, sin(angle))
	body.position = pos + out * 0.08 + Vector3(0, 0.1, 0)
	body.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	body.linear_velocity = out * side * rng.randf_range(0.5, 1.0) + Vector3(0, up * rng.randf_range(0.7, 1.0), 0)
	body.angular_velocity = Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))
	add_child(body)
	_pieces.append([body, look, 0.0])


func _process(delta: float) -> void:
	for i in range(_pieces.size() - 1, -1, -1):
		var piece: Array = _pieces[i]
		piece[2] += delta
		if piece[2] >= LIFETIME:
			piece[0].queue_free()
			_pieces.remove_at(i)
		elif piece[2] > LIFETIME - FADE:
			# Seule l'apparence rétrécit : la physique n'aime pas les corps redimensionnés.
			piece[1].scale = Vector3.ONE * maxf(0.01, (LIFETIME - piece[2]) / FADE)
