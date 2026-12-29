## Ennemi qui suit le chemin jusqu'au château.
## wpos = position logique 2D (coordonnées monde) ; le nœud 3D suit.
extends Node3D

signal died(enemy)
signal reached_end(enemy)

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const Kit := preload("res://scripts/mesh_kit.gd")
const Models := preload("res://scripts/models.gd")

## Apparence de chaque ennemi : squelettes animés (KayKit Skeletons), chevalier
## animé teinté en noir (Quaternius) et bélier du Castle Kit.
## scale : taille du modèle ; walk : animation de déplacement.
const SKINS := {
	"peasant": {"model": "Skeleton_Minion", "scale": 0.27, "right": "Skeleton_Blade", "walk": "Running_A"},
	"soldier": {"model": "Skeleton_Warrior", "scale": 0.29, "right": "Skeleton_Axe", "left": "Skeleton_Shield_Small_A",
			"walk": "Running_B"},
	"rider": {"model": "Skeleton_Rogue", "scale": 0.27, "right": "Skeleton_Crossbow", "walk": "Running_A"},
	"warlord": {"model": "Skeleton_Mage", "scale": 0.44, "right": "Skeleton_Staff", "walk": "Walking_C"},
	"knight": {"model": "KnightCharacter", "scale": 0.135, "walk": "HumanArmature|Walking",
			"death": "HumanArmature|Death"},
	"spectre": {"model": "Skeleton_Rogue", "scale": 0.27, "right": "Skeleton_Blade", "walk": "Running_A",
			"tint": "ghost"},
	"necromancer": {"model": "Skeleton_Mage", "scale": 0.31, "right": "Skeleton_Staff", "walk": "Walking_C",
			"tint": "necro"},
	"champion": {"model": "Skeleton_Warrior", "scale": 0.37, "right": "Skeleton_Axe", "left": "Skeleton_Shield_Small_A",
			"walk": "Walking_B", "tint": "gold"},
}

## Teintes des nouveaux ennemis : spectre translucide, nécromancien vert, champion doré.
const TINTS := {
	"ghost": {"color": Color(0.6, 0.9, 1.0, 0.5), "emission": Color(0.25, 0.55, 0.75)},
	"necro": {"color": Color(0.55, 0.85, 0.45), "emission": Color(0.05, 0.25, 0.02)},
	"gold": {"color": Color(1.0, 0.8, 0.4), "emission": Color(0.2, 0.12, 0.0)},
}

## Hauteur (en mètres) du chevalier FBX à l'échelle 1, rapportée à 1,8 m.
const KNIGHT_UNIT := 2.8
const ENEMY_DIR := "res://assets/models/enemies/"

## Animations communes des squelettes KayKit (fichiers d'animation séparés, même squelette).
const KAYKIT_ANIMS := ["Rig_Medium_MovementBasic.glb", "Rig_Medium_General.glb"]
const LOOPING := ["Walking_A", "Walking_B", "Walking_C", "Running_A", "Running_B", "Idle_A", "HumanArmature|Walking",
		"HumanArmature|Run"]

## Équipement du chevalier (fichiers séparés, modélisés autour de leur origine) :
## [fichier, os, décalage dans l'espace du squelette (z vers le haut), rotation locale].
const KNIGHT_GEAR := [
	["Helmet1.fbx", "Head", Vector3(0, 0, 0.0075), Vector3.ZERO],
	["ShoulderPads.fbx", "Torso", Vector3(0, -0.0005, 0.0075), Vector3.ZERO],
	["Sword.fbx", "Palm.R", Vector3.ZERO, Vector3(-90, 0, 0)],
]

## Matériaux recolorés des squelettes et du chevalier noir (voir _recolor).
static var _recolored_mats := {}
static var _kaykit_lib: AnimationLibrary
static var _scenes := {}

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

## Spectre : seuls les dégâts magiques portent pleinement.
var ethereal := false

var _main
var _path := PackedVector2Array()
var _next := 1
var _slow_factor := 1.0
var _slow_timer := 0.0

## Étourdissement (compétences) : immobile, puis un temps d'immunité pour ne pas
## rester bloqué indéfiniment.
var _stun_timer := 0.0
var _stun_immune := 0.0
var _hit_flash := 0.0
var _anim := 0.0
var _body: Node3D
var _bar_fg: MeshInstance3D
var _bar_mesh: QuadMesh
var _bar_w := 0.5

## Nécromancien : temps avant de relever les prochains morts.
var _raise_timer := 0.0

var _anim_player: AnimationPlayer
var _walk_name := ""
var _anim_speed := 1.0
var _poison_dps := 0.0
var _poison_timer := 0.0

