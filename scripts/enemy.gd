## Ennemi qui suit le chemin jusqu'au château.
## wpos = position logique 2D (coordonnées monde) ; le nœud 3D suit.
## Les particularités de chaque type (aura, charge, seconde vie…) sont décrites dans bestiary.gd,
## les pouvoirs des chefs dans powers.gd, l'apparence dans enemy_look.gd.
extends Node3D

signal died(enemy)
signal reached_end(enemy)

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const Look := preload("res://scripts/enemy_look.gd")
const Powers := preload("res://scripts/powers.gd")

## Un porteur d'aura agit sur ses voisins à cet intervalle ; l'effet leur reste un peu plus longtemps.
const AURA_EVERY := 0.25
const AURA_LASTS := 0.45

## Liserés des ennemis sous influence (voir enemy_look.gd).
const GUARDED := Color(1.0, 0.78, 0.30, 0.9)
const HURRIED := Color(1.0, 0.38, 0.10, 0.8)
const HEALED := Color(0.75, 0.30, 0.95, 0.7)
const RAGING := Color(1.0, 0.12, 0.05, 0.9)
const NO_COLOR := Color(0, 0, 0, 0)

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

## Hors d'atteinte des armes de mêlée.
var flying := false

## Général ou boss ("" pour les autres), et ombre d'un chef déjà vaincu.
var chief := ""
var shade := false

var _main
var _data: Dictionary
var _path := PackedVector2Array()
var _next := 1
var _slow_factor := 1.0
var _slow_timer := 0.0

## Étourdissement (compétences) : immobile, puis un temps d'immunité pour ne pas
## rester bloqué indéfiniment.
var _stun_timer := 0.0
var _stun_immune := 0.0
var _look: Look
var _bar: MeshInstance3D
var _bar_w := 0.5

## Nécromancien : temps avant de relever les prochains morts.
var _raise_timer := 0.0
var _poison_dps := 0.0
var _poison_timer := 0.0

## Part de l'armure rongée par le poison en cours.
var _poison_melt := 0.0

## Vrai si le poison vient d'une fiole (il peut alors se transmettre par contagion).
var _poison_spreads := false

# Particularités du type.
var _immune: Array = []
var _blocks := 0
var _regen := 0.0
var _rage := 1.0
var _charge := {}
var _charge_clock := 0.0
var _aura := {}
var _aura_timer := 0.0
var _can_rise := false
var _rise_timer := 0.0
var _powers: Powers

# Influences reçues des porteurs d'aura et des chefs.
var _guard := 1.0
var _guard_timer := 0.0
var _haste := 1.0
var _haste_timer := 0.0
var _care := 0.0
var _care_timer := 0.0
var _veil_timer := 0.0

## Bouclier de runes : dégâts qu'il peut encore absorber.
var _ward := 0.0


func setup(enemy_kind: String, hp_mult: float, path: PackedVector2Array, main_node, as_shade := false) -> void:
	kind = enemy_kind
	_main = main_node
	_data = GameData.ENEMIES[kind]
	max_hp = _data["hp"] * hp_mult
	hp = max_hp
	speed = _data["speed"]
	armor = _data["armor"]
	reward = _data["reward"]
	lives_cost = _data["lives"]
	ethereal = _data.get("ethereal", false)
	flying = _data.get("flying", false)
	chief = _data.get("chief", "")
	shade = as_shade
	_immune = _data.get("immune", [])
	_blocks = _data.get("blocks", 0)
	_regen = _data.get("regen", 0.0)
	_charge = _data.get("charge", {})
	_aura = _data.get("aura", {})
	_can_rise = _data.has("rise")
	if _data.has("raise"):
		_raise_timer = _data["raise"]["every"] * 0.6
	if not _data.get("powers", []).is_empty():
		_powers = Powers.new(self, _main, _data["powers"])
	_path = path
	wpos = path[0]
	position = _main.to_3d(wpos)
	_look = Look.new()
	add_child(_look)
	_look.batir(kind, speed, shade)
	_build_bar()
	if path.size() > 1:
		_face(path[1] - path[0], 1.0)


