## Projectile 3D : carreau de baliste (trajectoire tendue), rocher (en cloche,
## dégâts de zone), boulet de canon (une cible, éclats autour) ou fiole de poison (en cloche, empoisonne une petite
## zone).
## Pour la fiole, "pierce" porte la durée du poison et "damage" les dégâts par seconde. La logique de cible reste en
## coordonnées monde 2D.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/mesh_kit.gd")

var kind := "arrow"
var main
var target
var damage := 0.0
var pierce := 0.0
var splash := 0.0

## Effets en plus des compétences (étourdissement des rochers), et pour les tirs
## en cloche "origin" et "reach" : position et portée de la tour qui a tiré.
var extra := {}

var _start := Vector3.ZERO
var _dest_w := Vector2.ZERO
var _t := 0.0
var _duration := 0.3
var _arc := 0.3


func setup(p_kind: String, main_node, from: Vector3, p_target, p_damage: float, p_pierce: float,
		p_splash: float) -> void:
	kind = p_kind
	main = main_node
	target = p_target
	damage = p_damage
	pierce = p_pierce
	splash = p_splash
	_start = from
	_dest_w = p_target.wpos
	position = from
	if kind == "flask":
		_duration = 0.7
		_arc = 1.1
		Kit.sphere(self, 0.07, Vector3.ZERO, Color(0.45, 0.95, 0.3), Vector3.ONE, 1.0)
		Kit.cyl(self, 0.025, 0.025, 0.07, Vector3(0, 0.05, 0), Color(0.75, 0.85, 0.8))
		Kit.cyl(self, 0.03, 0.03, 0.025, Vector3(0, 0.12, 0), Color(0.5, 0.32, 0.18))
	elif kind == "boulder":
		# Les tirs lointains (trébuchet) volent plus longtemps et plus haut.
		var dist := from.distance_to(main.to_3d(_dest_w))
		_duration = maxf(0.8, dist / 4.5)
		_arc = maxf(1.6, dist * 0.35)
		Models.spawn(self, "td/weapon-ammo-boulder", Vector3.ZERO, Models.visual_rng.randf() * TAU, 0.7)
	elif kind == "cannonball":
		_duration = maxf(0.25, from.distance_to(main.to_3d(_dest_w)) / 7.0)
		_arc = 0.4
		Models.spawn(self, "td/weapon-ammo-cannonball", Vector3.ZERO, 0.0, 0.6)
	else:
		_duration = maxf(0.12, from.distance_to(main.to_3d(_dest_w)) / 9.0)
		_arc = 0.25
		Models.spawn(self, "td/weapon-ammo-arrow", Vector3.ZERO, 0.0, 0.55)


func _process(delta: float) -> void:
	# Les deux projectiles suivent leur cible tant qu'elle est en vie.
	if is_instance_valid(target) and target.alive:
		_dest_w = target.wpos
	# Tirs en cloche : la cible peut s'enfuir pendant le vol, mais le projectile
	# ne retombe jamais au-delà de la portée de sa tour.
	if extra.has("reach"):
		var origin: Vector2 = extra["origin"]
		var reach: float = extra["reach"]
		if _dest_w.distance_squared_to(origin) > reach * reach:
			_dest_w = origin + (_dest_w - origin).normalized() * reach
	_t += delta / _duration
	if _t >= 1.0:
		_impact()
		return
	var dest: Vector3 = main.to_3d(_dest_w, 0.45)
	var p := _start.lerp(dest, _t) + Vector3(0, sin(_t * PI) * _arc, 0)
	if kind == "arrow" and p.distance_squared_to(position) > 0.00001:
		look_at(p + (p - position), Vector3.UP)
	elif kind == "boulder" or kind == "flask" or kind == "cannonball":
		rotate_x(delta * 8.0)
	position = p


func _impact() -> void:
	if kind == "flask":
		for e in main.enemies_in_range(_dest_w, splash):
			e.apply_poison(damage, pierce, true, extra.get("melt", 0.0))
		main.spawn_effect("poison", _dest_w, int(splash))
		main.sfx.play("poison")
	elif kind == "boulder" or kind == "cannonball":
		var stun: float = extra.get("stun", 0.0)
		for e in main.enemies_in_range(_dest_w, splash):
			if stun > 0.0 and randf() < stun:
				e.apply_stun(extra.get("stun_time", 0.5))
			# Le boulet de canon frappe sa cible de plein fouet ; les voisins
			# ne prennent que les éclats.
			var part := 1.0 if kind == "boulder" or e == target else 0.3
			e.take_damage(damage * part, pierce)
		main.spawn_effect("blast", _dest_w, int(splash))
		main.sfx.play("rocher", 0.1)
	elif is_instance_valid(target) and target.alive:
		target.take_damage(damage, pierce)
		main.sfx.play("fleche", 0.15)
	queue_free()
