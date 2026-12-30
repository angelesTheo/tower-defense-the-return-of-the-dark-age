## Test des monstres, des généraux et des boss : fiches complètes, places dans la campagne,
## particularités et pouvoirs.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/monsters_test.gd
extends SceneTree

const GameData := preload("res://scripts/game_data.gd")
const Bestiary := preload("res://scripts/bestiary.gd")
const Casting := preload("res://scripts/casting.gd")
const Levels := preload("res://scripts/levels.gd")
const Powers := preload("res://scripts/powers.gd")
const DefeatTips := preload("res://scripts/defeat_tips.gd")
const Achievements := preload("res://scripts/achievements.gd")

var failures := 0
var checks := 0
var m


func _initialize() -> void:
	Achievements.sandbox = true
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("ÉCHEC ", what)


func _run() -> void:
	_test_sheets()
	_test_campaign()
	Levels.current = 0
	m = load("res://scenes/main.tscn").instantiate()
	m.show_intro = false
	root.add_child(m)
	await process_frame
	m.gold = 100000
	m.level["towers"] = GameData.TOWER_ORDER
	_test_traits()
	_test_auras()
	_test_blocking()
	_test_powers()
	_test_rising()
	_test_achievements()
	await _test_chief_screen()
	m.queue_free()
	print("Terminé : %d vérifications, %d échec(s)" % [checks, failures])
	quit(1 if failures > 0 else 0)


# --- Fiches et campagne -------------------------------------------------------

func _test_sheets() -> void:
	var hinted := Bestiary.WAVE_HINTS.map(func(h: Array) -> String: return h[0])
	for kind: String in Bestiary.ENEMIES:
		var d: Dictionary = Bestiary.ENEMIES[kind]
		for key in ["name", "plural", "hp", "speed", "armor", "reward", "lives", "radius"]:
			check(d.has(key), "%s : « %s » manque" % [kind, key])
		check(DefeatTips.TIPS.has(kind), "%s : indice de défaite" % kind)
		for follower in Bestiary.followers(kind):
			check(Bestiary.ENEMIES.has(follower), "%s fait venir un ennemi inconnu : %s" % [kind, follower])
		if d.has("chief"):
			check(d["chief"] in ["general", "boss"] and d.has("motto") and d.has("powers"), "%s : fiche de chef" % kind)
			for p in d["powers"]:
				check(p["id"] == "block" or Powers.COLORS.has(p["id"]), "%s : pouvoir « %s » connu" % [kind, p["id"]])
		else:
			check(Casting.COST.has(kind) and Levels.INTERVAL.has(kind), "%s : force et intervalle" % kind)
			check(kind in ["peasant", "soldier"] or hinted.has(kind), "%s : indice de vague" % kind)


func _test_campaign() -> void:
	var seen := {}
	for i in Levels.count():
		var waves: Array = Levels.get_level(i)["waves"]
		var chiefs := []
		for w in waves.size():
			for g in waves[w]:
				seen[g["type"]] = mini(seen.get(g["type"], 999), i)
				check(int(g["count"]) >= 1 and int(g["lane"]) < Levels.get_level(i)["lanes"].size(), "niveau %d : groupe" % i)
				if Bestiary.is_chief(g["type"]):
					chiefs.append(g["type"])
					check(w == waves.size() - 1, "niveau %d : le chef arrive à la dernière vague" % (i + 1))
		if i % 10 == 4 or i % 10 == 9:
			var rank: String = "general" if i % 10 == 4 else "boss"
			check(not chiefs.is_empty() and Bestiary.ENEMIES[chiefs[0]]["chief"] == rank, "niveau %d : un %s" % [i + 1, rank])
		else:
			check(chiefs.is_empty() or i == 96, "niveau %d : pas de chef" % (i + 1))
	for kind: String in Bestiary.ENEMIES:
		if kind != "vorgrim":
			check(seen.has(kind), "%s apparaît dans la campagne" % kind)
	for chapter in Casting.ROSTER.size():
		for role in Casting.ROSTER[chapter]:
			for kind in Casting.ROSTER[chapter][role]:
				var from: int = Casting.ROSTER[chapter][role][kind]
				check(int(from / 10.0) == chapter, "%s : niveau %d hors du chapitre" % [kind, from + 1])
				var first: int = seen.get(kind, 999)
				check(first <= from, "%s se montre dès le niveau %d (vu au %d)" % [kind, from + 1, first + 1])