func display_name() -> String:
	return _data["name"]


## Pouvoir d'un chef, en une phrase.
func motto() -> String:
	return _data.get("motto", "")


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


## Avance le long du chemin.
func advance(distance: float) -> void:
	while distance > 0.0 and _next < _path.size():
		var target := _path[_next]
		var dist := wpos.distance_to(target)
		if dist <= distance:
			wpos = target
			progress += dist
			distance -= dist
			_next += 1
		else:
			wpos += (target - wpos) / dist * distance
			progress += distance
			distance = 0.0
	position = _main.to_3d(wpos)


## Ce qui lui reste à parcourir jusqu'au château.
func distance_left() -> float:
	var left := 0.0
	var from := wpos
	for i in range(_next, _path.size()):
		left += from.distance_to(_path[i])
		from = _path[i]
	return left


## Barre de vie, cachée tant que l'ennemi est indemne.
func _build_bar() -> void:
	if _bar_mesh == null:
		_bar_mesh = QuadMesh.new()
		_bar_mesh.size = Vector2(1.0, 0.085)
		_bar_mesh.material = ShaderMaterial.new()
		_bar_mesh.material.shader = load("res://assets/matieres/barre_vie.gdshader")
		_bar_mesh.material.render_priority = 5
	_bar_w = 0.8 if chief != "" or Look.MACHINES.has(kind) else 0.5
	_bar = MeshInstance3D.new()
	_bar.mesh = _bar_mesh
	_bar.position = Vector3(0, _look.hauteur() + 0.2, 0)
	_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bar.visible = false
	add_child(_bar)


func _show_bar() -> void:
	_bar.visible = hp < max_hp
	_bar.set_instance_shader_parameter(&"vie", Vector2(clampf(hp / max_hp, 0.0, 1.0), _bar_w))


func _face(dir: Vector2, weight: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y) + _look.cap, weight)


func _process(delta: float) -> void:
	if _rise_timer > 0.0:
		_rise_timer -= delta
		if _rise_timer <= 0.0:
			_rise()
		return
	if not alive:
		return
	_tick_ailments(delta)
	if not alive:
		return
	_tick_gifts(delta)
	_tick_traits(delta)
	var pace := _pace()
	var before := wpos
	advance(speed * pace * delta)
	if _next >= _path.size():
		alive = false
		reached_end.emit(self)
		queue_free()
		return
	_face(wpos - before, 0.2)
	_look.animer(delta, pace)


## Allure du moment, par rapport à la vitesse normale.
func _pace() -> float:
	if _stun_timer > 0.0:
		return 0.0
	var pace := _slow_factor * _haste * _rage
	if not _charge.is_empty():
		var cycle: float = _charge["every"] + _charge["time"]
		if fmod(_charge_clock, cycle) > _charge["every"]:
			pace *= _charge["speed"]
	return pace


## Ralentissement, étourdissement et poison.
func _tick_ailments(delta: float) -> void:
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
		if alive and _poison_timer <= 0.0:
			_cure()


func _cure() -> void:
	_poison_timer = 0.0
	_poison_dps = 0.0
	_poison_melt = 0.0
	_look.empoisonner(false)


## Ce que font les porteurs d'aura et les chefs aux ennemis qui les entourent.
func _tick_gifts(delta: float) -> void:
	if _guard_timer <= 0.0 and _haste_timer <= 0.0 and _care_timer <= 0.0 and _veil_timer <= 0.0:
		return
	_guard_timer -= delta
	_haste_timer -= delta
	_veil_timer -= delta
	if _care_timer > 0.0:
		_care_timer -= delta
		if not is_poisoned():
			heal(_care * max_hp * delta)
	if _guard_timer <= 0.0:
		_guard = 1.0
	if _haste_timer <= 0.0:
		_haste = 1.0
	if _care_timer <= 0.0:
		_care = 0.0
	if _veil_timer <= 0.0 and not _data.get("ethereal", false):
		ethereal = false
		_look.voiler(false)
	_show_influence()


