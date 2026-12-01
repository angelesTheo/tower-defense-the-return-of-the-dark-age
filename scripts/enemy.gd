## Ennemi qui suit le chemin jusqu'au château.
## wpos = position logique 2D (coordonnées monde) ; le nœud 3D suit.
extends Node3D

signal died(enemy)
signal reached_end(enemy)

const GameData := preload("res://scripts/game_data.gd")
const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")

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
var _path := PackedVector2Array()
var _next := 1
var _slow_factor := 1.0
var _slow_timer := 0.0
var _hit_flash := 0.0
var _anim := 0.0
var _body: Node3D
var _bar_fg: MeshInstance3D
var _bar_mesh: QuadMesh
var _bar_w := 0.5
var _flash_mat: StandardMaterial3D


func setup(enemy_kind: String, hp_mult: float, path: PackedVector2Array, main_node) -> void:
	kind = enemy_kind
	_main = main_node
	var d: Dictionary = GameData.ENEMIES[kind]
	max_hp = d["hp"] * hp_mult
	hp = max_hp
	speed = d["speed"]
	armor = d["armor"]
	reward = d["reward"]
	lives_cost = d["lives"]
	_path = path
	wpos = path[0]
	position = _main.to_3d(wpos)
	_anim = randf() * 10.0
	_body = Node3D.new()
	add_child(_body)
	var blob_r: float = {"ram": 0.42, "knight": 0.26, "warlord": 0.38, "rider": 0.22}.get(kind, 0.2)
	Kit.blob(self, blob_r)
	_build_look()
	if path.size() > 1:
		_face(path[1] - path[0], 1.0)


func head_height() -> float:
	match kind:
		"ram":
			return 0.75
		"warlord":
			return 0.95
		"knight":
			return 0.6
	return 0.52


## Silhouettes low-poly des soldats des Ténèbres (le bélier vient du Castle Kit).
func _build_look() -> void:
	var skin := Color(0.93, 0.76, 0.6)
	match kind:
		"ram":
			Models.spawn(_body, "castle/siege-ram", Vector3.ZERO, 0.0, 0.42)
		"peasant":
			_figure(Color(0.55, 0.4, 0.26), Color(0.42, 0.3, 0.2), skin, 1.0)
			Kit.cyl(_body, 0.012, 0.012, 0.42, Vector3(0.1, 0.1, 0.05), Color(0.45, 0.3, 0.15))
			Kit.box(_body, Vector3(0.09, 0.02, 0.02), Vector3(0.1, 0.52, 0.05), Color(0.6, 0.6, 0.62))
		"soldier":
			_figure(Color(0.32, 0.32, 0.38), Color(0.2, 0.2, 0.24), skin, 1.0)
			Kit.sphere(_body, 0.075, Vector3(0, 0.42, 0), Color(0.55, 0.55, 0.6), Vector3(1, 0.7, 1))
			Kit.box(_body, Vector3(0.03, 0.2, 0.12), Vector3(-0.11, 0.24, 0), Color(0.5, 0.08, 0.1))
		"rider":
			# Éclaireur : cape rouge, plus petit et rapide.
			_figure(Color(0.62, 0.12, 0.12), Color(0.25, 0.18, 0.12), skin, 0.9)
			Kit.box(_body, Vector3(0.16, 0.2, 0.03), Vector3(0, 0.25, -0.08), Color(0.5, 0.06, 0.08))
		"knight":
			_figure(Color(0.2, 0.2, 0.25), Color(0.12, 0.12, 0.15), Color(0.35, 0.35, 0.4), 1.2)
			Kit.box(_body, Vector3(0.04, 0.26, 0.18), Vector3(-0.14, 0.3, 0), Color(0.35, 0.05, 0.08))
			Kit.cyl(_body, 0.0, 0.03, 0.08, Vector3(0, 0.6, 0), Color(0.6, 0.08, 0.1))
		"warlord":
			_figure(Color(0.15, 0.05, 0.08), Color(0.08, 0.05, 0.06), Color(0.3, 0.28, 0.32), 1.7)
			for i in 5:
				var a := TAU * i / 5.0
				Kit.cyl(_body, 0.0, 0.025, 0.1, Vector3(cos(a) * 0.08, 0.86, sin(a) * 0.08), Color(0.9, 0.75, 0.2))
			Kit.box(_body, Vector3(0.3, 0.42, 0.04), Vector3(0, 0.45, -0.13), Color(0.45, 0.02, 0.05))
			var aura := Kit.sphere(self, 0.35, Vector3(0, 0.05, 0), Color(0.9, 0.1, 0.05, 0.25), Vector3(1, 0.15, 1))
			aura.name = "Aura"
	# Barre de vie (deux quads toujours tournés vers la caméra).
	_bar_w = 0.5 if kind != "ram" and kind != "warlord" else 0.8
	var bg := MeshInstance3D.new()
	var bgm := QuadMesh.new()
	bgm.size = Vector2(_bar_w + 0.04, 0.09)
	bg.mesh = bgm
	bg.material_override = _bar_material(Color(0.1, 0.02, 0.02), 0)
	bg.position = Vector3(0, head_height() + 0.2, 0)
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bg)
	_bar_fg = MeshInstance3D.new()
	_bar_mesh = QuadMesh.new()
	_bar_mesh.size = Vector2(_bar_w, 0.06)
	_bar_fg.mesh = _bar_mesh
	_bar_fg.material_override = _bar_material(Color(0.3, 0.9, 0.2), 1)
	_bar_fg.position = bg.position
	_bar_fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bar_fg)
	_bar_fg.visible = false
	bg.visible = false
	bg.name = "BarBg"