# --- Outils --------------------------------------------------------------------

## Ennemi posé au milieu de la carte, sur sa route.
func _foe(kind: String, distance := 0.0):
	var e = m._spawn_enemy(kind)
	e.advance(_entry() + 200.0 + distance)
	return e


## Distance entre le point d'apparition et le bord de la carte.
func _entry() -> float:
	var path: PackedVector2Array = m.lanes[0]
	return path[0].distance_to(path[1])


func _clear() -> void:
	for e in m.enemies.duplicate():
		e.free()
	m.enemies.clear()


func _wait(e, seconds: float) -> void:
	for i in int(round(seconds * 60)):
		if is_instance_valid(e):
			e._process(1.0 / 60.0)


func _tower(near: Vector2, kind := "archer"):
	var best := Vector2i(-1, -1)
	var best_d := INF
	for x in m.COLS:
		for y in m.ROWS:
			var t := Vector2i(x, y)
			if m.can_build(t) and m.tile_center(t).distance_to(near) < best_d:
				best_d = m.tile_center(t).distance_to(near)
				best = t
	m.try_build(best, kind)
	return m.towers[best]


# --- Particularités ---------------------------------------------------------------

func _test_traits() -> void:
	var g = _foe("royal_guard")
	for i in 6:
		g.take_damage(50.0, 1.0)
	check(g.hp == g.max_hp, "garde des anciens rois : ses six premiers coups sont arrêtés")
	g.take_damage(50.0, 1.0)
	check(is_equal_approx(g.hp, g.max_hp - 50.0), "garde des anciens rois : le septième porte")
	var g2 = _foe("royal_guard")
	g2.take_damage(20.0, 1.0, true)
	check(g2.hp < g2.max_hp, "la magie traverse le bouclier d'un garde")

	var b = _foe("burned")
	b.apply_poison(50.0, 3.0)
	check(not b.is_poisoned(), "brûlé : insensible au poison")
	var f = _foe("frozen")
	f.apply_slow(0.3, 2.0)
	check(f._pace() == 1.0, "pillard gelé : ne ralentit pas")
	var st = _foe("statue")
	st.apply_stun(2.0)
	st.apply_slow(0.3, 2.0)
	check(st._pace() == 1.0, "statue : ni ralentie ni étourdie")
	var ob = _foe("obsidian_guard")
	ob.take_damage(100.0, 1.0, true)
	check(is_equal_approx(ob.max_hp - ob.hp, 30.0), "garde d'obsidienne : 30 % des dégâts magiques")

	var mud = _foe("mudman")
	mud.take_damage(150.0, 1.0)
	var hurt: float = mud.hp
	_wait(mud, 2.0)
	check(is_equal_approx(snappedf((mud.hp - hurt) / mud.max_hp, 0.001), 0.07),
			"bourbeux : se reforme de 3,5 % par seconde")
	mud.apply_poison(0.001, 3.0)
	hurt = mud.hp
	_wait(mud, 1.0)
	check(mud.hp <= hurt, "bourbeux empoisonné : ne se reforme plus")

	var bear = _foe("bear")
	bear.take_damage(bear.max_hp * 0.4, 1.0)
	check(bear._pace() == 1.0, "ours : calme au-dessus de la moitié de sa vie")
	bear.take_damage(bear.max_hp * 0.2, 1.0)
	check(is_equal_approx(bear._pace(), 1.7), "ours : enragé en dessous")

	var boar = _foe("boar", -150.0)
	var paces := []
	for i in 60 * 7:
		boar._process(1.0 / 60.0)
		paces.append(boar._pace())
	check(is_equal_approx(paces.min(), 1.0) and is_equal_approx(paces.max(), 2.4), "sanglier : marche, puis charge")

	var pikes = _tower(_foe("gargoyle").wpos, "pikemen")
	_clear()
	var gar = _foe("gargoyle")
	gar.wpos = pikes.wpos + Vector2(20, 0)
	pikes._cooldown = 0.0
	pikes._process(0.1)
	check(gar.hp == gar.max_hp, "gargouille : hors d'atteinte des piques")
	var sol = _foe("soldier")
	sol.wpos = pikes.wpos + Vector2(20, 0)
	pikes._cooldown = 0.0
	pikes._process(0.1)
	check(sol.hp < sol.max_hp and gar.hp == gar.max_hp, "les piques frappent ceux qui marchent")
	var coffin = _foe("coffin_bearer")
	var before: int = m.enemies.size()
	coffin.take_damage(99999.0, 1.0)
	check(m.enemies.size() == before + 2 and m.enemies[-1].kind == "ghoul",
			"porteur de cercueil : trois goules en sortent")
	_clear()