func _show_influence() -> void:
	var color := NO_COLOR
	if _guard < 1.0:
		color = GUARDED
	elif _haste > 1.0:
		color = HURRIED
	elif _care > 0.0 and hp < max_hp:
		color = HEALED
	elif _rage > 1.0:
		color = RAGING
	_look.liserer(color)


func _tick_traits(delta: float) -> void:
	if _regen > 0.0 and hp < max_hp and not is_poisoned():
		heal(_regen * max_hp * delta)
	if not _charge.is_empty():
		_charge_clock += delta
	if not _aura.is_empty():
		_aura_timer -= delta
		if _aura_timer <= 0.0:
			_aura_timer += AURA_EVERY
			_spread_aura()
	if _raise_timer > 0.0:
		_raise_timer -= delta
		if _raise_timer <= 0.0:
			var r: Dictionary = _data["raise"]
			_raise_timer = r["every"]
			for k in r["count"]:
				_main.spawn_follower(r["kind"], self, 8.0 + 10.0 * k)
	if _powers:
		_powers.tick(delta)


func _spread_aura() -> void:
	for e in _main.enemies_in_range(wpos, _aura["radius"]):
		if e == self:
			continue
		if _aura.has("speed"):
			e.receive_haste(_aura["speed"], AURA_LASTS)
		if _aura.has("guard"):
			e.receive_guard(_aura["guard"], AURA_LASTS)
		if _aura.has("heal"):
			e.receive_care(_aura["heal"], AURA_LASTS)


## Ses voisins subissent moins de dégâts, vont plus vite, se soignent ou deviennent insaisissables :
## le meilleur effet en cours l'emporte.
func receive_guard(part: float, time: float) -> void:
	_guard = minf(_guard, part)
	_guard_timer = maxf(_guard_timer, time)


func receive_haste(factor: float, time: float) -> void:
	_haste = maxf(_haste, factor)
	_haste_timer = maxf(_haste_timer, time)


func receive_care(part: float, time: float) -> void:
	_care = maxf(_care, part)
	_care_timer = maxf(_care_timer, time)


func receive_veil(time: float) -> void:
	_veil_timer = maxf(_veil_timer, time)
	ethereal = true
	_look.voiler(true)


func heal(amount: float) -> void:
	if alive and hp < max_hp:
		hp = minf(max_hp, hp + amount)
		_show_bar()


## Bouclier de runes d'un chef, qui absorbe "part" de sa vie totale.
func raise_ward(part: float) -> void:
	_ward = part * max_hp
	_look.proteger(true)


func has_ward() -> bool:
	return _ward > 0.0


## Force du bouclier de runes, en part de la vie totale.
func ward_part() -> float:
	return _ward / max_hp


## Un chef use d'un pouvoir : geste, et cercle qui s'élargit jusqu'à sa portée.
func cast(color: Color, radius: float) -> void:
	_look.incanter()
	_main.spawn_power(wpos, color, radius)


## Applique des dégâts. "pierce" (0 à 1) = part de l'armure ignorée.
func take_damage(amount: float, pierce: float, magic := false) -> void:
	if not alive:
		return
	_look.toucher()
	# Le bouclier d'un garde arrête les premiers coups ; la magie passe au travers.
	if _blocks > 0 and not magic:
		_blocks -= 1
		return
	# Le poison de l'alchimiste ronge l'armure : les autres tours frappent plus fort.
	var dmg: float = max(1.0, amount - armor * (1.0 - _poison_melt) * (1.0 - pierce))
	if magic:
		dmg *= _data.get("magic_factor", 1.0)
	elif ethereal:
		# Les armes ordinaires traversent les spectres sans presque les blesser.
		dmg *= GameData.ETHEREAL_FACTOR
	# Corrosion (arbre de l'alchimiste) : l'ennemi empoisonné encaisse plus.
	if is_poisoned():
		dmg *= 1.0 + Skills.corrode()
	_lose_hp(dmg * _guard)


