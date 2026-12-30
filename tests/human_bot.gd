## Joueur simulé au comportement humain, pour tester les niveaux comme un vrai joueur.
##
## Contrairement au joueur de référence (smart_bot.gd), qui calcule la meilleure action
## quatre fois par seconde et connaît les vagues à venir, celui-ci :
##  - joue avec la souris : il clique sur les boutons du jeu et sur la carte ;
##  - met du temps à décider et à déplacer sa souris, et a des moments d'inattention ;
##  - ne connaît que les ennemis déjà vus (ou ceux des essais précédents, de mémoire) ;
##    il ne lit pas encore le bandeau « Prochaine vague » du jeu ;
##  - juge à l'œil : il ne compare que quelques cases et se trompe sur la valeur des tours ;
##  - clique parfois à côté ;
##  - réagit quand le château est touché, et apprend de ses défaites.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const SmartBot := preload("res://tests/smart_bot.gd")

## Profils de joueurs. Ce sont des hypothèses, pas des mesures sur de vrais joueurs :
##  think : secondes de réflexion entre deux actions (médiane) ; move : trajet de la souris ;
##  spots : nombre de cases comparées ; noise : erreur de jugement sur une case ;
##  belief : erreur durable sur la valeur de chaque type de tour ;
##  armor : part des contres comprise d'avance (0 = ignorée, 1 = comprise), pour chaque
##  ennemi ; elle augmente à chaque partie où cet ennemi a touché le château ;
##  patience : chance d'économiser pour la meilleure action au lieu de dépenser tout de suite ;
##  misclick : chance de cliquer une case à côté ; lapse : chance d'un moment d'inattention ;
##  early : chance de lancer la vague avant la fin du décompte ; speed : vitesse choisie ;
##  skills : façon d'acheter les compétences ; learn : part des erreurs corrigée par défaite.
const PROFILES := {
	"debutant": {"think": 2.8, "move": 1.1, "spots": 6, "noise": 0.5, "belief": 0.5, "armor": 0.25,
			"patience": 0.25, "misclick": 0.06, "lapse": 0.2, "early": 0.1, "speed": 1, "skills": "hasard",
			"learn": 0.15},
	"moyen": {"think": 1.6, "move": 0.8, "spots": 14, "noise": 0.3, "belief": 0.3, "armor": 0.65,
			"patience": 0.55, "misclick": 0.03, "lapse": 0.1, "early": 0.4, "speed": 2, "skills": "favorites",
			"learn": 0.2},
	"habitue": {"think": 0.9, "move": 0.5, "spots": 35, "noise": 0.15, "belief": 0.12, "armor": 0.95,
			"patience": 0.8, "misclick": 0.015, "lapse": 0.04, "early": 0.75, "speed": 3, "skills": "favorites",
			"learn": 0.25},
}

## Secondes pendant lesquelles le joueur reste en alerte après une fuite d'ennemi.
const ALERT_TIME := 12.0

## « Qu'est-ce qui me bat ? » : part de l'attention portée aux ennemis qui ont touché le
## château pendant ce niveau, et (souvenir plus vague) pendant un niveau précédent.
const FOCUS := 0.7
const FOCUS_OLD := 0.35

## Part de la menace que le joueur attribue aux ennemis des niveaux précédents, qu'il
## s'attend à revoir.
const HABIT := 0.35

## Hauteur maximale (en part de la tour) où l'on clique pour sélectionner une tour.
const TOWER_CLICK_HEIGHT := 0.7

## Types de clics comptés dans le bilan.
var stats := {"actions": 0, "misclicks": 0, "refused": 0, "dead_clicks": [], "missed_towers": 0, "tower_clicks": 0,
	"leaks": {}, "leak_waves": {}, "gold_sum": 0.0, "gold_n": 0, "seconds": 0.0}

var _p: Dictionary
var _rng := RandomNumberGenerator.new()
var _m
var _viewport: Viewport
var _beliefs := {}
var _spot_taste := {}

## Mémoire des essais précédents sur ce niveau : vague -> { type: points de vie }.
var _memory := {}
var _lane_memory := {}
var _attempt := 0

## Mémoire de toute la campagne : ennemis du niveau précédent, et nombre de parties où
## chaque type a touché le château.
var _usual := {}
var _burned := {}
var _burned_now := {}