func _test_auras() -> void:
	var s = _foe("soldier")
	var drum = _foe("drummer")
	_wait(drum, 0.1)
	check(is_equal_approx(s._pace(), 1.25) and drum._pace() == 1.0, "tambour : ses voisins pressent le pas, pas lui")
	_wait(s, 0.6)
	check(s._pace() == 1.0, "tambour : l'effet cesse quand on s'éloigne de lui")
	_clear()
	s = _foe("soldier")
	s.max_hp = 1000.0
	s.hp = 1000.0
	var pav = _foe("pavisier")
	_wait(pav, 0.1)
	s.take_damage(100.0, 1.0)
	check(is_equal_approx(s.hp, 930.0), "pavoisier : ses voisins subissent 70 % des dégâts")
	_clear()
	s = _foe("soldier")
	s.take_damage(s.max_hp * 0.5, 1.0)
	var hurt: float = s.hp
	var aco = _foe("acolyte")
	for i in 60:
		aco._process(1.0 / 60.0)
		s._process(1.0 / 60.0)
	check(absf((s.hp - hurt) / s.max_hp - 0.04) < 0.005, "acolyte : ses voisins retrouvent 4 % de leur vie par seconde")
	_clear()


# --- Chefs -----------------------------------------------------------------------

func _test_blocking() -> void:
	var skarn = _foe("skarn")
	var near = _tower(skarn.wpos)
	var foe = _foe("soldier")
	foe.wpos = near.wpos
	near.block(5.0, "glace", Color.WHITE)
	near._cooldown = 0.0
	var shots: int = m._fx.get_child_count()
	near._process(1.0)
	check(near.is_blocked() and m._fx.get_child_count() == shots, "tour bloquée : elle ne tire plus")
	near._process(4.5)
	check(not near.is_blocked() and not near.can_be_blocked(), "tour libérée : elle a un répit")
	near._process(0.1)
	check(m._fx.get_child_count() > shots, "tour libérée : elle tire de nouveau")
	near._process(near.BLOCK_REST)
	check(near.can_be_blocked(), "après son répit, elle peut être bloquée de nouveau")
	var flag = _tower(skarn.wpos, "banner")
	check(not flag.can_be_blocked(), "un étendard ne se bloque pas")
	_wait(skarn, 9.0 * Powers.FIRST_WAIT + 0.1)
	var frozen: int = m.towers.values().filter(func(t) -> bool: return t.is_blocked()).size()
	check(frozen == 1, "Skarn : une tour prise dans la glace (%d)" % frozen)
	_clear()