## Part de l'armure rongée par le poison en cours.
var _poison_melt := 0.0

## Vrai si le poison vient d'une fiole (il peut alors se transmettre par contagion).
var _poison_spreads := false
var _poison_fx: MeshInstance3D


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
	ethereal = d.get("ethereal", false)
	if d.has("raise"):
		_raise_timer = d["raise"]["every"] * 0.6
	_path = path
	wpos = path[0]
	position = _main.to_3d(wpos)
	_anim = Models.visual_rng.randf() * 10.0
	_body = Node3D.new()
	add_child(_body)
	var blob_r: float = {"ram": 0.42, "knight": 0.26, "warlord": 0.38, "rider": 0.22, "siege_tower": 0.46,
			"champion": 0.26, "necromancer": 0.24}.get(kind, 0.2)
	Kit.blob(self, blob_r)
	_build_look()
	if path.size() > 1:
		_face(path[1] - path[0], 1.0)


func head_height() -> float:
	match kind:
		"ram":
			return 0.75
		"warlord":
			return 1.05
		"knight":
			return 0.68
		"siege_tower":
			return 1.0
		"champion":
			return 0.74
		"necromancer":
			return 0.68
	return 0.6


## Place l'ennemi au même endroit qu'un autre (morts relevés, soldats d'une tour de siège).
func follow(other, back := 0.0) -> void:
	_path = other._path
	_next = other._next
	wpos = other.wpos
	progress = maxf(0.0, other.progress - back)
	# Recule un peu le long du segment courant pour ne pas tous se superposer.
	if back > 0.0 and _next > 0:
		var prev: Vector2 = _path[_next - 1]
		var d := wpos.distance_to(prev)
		if d > 0.01:
			wpos = wpos.move_toward(prev, minf(back, d))
	position = _main.to_3d(wpos)


static func _scene(file: String) -> PackedScene:
	if not _scenes.has(file):
		_scenes[file] = load(ENEMY_DIR + file)
	return _scenes[file]


## Bibliothèque d'animations partagée par tous les squelettes.
static func _kaykit_library() -> AnimationLibrary:
	if _kaykit_lib == null:
		_kaykit_lib = AnimationLibrary.new()
		for file in KAYKIT_ANIMS:
			var inst: Node = _scene(file).instantiate()
			var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
			for anim_name in ap.get_animation_list():
				var anim: Animation = ap.get_animation(anim_name)
				if anim_name in LOOPING:
					anim.loop_mode = Animation.LOOP_LINEAR
				_kaykit_lib.add_animation(anim_name, anim)
			inst.free()
	return _kaykit_lib


func _build_look() -> void:
	if kind == "ram":
		Models.spawn(_body, "castle/siege-ram", Vector3.ZERO, 0.0, 0.42)
	elif kind == "siege_tower":
		Models.spawn(_body, "castle/siege-tower", Vector3.ZERO, 0.0, 0.34)
	else:
		var skin: Dictionary = SKINS[kind]
		var is_knight: bool = kind == "knight"
		var model: Node3D = _scene(skin["model"] + (".fbx" if is_knight else ".glb")).instantiate()
		model.scale = Vector3.ONE * skin["scale"]
		_body.add_child(model)
		var skel: Skeleton3D = model.find_child("Skeleton3D", true, false)
		if is_knight:
			_anim_player = model.find_child("AnimationPlayer", true, false)
			for anim_name in LOOPING:
				if _anim_player.has_animation(anim_name):
					_anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
			_dress_knight(skel)
			_darken(model)
		else:
			_anim_player = AnimationPlayer.new()
			model.add_child(_anim_player)
			_anim_player.add_animation_library("", _kaykit_library())
			for side in ["right", "left"]:
				if skin.has(side):
					var att := BoneAttachment3D.new()
					att.bone_name = "handslot.r" if side == "right" else "handslot.l"
					skel.add_child(att)
					att.add_child(_scene(skin[side] + ".gltf").instantiate())
		if skin.has("tint"):
			_tint(model, skin["tint"])
		_walk_name = skin["walk"]
		_anim_player.play(_walk_name)
		_anim_player.seek(Models.visual_rng.randf() * 0.8, true)
		# Cadence des pas proportionnelle à la vitesse (allure naturelle : ~1,4 m/s
		# en marchant, ~4 m/s en courant, pour un personnage à l'échelle 1).
		var natural := 4.0 if _walk_name.begins_with("Running") or _walk_name.ends_with("Run") else 1.4
		_anim_speed = clampf((speed / GameData.TILE) / (natural * _height_ratio(skin)), 0.6, 2.2)
		_anim_player.speed_scale = _anim_speed
	if kind == "warlord":
		var aura := Kit.sphere(self, 0.4, Vector3(0, 0.05, 0), Color(0.6, 0.1, 0.9, 0.22), Vector3(1, 0.12, 1))
		aura.name = "Aura"
	elif kind == "necromancer":
		var aura := Kit.sphere(self, 0.3, Vector3(0, 0.05, 0), Color(0.3, 0.95, 0.3, 0.22), Vector3(1, 0.12, 1))
		aura.name = "Aura"
	# Barre de vie (deux quads toujours tournés vers la caméra).
	_bar_w = 0.8 if kind in ["ram", "warlord", "siege_tower"] else 0.5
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


