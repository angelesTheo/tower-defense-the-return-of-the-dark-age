## Ennemi qui suit le chemin jusqu'au château.
## wpos = position logique 2D (coordonnées monde) ; le nœud 3D suit.
extends Node3D

signal died(enemy)
signal reached_end(enemy)

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const Ambient := preload("res://scripts/ambient.gd")
const Models := preload("res://scripts/models.gd")
const Figurine := preload("res://scripts/figurine.gd")

## Apparence de chaque ennemi : modèles au choix (assets/models/personnages), taille et geste de marche.
const SKINS := {
	"peasant": {"modeles": ["pillard_1", "pillard_2", "pillard_3"], "taille": 1.52, "marche": "charge"},
	"soldier": {"modeles": ["homme_armes_1", "homme_armes_2"], "taille": 1.54, "marche": "trot_bouclier"},
	"rider": {"modeles": ["eclaireur"], "taille": 1.5, "marche": "course"},
	"knight": {"modeles": ["chevalier_noir"], "taille": 1.7, "marche": "marche_bouclier"},
	"champion": {"modeles": ["champion"], "taille": 1.88, "marche": "marche_epaule"},
	"spectre": {"modeles": ["spectre"], "taille": 1.55, "marche": "flotte"},
	"necromancer": {"modeles": ["necromancien"], "taille": 1.7, "marche": "marche_baton"},
	"warlord": {"modeles": ["seigneur"], "taille": 2.45, "marche": "marche_epaule"},
}

## Machines : [modèle, taille, cadence des pousseurs, leur place (x vers l'avant, z)].
const MACHINES := {
	"ram": ["decor/belier", 1.0, 1.7,
			[Vector2(-0.80, -0.13), Vector2(-0.80, 0.13), Vector2(-0.22, 0.36), Vector2(-0.22, -0.36)]],
	"siege_tower": ["decor/tour_siege", 0.92, 1.2, [Vector2(-0.62, -0.2), Vector2(-0.66, 0.0), Vector2(-0.62, 0.2)]],
}

## Halo des chefs : couleur et portée de la lumière.
const HALOS := {"warlord": [Color(0.66, 0.25, 1.0), 1.5], "necromancer": [Color(0.35, 1.0, 0.3), 0.9]}

## Brume qui suit un ennemi empoisonné (voir fumee.gdshader).
const BRUME := Color(0.46, 0.80, 0.14, 0.50)
const REGLAGES_BRUME := {"hauteur": 0.55, "taille": 0.42, "duree": 1.5, "lueur": 0.45, "mobile": 1.0}

## Durée de l'éclair quand un coup porte (secondes).
const FLASH := 0.1

static var _bar_mesh: QuadMesh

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
var _bar: MeshInstance3D
var _bar_w := 0.5

## Nécromancien : temps avant de relever les prochains morts.
var _raise_timer := 0.0

## Personnages animés : l'ennemi lui-même, ou les pousseurs d'une machine.
var _figures: Array = []
var _cadence := 1.0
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
	_build_look()
	if path.size() > 1:
		_face(path[1] - path[0], 1.0)


func head_height() -> float:
	match kind:
		"ram":
			return 0.75
		"warlord":
			return 1.2
		"siege_tower":
			return 1.0
		"champion":
			return 0.92
		"knight", "necromancer":
			return 0.82
	return 0.74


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


func _build_look() -> void:
	if MACHINES.has(kind):
		var m: Array = MACHINES[kind]
		Models.spawn(_body, m[0], Vector3.ZERO, 0.0, m[1])
		_cadence = m[2]
		for i in m[3].size():
			var place: Vector2 = m[3][i]
			var pousseur = Figurine.creer(_body, "homme_armes_1" if i % 2 else "pillard_3",
					Vector3(place.x, 0, place.y), PI / 2.0, 1.32)
			pousseur.jouer("pousse")
			_figures.append(pousseur)
	else:
		var skin: Dictionary = SKINS[kind]
		var modeles: Array = skin["modeles"]
		var f = Figurine.creer(_body, modeles[Models.visual_rng.randi() % modeles.size()], Vector3.ZERO, 0.0, skin["taille"])
		f.jouer(skin["marche"])
		_figures.append(f)
		# Cadence des pas proportionnelle à la vitesse : les pieds ne glissent pas sur la route.
		var allure: float = Figurine.allure(skin["marche"]) * skin["taille"]
		if allure > 0.0:
			_cadence = clampf(speed / GameData.TILE / allure, 0.6, 2.2)
	for f in _figures:
		f.cadence = _cadence
	if HALOS.has(kind):
		var halo := OmniLight3D.new()
		halo.name = "Halo"
		halo.light_color = HALOS[kind][0]
		halo.omni_range = HALOS[kind][1]
		halo.light_energy = 1.6
		halo.light_specular = 0.2
		halo.position.y = 0.45
		add_child(halo)
	_build_bar()


## Barre de vie, cachée tant que l'ennemi est indemne.
func _build_bar() -> void:
	if _bar_mesh == null:
		_bar_mesh = QuadMesh.new()
		_bar_mesh.size = Vector2(1.0, 0.085)
		_bar_mesh.material = ShaderMaterial.new()
		_bar_mesh.material.shader = load("res://assets/matieres/barre_vie.gdshader")
		_bar_mesh.material.render_priority = 5
	_bar_w = 0.8 if kind in ["ram", "warlord", "siege_tower"] else 0.5
	_bar = MeshInstance3D.new()
	_bar.mesh = _bar_mesh
	_bar.position = Vector3(0, head_height() + 0.2, 0)
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.visible = false
	add_child(_bar)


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
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta)
		_body.scale = Vector3.ONE * (1.0 + 0.6 * _hit_flash)
	for f in _figures:
		f.cadence = _cadence * _slow_factor * (0.0 if _stun_timer > 0.0 else 1.0)
		f.eclair = _hit_flash / FLASH


## Applique des dégâts. "pierce" (0 à 1) = part de l'armure ignorée.
func take_damage(amount: float, pierce: float, magic := false) -> void:
	if not alive:
		return
	# Petit sursaut visuel quand l'ennemi est touché.
	_hit_flash = FLASH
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
		var taille := 1.7 if kind in MACHINES or kind == "warlord" else 1.0
		_poison_fx = Ambient.fumee(self, Vector3(0, 0.02, 0), taille, BRUME, REGLAGES_BRUME)
	_poison_fx.visible = true


func is_poisoned() -> bool:
	return _poison_timer > 0.0


func _lose_hp(amount: float) -> void:
	hp -= amount
	_bar.visible = true
	_bar.set_instance_shader_parameter(&"vie", Vector2(clampf(hp / max_hp, 0.0, 1.0), _bar_w))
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
	_bar.visible = false
	if _poison_fx:
		_poison_fx.visible = false
	_body.scale = Vector3.ONE
	var halo := get_node_or_null("Halo")
	if halo:
		halo.queue_free()
	if MACHINES.has(kind):
		_main.debris.planks(position)
	for f in _figures:
		f.eclair = 0.0
		f.cadence = 1.0
		f.jouer("mort")
	var t := create_tween()
	if kind == "spectre":
		# Un spectre ne tombe pas : il s'étire et se dissipe.
		t.tween_property(_body, "scale", Vector3(0.15, 1.7, 0.15), 0.45)
	else:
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