## Vies perdues par type d'ennemi pendant la dernière partie où il y en a eu.
var _culprits := {}
var _culprits_level := -1
var _steps: Array = []
var _wait := 0.0
var _alert := 0.0
var _wants_early := false
var _early_wave := -1


func _init(profile: String, rng_seed: int) -> void:
	_p = PROFILES[profile]
	_rng.seed = rng_seed


## Nouveau niveau : le joueur oublie les vagues du précédent.
func new_level() -> void:
	if not _memory.is_empty():
		_usual.clear()
		for wave in _memory:
			for kind in _memory[wave]:
				_usual[kind] = _usual.get(kind, 0.0) + _memory[wave][kind]
	_memory.clear()
	_lane_memory.clear()
	_attempt = 0


## Nouvelle partie (premier essai ou nouvelle tentative) dans la scène « m ».
func start(m) -> void:
	_m = m
	_viewport = m.get_viewport()
	_steps.clear()
	_beliefs.clear()
	_spot_taste.clear()
	_alert = 0.0
	_early_wave = -1
	_burned_now.clear()
	_wait = _lognormal(_p["think"]) + 1.0
	for key in stats:
		if stats[key] is Dictionary or stats[key] is Array:
			stats[key].clear()
		else:
			stats[key] = 0
	# Les idées fausses s'atténuent à chaque défaite.
	for kind in GameData.TOWER_ORDER:
		_beliefs[kind] = exp(_rng.randfn(0.0, _p["belief"] * _wrongness()))
	m.tree_exiting.connect(func() -> void: _m = null)


## Après une défaite : le joueur corrige une part de ses erreurs, et se souvient des
## vagues rencontrées (voir _expected).
func remember_defeat() -> void:
	_attempt += 1


## À appeler à chaque image ; « real_delta » = temps réel du joueur, quelle que soit la
## vitesse du jeu.
func tick(real_delta: float) -> void:
	stats["seconds"] += real_delta
	stats["gold_sum"] += _m.gold
	stats["gold_n"] += 1
	_watch()
	_alert -= real_delta
	_wait -= real_delta
	if _wait > 0.0:
		return
	if _steps.is_empty():
		_decide()
	else:
		_steps.pop_front().call()
		_wait = _lognormal(_p["move"], 0.3)


# --- Ce que le joueur voit --------------------------------------------------

func _watch() -> void:
	for e in _m.enemies:
		if not is_instance_valid(e) or e.has_meta("vu"):
			continue
		e.set_meta("vu", true)
		var kind: String = e.kind
		var lane: int = maxi(0, _m.lanes.find(e._path))
		var wave: int = _m.wave_index
		if not _memory.has(wave):
			_memory[wave] = {}
			_lane_memory[wave] = {}
		var hp: float = GameData.ENEMIES[kind]["hp"]
		_memory[wave][kind] = _memory[wave].get(kind, 0.0) + hp
		_lane_memory[wave][lane] = _lane_memory[wave].get(lane, 0.0) + hp
		e.reached_end.connect(_on_leak)


func _on_leak(e) -> void:
	if _burned_now.is_empty():
		_culprits.clear()
		_culprits_level = _m.level["index"]
	_culprits[e.kind] = _culprits.get(e.kind, 0.0) + e.lives_cost
	if not _burned_now.has(e.kind):
		_burned_now[e.kind] = true
		_burned[e.kind] = _burned.get(e.kind, 0) + 1
	stats["leaks"][e.kind] = stats["leaks"].get(e.kind, 0) + e.lives_cost
	stats["leak_waves"][_m.wave_index] = stats["leak_waves"].get(_m.wave_index, 0) + e.lives_cost
	# Le joueur sursaute : il abrège sa réflexion en cours.
	if _alert <= 0.0 and _steps.is_empty():
		_wait = minf(_wait, _lognormal(0.7, 0.3))
	_alert = ALERT_TIME