## Empoisonne l'ennemi : dégâts continus qui ignorent l'armure.
## "melt" est la part d'armure rongée tant que dure le poison.
func apply_poison(dps: float, duration: float, spreads := true, melt := 0.0) -> void:
	if not alive or _immune.has("poison"):
		return
	# Seul le poison d'une fiole se transmet : celui reçu par contagion s'arrête là,
	# sinon il ferait le tour de la vague, loin de toute tour.
	if spreads or _poison_timer <= 0.0:
		_poison_spreads = spreads
	dps *= _data.get("poison_factor", 1.0)
	if ethereal:
		dps *= GameData.ETHEREAL_FACTOR
	_poison_dps = maxf(_poison_dps, dps)
	_poison_melt = maxf(_poison_melt, melt)
	_poison_timer = maxf(_poison_timer, duration)
	_look.empoisonner(true)


func is_poisoned() -> bool:
	return _poison_timer > 0.0


## Vrai si le poison peut lui nuire : l'alchimiste ne gaspille pas ses fioles sur les autres.
func can_be_poisoned() -> bool:
	return not _immune.has("poison")


func _lose_hp(amount: float) -> void:
	if _ward > 0.0:
		var absorbed := minf(_ward, amount)
		_ward -= absorbed
		amount -= absorbed
		if _ward <= 0.0:
			_look.proteger(false)
	hp -= amount
	_show_bar()
	if hp <= 0.0:
		_die()
	elif _rage == 1.0 and _data.has("rage") and hp < max_hp * _data["rage"]["below"]:
		_rage = _data["rage"]["speed"]
		_show_influence()


## Mort : animation de chute, puis l'ennemi s'enfonce dans le sol et disparaît.
func _die() -> void:
	alive = false
	_bar.visible = false
	if _can_rise:
		# Il se relèvera : la vague n'est pas finie, et sa mort ne rapporte encore rien.
		_can_rise = false
		_rise_timer = _data["rise"]["delay"]
		_cure()
		_look.tomber(false)
		return
	# Contagion (arbre de l'alchimiste) : le poison passe aux ennemis voisins.
	if is_poisoned() and _poison_spreads and Skills.contagion() > 0.0:
		for other in _main.enemies_in_range(wpos, Skills.contagion()):
			if other != self:
				other.apply_poison(_poison_dps * 0.7, 2.5, false, _poison_melt)
	died.emit(self)
	# Tour de siège, porteur de cercueil : ceux qu'ils transportent sautent à terre.
	var k := 0
	for ek in _data.get("spawn_on_death", {}):
		for n in _data["spawn_on_death"][ek]:
			_main.spawn_follower(ek, self, 6.0 * k)
			k += 1
	if Look.MACHINES.has(kind):
		_main.debris.planks(position)
	_look.tomber(true)
	_look.disparaitre().tween_callback(queue_free)


func _rise() -> void:
	alive = true
	hp = max_hp * _data["rise"]["hp"]
	_slow_timer = 0.0
	_stun_timer = 0.0
	_show_bar()
	_look.se_relever()
	_main.spawn_effect("grave", wpos)


## Or volé par un chef, à rendre au joueur quand il tombe.
func stolen_gold() -> int:
	return _powers.give_back() if _powers else 0


func apply_stun(duration: float) -> void:
	if not alive or _stun_timer > 0.0 or _stun_immune > 0.0 or _immune.has("stun"):
		return
	_stun_timer = duration
	_stun_immune = 1.5


func apply_slow(factor: float, duration: float) -> void:
	if _immune.has("slow"):
		return
	if _slow_timer <= 0.0 or factor < _slow_factor:
		_slow_factor = factor
	_slow_timer = max(_slow_timer, duration)