func _dress_knight(skel: Skeleton3D) -> void:
	for gear in KNIGHT_GEAR:
		var bone := skel.find_bone(gear[1])
		if bone < 0:
			continue
		var src: Node = _scene(gear[0]).instantiate()
		var mi: MeshInstance3D = src.get_child(0)
		src.remove_child(mi)
		src.free()
		var att := BoneAttachment3D.new()
		att.bone_name = gear[1]
		skel.add_child(att)
		att.add_child(mi)
		var rest := skel.get_bone_global_rest(bone)
		if gear[1] == "Palm.R":
			# L'épée suit l'orientation de la main.
			mi.transform = Transform3D(Basis.from_euler(gear[3] * PI / 180.0), Vector3.ZERO)
		else:
			# Casque et épaulières gardent l'orientation du squelette au repos.
			mi.transform = rest.affine_inverse() * Transform3D(Basis(), rest.origin + gear[2])


## Recolore un squelette (spectre, nécromancien, champion).
func _tint(model: Node, tint_name: String) -> void:
	var t: Dictionary = TINTS[tint_name]
	_recolor(model, tint_name, func(m: BaseMaterial3D) -> void:
		m.albedo_color = t["color"]
		m.emission_enabled = true
		m.emission = t["emission"]
		if t["color"].a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA)


## Taille du personnage par rapport à un humain de 1,8 m.
func _height_ratio(skin: Dictionary) -> float:
	return skin["scale"] * (KNIGHT_UNIT if kind == "knight" else 1.0)


## Chevalier noir : armure du chevalier Quaternius assombrie, reflets violets.
func _darken(model: Node) -> void:
	_recolor(model, "dark", func(m: BaseMaterial3D) -> void:
		var c: Color = m.albedo_color
		var lum := c.get_luminance()
		# Le métal clair devient acier noir, la peau et le cuir restent lisibles.
		m.albedo_color = Color(0.22 + lum * 0.15, 0.2 + lum * 0.12,
				0.3 + lum * 0.16) if lum > 0.45 else c.darkened(0.3))


## Remplace chaque matériau du modèle par une copie modifiée par "change".
## Les copies sont partagées entre tous les ennemis (une par matériau d'origine et par style).
static func _recolor(model: Node, style: String, change: Callable) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for i in mesh.get_surface_count():
			var src: Material = mesh.surface_get_material(i)
			if not src is BaseMaterial3D:
				continue
			var key := [src, style]
			if not _recolored_mats.has(key):
				var m: BaseMaterial3D = src.duplicate()
				change.call(m)
				_recolored_mats[key] = m
			mi.set_surface_override_material(i, _recolored_mats[key])