## Ennemis et voies auxquels le joueur s'attend : ceux des deux dernières vagues vues
## et, après une défaite, ceux de la prochaine vague dont il se souvient.
func _expected() -> Array:
	var mix := {}
	var lane_w: Array = []
	lane_w.resize(_m.lanes.size())
	lane_w.fill(0.1)
	for w in [_m.wave_index - 1, _m.wave_index, _m.wave_index + 1]:
		if not _memory.has(w) or (w > _m.wave_index and _attempt == 0):
			continue
		for kind in _memory[w]:
			mix[kind] = mix.get(kind, 0.0) + _memory[w][kind]
		for lane in _lane_memory[w]:
			lane_w[lane] += _lane_memory[w][lane]
	_normalize(mix)
	var habits := _usual.duplicate()
	_normalize(habits)
	for kind in habits:
		mix[kind] = mix.get(kind, 0.0) + habits[kind] * HABIT
	if mix.is_empty():
		mix = {"peasant": 1.0}
	_normalize(mix)
	if not _culprits.is_empty():
		var focus := FOCUS if _culprits_level == _m.level["index"] else FOCUS_OLD
		var blamed := _culprits.duplicate()
		_normalize(blamed)
		for kind in mix:
			mix[kind] *= 1.0 - focus
		for kind in blamed:
			mix[kind] = mix.get(kind, 0.0) + blamed[kind] * focus
	var lane_total := 0.0
	for x in lane_w:
		lane_total += x
	for k in lane_w.size():
		lane_w[k] /= lane_total
	return [mix, lane_w]


func _normalize(mix: Dictionary) -> void:
	var total := 0.0
	for kind in mix:
		total += mix[kind]
	for kind in mix:
		mix[kind] /= total


# --- Décisions --------------------------------------------------------------

func _wrongness() -> float:
	return pow(1.0 - _p["learn"], _attempt)


func _lognormal(median: float, sigma := 0.5) -> float:
	return median * exp(_rng.randfn(0.0, sigma))


func _decide() -> void:
	var think := _lognormal(_p["think"])
	if _alert > 0.0:
		think *= 0.6
	elif _rng.randf() < _p["lapse"]:
		# Il regarde la bataille, ou ailleurs.
		think += _rng.randf_range(3.0, 9.0)
	_wait = think
	if _adjust_speed():
		return
	var action := _choose()
	if not action.is_empty():
		if action["kind"] == "build":
			_plan_build(action["type"], action["tile"])
		else:
			_plan_upgrade(action["tower"])
		return
	# Plus rien à acheter : lancer la vague suivante, ou attendre le décompte.
	if _m.can_start_wave():
		if _early_wave != _m.wave_index:
			_early_wave = _m.wave_index
			_wants_early = not _m.towers.is_empty() and _rng.randf() < _p["early"]
		if _wants_early:
			_steps.append(_press.bind(_m.hud.battle.wave_button, "vague",
					func() -> bool: return _m.wave_running))


## Accélère quand tout va bien ; ralentit en cas de danger, et après chaque défaite.
func _adjust_speed() -> bool:
	var wanted: int = 1 if _alert > 0.0 else maxi(1, _p["speed"] - _attempt)
	if int(Engine.time_scale) == wanted or not _m.wave_running:
		return false
	var before := Engine.time_scale
	_steps.append(_press.bind(_m.hud.battle.speed_button, "vitesse",
			func() -> bool: return not is_equal_approx(Engine.time_scale, before)))
	return true