func _test_powers() -> void:
	# Hors de la carte, un chef n'use pas de ses pouvoirs.
	var far = m._spawn_enemy("malgrave")
	far.speed = 0.0
	_wait(far, 8.0)
	check(m.enemies.size() == 1, "Malgrave : aucun mort relevé avant d'entrer sur la carte")
	_clear()
	for case in [["malgrave", "peasant", 3], ["roderic", "rider", 2], ["constable", "obsidian_guard", 1],
			["gravedigger", "ghoul", 3]]:
		var chief = _foe(case[0])
		chief.speed = 0.0
		_wait(chief, _first_wait(case[0], 0) + 0.1)
		var came: Array = m.enemies.filter(func(e) -> bool: return e.kind == case[1])
		check(came.size() == case[2], "%s : %d renforts (%d)" % [chief.display_name(), case[2], came.size()])
		if case[0] == "gravedigger":
			check(came.all(func(e) -> bool: return e.progress > chief.progress), "Fossoyeur : les goules sortent devant lui")
		_clear()

	var grim = _foe("grimoald")
	_wait(grim, _first_wait("grimoald", 0) + 0.1)
	check(grim.has_ward(), "Grimoald : bouclier de runes")
	grim.take_damage(grim.max_hp * 0.05, 1.0)
	check(grim.hp == grim.max_hp and grim.has_ward(), "le bouclier absorbe les coups")
	grim.take_damage(grim.max_hp * 0.05, 1.0)
	check(grim.hp < grim.max_hp and not grim.has_ward(), "puis il cède")
	_clear()

	for case in [["aldemar", "_guard", 0.5], ["octave", "_haste", 1.7], ["mist_queen", "ethereal", true]]:
		var chief = _foe(case[0])
		var ally = _foe("soldier")
		chief.speed = 0.0
		_wait(chief, _first_wait(case[0], 0) + 0.1)
		check(ally.get(case[1]) == case[2], "%s : effet sur ses voisins" % chief.display_name())
		ally.speed = 0.0
		_wait(ally, 4.6)
		check(ally._guard == 1.0 and ally._haste == 1.0 and not ally.ethereal, "%s : l'effet passe" % chief.display_name())
		_clear()

	var boat = _foe("ferryman")
	var troop = _foe("soldier")
	boat.speed = 0.0
	troop.speed = 0.0
	var at: float = troop.progress
	_wait(boat, _first_wait("ferryman", 0) + 0.1)
	check(is_equal_approx(troop.progress, at + 80.0), "Passeur : ses voisins avancent d'un bond")
	troop.advance(troop.distance_left() - 170.0)
	boat.advance(boat.distance_left() - 170.0)
	_wait(boat, 9.0)
	check(troop.distance_left() >= Powers.SAFE_DISTANCE - 0.1, "Passeur : jamais jusqu'aux portes du château")
	_clear()

	var thief = _foe("morgane")
	thief.speed = 0.0
	var gold: int = m.gold
	_wait(thief, 6.0 * 12)
	check(m.gold == gold - 72, "Morgane : vole 72 pièces au plus (%d)" % (gold - m.gold))
	m.level["bounty"] = 0.0
	thief.take_damage(99999.0, 1.0)
	check(m.gold == gold, "Morgane : rend l'or volé en tombant")
	m.level["bounty"] = 1.0
	_clear()

	var admiral = _foe("drowned_admiral")
	var sailor = _foe("drowned")
	admiral.speed = 0.0
	sailor.take_damage(sailor.max_hp * 0.5, 1.0)
	_wait(admiral, _first_wait("drowned_admiral", 1) + 0.1)
	check(sailor.hp > sailor.max_hp * 0.65, "Amiral Noyé : la marée soigne ses noyés")
	_clear()

	var har = _foe("harduin")
	har.apply_slow(0.3, 3.0)
	check(har._pace() == 1.0, "Harduin : rien ne le ralentit")
	_clear()


func _first_wait(kind: String, power: int) -> float:
	return Bestiary.ENEMIES[kind]["powers"][power]["every"] * Powers.FIRST_WAIT