func _bar_material(c: Color, priority: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.render_priority = priority
	return m


## Personnage simple : jambes, corps, tête.
func _figure(cloth: Color, legs: Color, head: Color, s: float) -> void:
	_body.scale = Vector3.ONE * s
	Kit.box(_body, Vector3(0.06, 0.16, 0.07), Vector3(-0.045, 0.08, 0), legs).name = "LegL"
	Kit.box(_body, Vector3(0.06, 0.16, 0.07), Vector3(0.045, 0.08, 0), legs).name = "LegR"
	Kit.box(_body, Vector3(0.18, 0.2, 0.11), Vector3(0, 0.26, 0), cloth)
	Kit.sphere(_body, 0.07, Vector3(0, 0.42, 0), head)


func _face(dir: Vector2, weight: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	# Les modèles regardent vers +X (bélier) ; les personnages vers +Z.
	var target := atan2(dir.x, dir.y)
	if kind == "ram":
		target -= PI / 2.0
	rotation.y = lerp_angle(rotation.y, target, weight)


func _process(delta: float) -> void:
	if not alive:
		return
	_anim += delta * speed / 6.0
	if _slow_timer > 0.0:
		_slow_timer -= delta
	else:
		_slow_factor = 1.0
	var move := speed * _slow_factor * delta
	var before := wpos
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
	_face(wpos - before, 0.2)
	position = _main.to_3d(wpos)
	# Petite marche : rebond et jambes alternées.
	if kind == "ram":
		_body.position.y = absf(sin(_anim * 0.5)) * 0.02
	else:
		_body.position.y = absf(sin(_anim)) * 0.04
		var l := _body.get_node_or_null("LegL")
		var r := _body.get_node_or_null("LegR")
		if l:
			l.rotation.x = sin(_anim) * 0.5
			r.rotation.x = -sin(_anim) * 0.5
	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _hit_flash <= 0.0:
			_body.scale = Vector3.ONE * _base_scale()


func _base_scale() -> float:
	match kind:
		"ram":
			return 1.0
		"knight":
			return 1.2
		"warlord":
			return 1.7
		"rider":
			return 0.9
	return 1.0


## Applique des dégâts. "pierce" (0 à 1) = part de l'armure ignorée.
func take_damage(amount: float, pierce: float) -> void:
	if not alive:
		return
	hp -= max(1.0, amount - armor * (1.0 - pierce))
	# Petit sursaut visuel quand l'ennemi est touché.
	_hit_flash = 0.08
	_body.scale = Vector3.ONE * _base_scale() * 1.12
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	_bar_fg.visible = true
	get_node("BarBg").visible = true
	_bar_mesh.size = Vector2(maxf(_bar_w * ratio, 0.001), 0.06)
	_bar_mesh.center_offset = Vector3(-(1.0 - ratio) * _bar_w / 2.0, 0, 0)
	(_bar_fg.material_override as StandardMaterial3D).albedo_color = Color(1.0 - ratio, 0.25 + 0.65 * ratio, 0.15)
	if hp <= 0.0:
		alive = false
		died.emit(self)
		queue_free()


func apply_slow(factor: float, duration: float) -> void:
	if _slow_timer <= 0.0 or factor < _slow_factor:
		_slow_factor = factor
	_slow_timer = max(_slow_timer, duration)