## Ce que le joueur a envie de faire, ou {} s'il attend.
func _choose() -> Dictionary:
	var expected := _expected()
	var mix: Dictionary = expected[0]
	var lane_w: Array = expected[1]
	var lanes: Array = SmartBot.lane_tiles(_m)
	var defended: Array = SmartBot.defended(_m, lanes, mix)
	var options: Array = []
	var spots := _look_at_spots(lanes)
	for kind in GameData.TOWER_ORDER:
		if not _m.tower_available(kind):
			continue
		var price := Skills.cost(kind)
		var reach: float = Skills.stats(kind, 0)["range"]
		var trust: float = _beliefs[kind] * (_poison_trust() if kind == "poison" else 1.0)
		for tile in spots:
			var value := _banner_value(tile, reach, mix) if kind == "banner" else _worth(kind, 0, mix) \
					* SmartBot.cov_value(SmartBot.coverage(tile, reach, lanes), lane_w, defended)
			options.append({"kind": "build", "type": kind, "tile": tile, "price": price,
					"score": value * trust * _taste(tile) / price})
	for tw in _m.towers.values():
		if not tw.can_upgrade():
			continue
		var gain: float
		if tw.kind == "banner":
			gain = _banner_value(tw.tile, tw.stats()["range"], mix) * 0.5
		else:
			gain = (_worth(tw.kind, tw.level + 1, mix) - _worth(tw.kind, tw.level, mix)) \
					* SmartBot.cov_value(SmartBot.coverage(tw.tile, tw.stats()["range"], lanes), lane_w, defended)
		options.append({"kind": "upgrade", "tower": tw, "price": tw.upgrade_cost(),
				"score": gain * _beliefs[tw.kind] * _taste(tw.tile) / tw.upgrade_cost()})
	options.sort_custom(func(a, b) -> bool: return a["score"] > b["score"])
	if options.is_empty() or options[0]["score"] <= 0.0:
		return {}
	if options[0]["price"] <= _m.gold:
		return options[0]
	# Le meilleur choix est trop cher : économiser, ou se rabattre sur ce qu'on peut payer.
	if _alert <= 0.0 and _rng.randf() < _p["patience"]:
		return {}
	for o in options:
		if o["price"] <= _m.gold:
			return o
	return {}


## L'alchimiste est lent à tuer seul : un joueur averti attend d'avoir d'autres tours à épauler.
func _poison_trust() -> float:
	var others := 0
	for tw in _m.towers.values():
		if tw.kind != "poison":
			others += 1
	return lerpf(1.0, minf(1.0, others / 5.0), _p["armor"])


## Force d'une tour telle que le joueur la perçoit : un ennemi dont il n'a pas compris
## la parade (armure, spectre) est jugé comme un simple pillard.
func _worth(kind: String, lvl: int, mix: Dictionary) -> float:
	var plain := SmartBot.eff_dps(kind, lvl, {"peasant": 1.0})
	var total := 0.0
	for foe in mix:
		var knows: float = 1.0 - (1.0 - _p["armor"]) * pow(0.5, _burned.get(foe, 0))
		total += mix[foe] * lerpf(plain, SmartBot.eff_dps(kind, lvl, {foe: 1.0}), knows)
	return total


## Valeur d'un étendard : une part de la force des tours qu'il renforcerait.
func _banner_value(tile: Vector2i, reach: float, mix: Dictionary) -> float:
	var total := 0.0
	for tw in _m.towers.values():
		if tw.kind != "banner" and _m.aura_for(tw)[0] <= 0.0 \
				and Vector2(tw.tile - tile).length() * SmartBot.TILE <= reach:
			total += _worth(tw.kind, tw.level, mix) * 0.3 * 5.0
	return total


## Goût du joueur pour une case : une erreur d'appréciation fixe pendant la partie.
func _taste(tile: Vector2i) -> float:
	if not _spot_taste.has(tile):
		_spot_taste[tile] = exp(_rng.randfn(0.0, _p["noise"] * _wrongness()))
	return _spot_taste[tile]


## Quelques cases libres au bord du chemin, prises au hasard : on ne compare pas tout.
## En alerte, le joueur regarde la fin du chemin, près du château.
func _look_at_spots(lanes: Array) -> Array:
	var near: Array = []
	for x in _m.COLS:
		for y in _m.ROWS:
			var tile := Vector2i(x, y)
			if not _m.can_build(tile):
				continue
			var d := _path_distance(tile, lanes)
			if d <= 2 and (d == 1 or _rng.randf() < 0.3):
				near.append(tile)
	if _alert > 0.0:
		var gate: Vector2i = _m.level["castle"].position
		var close: Array = near.filter(func(t: Vector2i) -> bool: return Vector2(t - gate).length() < 7.0)
		if not close.is_empty():
			near = close
	var out: Array = []
	while not near.is_empty() and out.size() < _p["spots"]:
		out.append(near.pop_at(_rng.randi() % near.size()))
	return out


func _path_distance(tile: Vector2i, lanes: Array) -> int:
	var best := 99
	for tiles in lanes:
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				if tiles.has(tile + Vector2i(dx, dy)):
					best = mini(best, maxi(absi(dx), absi(dy)))
	return best