func _test_rising() -> void:
	for kind in ["scarecrow", "malgrave_risen"]:
		var e = _foe(kind)
		var dead := [0]
		e.died.connect(func(_e) -> void: dead[0] += 1)
		e.take_damage(99999.0, 1.0)
		check(not e.alive and dead[0] == 0 and m.enemies.has(e), "%s : à terre, mais pas vaincu" % kind)
		check(m.enemies_in_range(e.wpos, 5.0).is_empty(), "%s : à terre, on ne le vise plus" % kind)
		_wait(e, Bestiary.ENEMIES[kind]["rise"]["delay"] + 0.1)
		check(e.alive and is_equal_approx(e.hp, e.max_hp * Bestiary.ENEMIES[kind]["rise"]["hp"]), "%s : se relève" % kind)
		e.take_damage(99999.0, 1.0)
		check(not e.alive and dead[0] == 1, "%s : vaincu pour de bon" % kind)
		_clear()

	# La tour de Vorgrim libère le Briseur.
	var tower = _foe("vorgrim_tower")
	tower.take_damage(99999.0, 1.0)
	var out: Array = m.enemies.map(func(e) -> String: return e.kind)
	check(out.count("vorgrim") == 1 and out.count("soldier") == 4, "tour de Vorgrim : le Briseur en sort (%s)" % [out])
	_clear()


# --- Succès et écran ------------------------------------------------------------

## Un même général abattu dix fois ne compte qu'une fois ; la tour de Vorgrim ne compte pas.
func _test_achievements() -> void:
	check(Achievements.chiefs("general").size() == 10 and Achievements.chiefs("boss").size() == 9,
			"10 généraux et 9 boss à vaincre")
	for a in Achievements.LIST:
		if a[3].begins_with("kills_"):
			check(Bestiary.ENEMIES.has(a[3].trim_prefix("kills_")), "succès « %s » : ennemi connu" % a[1])
	for id in [["generals", 10], ["bosses", 9]]:
		check(Achievements.LIST.any(func(a: Array) -> bool: return a[3] == id[0] and a[4] == id[1]),
				"un succès récompense tous les chefs (%s)" % id[0])
	Achievements._data().set_value("stats", "generals", 0)
	Achievements._data().set_value("stats", "bosses", 0)
	for kind in Bestiary.ENEMIES:
		Achievements._data().set_value("stats", "kills_" + kind, 0)
	for k in 10:
		Achievements.enemy_killed("skarn")
	Achievements.enemy_killed("vorgrim_tower")
	check(Achievements.stat("generals") == 1 and Achievements.stat("bosses") == 0, "chaque chef compte une fois")
	for kind in Achievements.chiefs("general") + Achievements.chiefs("boss"):
		Achievements.enemy_killed(kind)
	check(Achievements.stat("generals") == 10 and Achievements.stat("bosses") == 9, "tous les chefs vaincus")


## Un chef a sa barre de vie et son annonce ; quand il tombe, la barre disparaît.
func _test_chief_screen() -> void:
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()
	var bars = m.hud.battle._chiefs
	bars._queue.clear()
	bars._left = 0.0
	var e = m._spawn_enemy("skarn", 0)
	e.set_process(false)
	bars.tick(0.1)
	bars.tick(0.1)
	check(bars._bars[0].visible and not bars._bars[1].visible, "une barre pour un chef")
	check(bars._bars[0].title.text == e.display_name() and bars._name.text == e.display_name(), "le nom du chef")
	check(bars._news.visible and bars._motto.text == Bestiary.ENEMIES["skarn"]["motto"], "son pouvoir est annoncé")
	e.hp = e.max_hp / 2.0
	bars.tick(0.1)
	check(is_equal_approx(bars._bars[0].life, 0.5), "la barre suit la vie du chef")
	for k in 60:
		bars.tick(0.1)
	check(not bars._news.visible, "l'annonce s'efface")
	m._spawn_enemy("peasant", 0)
	bars.tick(0.1)
	check(not bars._bars[1].visible, "pas de barre pour les troupes")
	m.enemies.erase(e)
	e.free()
	bars.tick(0.1)
	check(not bars._bars[0].visible, "la barre disparaît avec le chef")
	await process_frame