func _face(dir: Vector2, weight: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	# Le bélier regarde vers +X ; les personnages vers +Z.
	var target := atan2(dir.x, dir.y)
	if kind == "ram" or kind == "siege_tower":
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
	if _stun_timer > 0.0:
		_stun_timer -= delta
	elif _stun_immune > 0.0:
		_stun_immune -= delta
	if _poison_timer > 0.0:
		_poison_timer -= delta
		_poison_fx.rotation.y += delta * 2.0
		_lose_hp(_poison_dps * delta)
		if not alive:
			return
		if _poison_timer <= 0.0:
			_poison_dps = 0.0
			_poison_melt = 0.0
			_poison_fx.visible = false
	if _raise_timer > 0.0:
		_raise_timer -= delta
		if _raise_timer <= 0.0:
			var r: Dictionary = GameData.ENEMIES[kind]["raise"]
			_raise_timer = r["every"]
			for k in r["count"]:
				_main.spawn_follower(r["kind"], self, 8.0 + 10.0 * k)
	var move := speed * _slow_factor * delta * (0.0 if _stun_timer > 0.0 else 1.0)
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
	# Le bélier n'a pas d'animation : léger cahot sur la route.
	if kind == "ram":
		_body.position.y = absf(sin(_anim * 0.5)) * 0.02
	if _anim_player:
		_anim_player.speed_scale = _anim_speed * _slow_factor
	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _hit_flash <= 0.0:
			_body.scale = Vector3.ONE * _base_scale()


func _base_scale() -> float:
	return 1.0


## Applique des dégâts. "pierce" (0 à 1) = part de l'armure ignorée.
func take_damage(amount: float, pierce: float, magic := false) -> void:
	if not alive:
		return
	# Petit sursaut visuel quand l'ennemi est touché.
	_hit_flash = 0.08
	_body.scale = Vector3.ONE * _base_scale() * 1.12
	# Le poison de l'alchimiste ronge l'armure : les autres tours frappent plus fort.
	var dmg: float = max(1.0, amount - armor * (1.0 - _poison_melt) * (1.0 - pierce))
	# Les armes ordinaires traversent les spectres sans presque les blesser.
	if ethereal and not magic:
		dmg *= GameData.ETHEREAL_FACTOR
	# Corrosion (arbre de l'alchimiste) : l'ennemi empoisonné encaisse plus.
	if is_poisoned():
		dmg *= 1.0 + Skills.corrode()
	_lose_hp(dmg)


## Empoisonne l'ennemi : dégâts continus qui ignorent l'armure.
## "melt" est la part d'armure rongée tant que dure le poison.
func apply_poison(dps: float, duration: float, spreads := true, melt := 0.0) -> void:
	if not alive:
		return
	# Seul le poison d'une fiole se transmet : celui reçu par contagion s'arrête là,
	# sinon il ferait le tour de la vague, loin de toute tour.
	if spreads or _poison_timer <= 0.0:
		_poison_spreads = spreads
	if ethereal:
		dps *= GameData.ETHEREAL_FACTOR
	_poison_dps = maxf(_poison_dps, dps)
	_poison_melt = maxf(_poison_melt, melt)
	_poison_timer = maxf(_poison_timer, duration)
	if _poison_fx == null:
		# Nuage toxique vert aux pieds de l'ennemi.
		_poison_fx = Kit.sphere(self, 0.24 if kind != "ram" and kind != "warlord" else 0.42, Vector3(0, 0.06, 0),
				Color(0.45, 0.95, 0.25, 0.35), Vector3(1, 0.22, 1))
	_poison_fx.visible = true


func is_poisoned() -> bool:
	return _poison_timer > 0.0


func _lose_hp(amount: float) -> void:
	hp -= amount
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	_bar_fg.visible = true
	get_node("BarBg").visible = true
	_bar_mesh.size = Vector2(maxf(_bar_w * ratio, 0.001), 0.06)
	_bar_mesh.center_offset = Vector3(-(1.0 - ratio) * _bar_w / 2.0, 0, 0)
	(_bar_fg.material_override as StandardMaterial3D).albedo_color = Color(1.0 - ratio, 0.25 + 0.65 * ratio, 0.15)
	if hp <= 0.0:
		_die()


## Mort : animation de chute, puis l'ennemi s'enfonce dans le sol et disparaît.
func _die() -> void:
	alive = false
	# Contagion (arbre de l'alchimiste) : le poison passe aux ennemis voisins.
	if is_poisoned() and _poison_spreads and Skills.contagion() > 0.0:
		for other in _main.enemies_in_range(wpos, Skills.contagion()):
			if other != self:
				other.apply_poison(_poison_dps * 0.7, 2.5, false, _poison_melt)
	died.emit(self)
	# Tour de siège : les soldats cachés à l'intérieur sautent à terre.
	var d: Dictionary = GameData.ENEMIES[kind]
	if d.has("spawn_on_death"):
		var k := 0
		for ek in d["spawn_on_death"]:
			for n in d["spawn_on_death"][ek]:
				_main.spawn_follower(ek, self, 6.0 * k)
				k += 1
	_bar_fg.visible = false
	get_node("BarBg").visible = false
	if _poison_fx:
		_poison_fx.visible = false
	_body.scale = Vector3.ONE
	var aura := get_node_or_null("Aura")
	if aura:
		aura.queue_free()
	if kind == "ram" or kind == "siege_tower":
		_main.debris.planks(position)
	var t := create_tween()
	if _anim_player:
		var death: String = SKINS[kind].get("death", "Death_A")
		_anim_player.speed_scale = 1.0
		_anim_player.play(death)
		t.tween_interval(1.1)
	t.tween_property(_body, "position:y", -0.35, 0.6)
	t.tween_callback(queue_free)


func apply_stun(duration: float) -> void:
	if not alive or _stun_timer > 0.0 or _stun_immune > 0.0:
		return
	_stun_timer = duration
	_stun_immune = 1.5


func apply_slow(factor: float, duration: float) -> void:
	if _slow_timer <= 0.0 or factor < _slow_factor:
		_slow_factor = factor
	_slow_timer = max(_slow_timer, duration)