# --- Souris -----------------------------------------------------------------

func _plan_build(kind: String, tile: Vector2i) -> void:
	stats["actions"] += 1
	_steps.append(func() -> void:
		if _m.build_kind != kind:
			_press(_m.hud.battle.tower_buttons[kind], "tour " + kind, func() -> bool: return _m.build_kind == kind))
	_steps.append(func() -> void:
		if _m.build_kind != kind:
			return
		var aim := tile
		if _rng.randf() < _p["misclick"]:
			stats["misclicks"] += 1
			aim += Vector2i(_rng.randi_range(-1, 1), _rng.randi_range(-1, 1))
		var free: bool = _m.can_build(aim)
		var paid: bool = _m.gold >= Skills.cost(kind)
		_click(_tile_on_screen(aim))
		if _m.towers.has(aim) and free:
			return
		if free and paid:
			stats["dead_clicks"].append("case %s" % aim)
			_steps.append(_cancel)
		else:
			# Refusé (chemin, eau, plus assez d'or) : il retente ou renonce.
			stats["refused"] += 1
			_steps.append(_cancel))


func _plan_upgrade(tw) -> void:
	stats["actions"] += 1
	_steps.append(_click_tower.bind(tw, TOWER_CLICK_HEIGHT))
	_steps.append(func() -> void:
		if not is_instance_valid(tw):
			return
		if _m.selected_tower != tw:
			# Raté : il vise cette fois le pied de la tour.
			_click_tower(tw, 0.0))
	_steps.append(func() -> void:
		if not is_instance_valid(tw) or _m.selected_tower != tw or _m.gold < tw.upgrade_cost():
			return
		var before: int = tw.level
		_press(_m.hud.battle.upgrade_button, "améliorer", func() -> bool: return tw.level > before))
	_steps.append(_cancel)


## Clique sur le corps de la tour, entre son pied et « top » (part de sa hauteur).
func _click_tower(tw, top: float) -> void:
	stats["tower_clicks"] += 1
	var h := tower_height(tw) * _rng.randf_range(0.0, top)
	_click(_m.camera.unproject_position(tw.global_position + Vector3(0, h, 0)))
	if _m.selected_tower != tw:
		stats["missed_towers"] += 1


## Clic droit : annule la construction ou la sélection en cours.
func _cancel() -> void:
	_click(_tile_on_screen(Vector2i(8, 5)), MOUSE_BUTTON_RIGHT)


## Appuie sur un bouton de l'interface et vérifie que « worked » devient vrai.
func _press(button: Button, what: String, worked: Callable) -> void:
	if not button.is_visible_in_tree() or button.disabled:
		return
	_click(button.get_global_rect().get_center())
	if not worked.call():
		stats["dead_clicks"].append(what)


func _tile_on_screen(tile: Vector2i) -> Vector2:
	return _m.camera.unproject_position(_m.tile_3d(tile))


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	click(_viewport, at, button)


## Clic complet (déplacement, appui, relâchement) envoyé au jeu comme par une vraie souris.
static func click(viewport: Viewport, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	viewport.push_input(motion, true)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		viewport.push_input(ev, true)


## Hauteur visible d'une tour, en mètres.
static func tower_height(tw) -> float:
	var top := 0.0
	for mi in tw.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh and mi.is_visible_in_tree():
			top = maxf(top, (mi.global_transform * mi.get_aabb()).end.y - tw.global_position.y)
	return top


# --- Entre deux niveaux -----------------------------------------------------

## Dépense les étoiles gagnées dans l'arbre de compétences.
func spend_stars(used: Dictionary) -> void:
	if _p["skills"] == "hasard" and _rng.randf() < 0.5:
		return # Un débutant oublie souvent l'arbre de compétences.
	while true:
		var buyable: Array = Skills.LIST.filter(func(s: Array) -> bool: return Skills.can_buy(s))
		if buyable.is_empty():
			return
		var pick: Array = buyable[_rng.randi() % buyable.size()]
		if _p["skills"] == "favorites":
			for s in buyable:
				if used.get(s[1], 0) * 10 - s[4] > used.get(pick[1], 0) * 10 - pick[4]:
					pick = s
		Skills.buy(pick[0])
