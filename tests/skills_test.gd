## Test de l'arbre de compétences : données, règles d'achat, sauvegarde et effets en jeu.
## Lancement : godot --headless --fixed-fps 60 --path . -s tests/skills_test.gd
extends SceneTree

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const Achievements := preload("res://scripts/achievements.gd")
const Levels := preload("res://scripts/levels.gd")
const DefeatTips := preload("res://scripts/defeat_tips.gd")

## Clés d'effet utilisées par chaque tour (une compétence ne doit pas en viser d'autres).
const KEYS_BY_TOWER := {
	"pikemen": ["dmg", "range", "rate", "cost", "upgrade", "pierce", "slow", "slow_time", "crit", "stun", "stun_time"],
	"archer": ["dmg", "range", "rate", "cost", "upgrade", "pierce", "crit", "double"],
	"catapult": ["dmg", "range", "rate", "cost", "upgrade", "pierce", "splash", "stun", "stun_time"],
	"poison": ["dmg", "range", "rate", "cost", "upgrade", "splash", "poison_time", "corrode", "contagion"],
	"mage": ["dmg", "range", "rate", "cost", "upgrade", "crit", "chain", "jump", "falloff", "frost"],
	"bombard": ["dmg", "range", "rate", "cost", "upgrade", "pierce", "splash", "crit", "stun", "stun_time"],
	"trebuchet": ["dmg", "range", "rate", "cost", "upgrade", "pierce", "splash", "stun", "stun_time"],
	"banner": ["range", "cost", "upgrade", "aura", "aura_pierce"],
}
const SECONDS := ["slow_time", "poison_time", "stun_time"]

var failures := 0
var checks := 0


func _initialize() -> void:
	Achievements.sandbox = true
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("ÉCHEC ", what)


func _run() -> void:
	_test_data()
	_test_rules()
	_test_stars()
	_test_save()
	await _test_effects()
	print("Terminé : %d vérifications, %d échec(s)" % [checks, failures])
	quit(1 if failures > 0 else 0)


# --- Données ----------------------------------------------------------------

func _test_data() -> void:
	var ids := {}
	var per_tower := {}
	var cost_tower := {}
	for s in Skills.LIST:
		check(not ids.has(s[0]), "identifiant en double : " + s[0])
		ids[s[0]] = s
		per_tower[s[1]] = per_tower.get(s[1], 0) + 1
		cost_tower[s[1]] = cost_tower.get(s[1], 0) + s[4]
	var total := 0
	for kind in GameData.TOWER_ORDER:
		check(per_tower.get(kind, 0) >= 10, "%s : au moins 10 compétences (%d)" % [kind, per_tower.get(kind, 0)])
		total += cost_tower.get(kind, 0)
	var campaign_stars := 3 * Levels.count()
	check(total <= campaign_stars,
			"tout l'arbre (%d étoiles) s'achète avec les %d étoiles de la campagne" % [total, campaign_stars])
	for s in Skills.LIST:
		for r in s[5]:
			check(ids.has(r), "%s : prérequis %s existe" % [s[0], r])
			if ids.has(r):
				check(ids[r][1] == s[1], "%s : prérequis %s dans le même arbre" % [s[0], r])
				check(ids[r][4] <= s[4], "%s : prérequis %s pas plus cher" % [s[0], r])
		for k in s[6]:
			check(KEYS_BY_TOWER[s[1]].has(k), "%s : effet « %s » utile à cette tour" % [s[0], k])
		# Chaque nombre des effets doit apparaître dans la description affichée.
		var desc: String = s[3].replace(",", ".")
		for k in s[6]:
			if k in ["slow", "contagion", "chain"]:
				continue
			var v: float = s[6][k] if k in SECONDS else s[6][k] * 100.0
			var txt := ("%d" % int(round(v))) if is_equal_approx(v, round(v)) else ("%.1f" % v)
			check(desc.contains(txt), "%s : la description mentionne %s pour « %s »" % [s[0], txt, k])
	# Chaque compétence change réellement quelque chose (effet branché).
	for s in Skills.LIST:
		_own_only([])
		var before := _snapshot(s[1])
		_own_only([s[0]])
		var after := _snapshot(s[1])
		check(before != after, "%s : modifie les statistiques de la tour" % s[0])
	_own_only([])


func _own_only(list: Array) -> void:
	var d := Achievements._data()
	if d.has_section("competences"):
		d.erase_section("competences")
	for id in list:
		d.set_value("competences", id, true)
	Skills.clear_cache()


func _snapshot(kind: String) -> Dictionary:
	return {"s0": Skills.stats(kind, 0), "s2": Skills.stats(kind, 2), "cost": Skills.cost(kind),
		"up": Skills.upgrade_cost(kind, 1), "corrode": Skills.corrode(), "contagion": Skills.contagion()}


# --- Règles d'achat ---------------------------------------------------------

func _set_stars(n: int) -> void:
	var d := Achievements._data()
	if d.has_section("etoiles"):
		d.erase_section("etoiles")
	d.set_value("etoiles", "n0", n)


func _test_rules() -> void:
	Achievements.admin = false
	Levels.sandbox_unlocked = 0
	Skills.reset()
	_set_stars(0)
	var g := Skills.get_skill
	check(not Skills.can_buy(g.call("pi_portee")), "sans étoile, aucun achat")
	check(not Skills.buy("pi_portee"), "buy() refuse sans étoile")
	_set_stars(1)
	check(Skills.buy("pi_portee"), "1 étoile : achat d'une compétence à 1 étoile")
	check(Skills.stars_left() == 0, "l'étoile est dépensée")
	check(not Skills.buy("pi_portee"), "pas d'achat en double")
	_set_stars(10)
	check(not Skills.can_buy(g.call("pi_cadence")), "prérequis manquant : achat refusé")
	check(Skills.buy("pi_degats") and Skills.buy("pi_cadence"), "prérequis acheté : achat accepté")
	check(Skills.stars_left() == 7, "étoiles restantes = total - dépensées (%d)" % Skills.stars_left())
	_set_stars(7)
	Skills.buy("pi_perce")
	Skills.buy("pi_ralenti")
	check(Skills.stars_left() == 0 and not Skills.can_buy(g.call("pi_precis")), "pas assez d'étoiles : achat refusé")
	# Tours verrouillées : compétences achetables seulement une fois la tour atteinte.
	_set_stars(50)
	for kind in ["archer", "catapult", "poison", "mage", "bombard", "trebuchet", "banner"]:
		var first: Array = []
		for s in Skills.LIST:
			if s[1] == kind and s[5].is_empty():
				first = s
				break
		var u: int = Skills.TOWER_UNLOCK[kind]
		Levels.sandbox_unlocked = u - 1
		check(not Skills.can_buy(first), "%s verrouillée avant le niveau %d" % [kind, u + 1])
		Levels.sandbox_unlocked = u
		check(Skills.can_buy(first), "%s ouverte au niveau %d" % [kind, u + 1])
	# Réinitialisation gratuite.
	Skills.reset()
	check(Skills.spent() == 0 and Skills.stars_left() == 50, "réinitialisation : toutes les étoiles rendues")
	# Tout l'arbre s'achète avec les étoiles de toute la campagne.
	Levels.sandbox_unlocked = Levels.count() - 1
	_set_stars(3 * Levels.count())
	var bought := true
	while bought:
		bought = false
		for s in Skills.LIST:
			if Skills.buy(s[0]):
				bought = true
	var n_owned := 0
	for s in Skills.LIST:
		n_owned += int(Skills.owned(s[0]))
	check(n_owned == Skills.LIST.size(), "les %d compétences s'achètent toutes (%d)" % [Skills.LIST.size(), n_owned])
	# Mode admin : +99 étoiles et tout ouvert ; à la désactivation, rien en négatif.
	Skills.reset()
	Levels.sandbox_unlocked = 0
	_set_stars(5)
	Achievements.admin = true
	check(Skills.stars_left() == 104, "mode admin : 99 étoiles de plus")
	check(Skills.can_buy(g.call("po_degats")), "mode admin : arbres de toutes les tours ouverts")
	for s in Skills.LIST:
		Skills.buy(s[0])
	Achievements.admin = false
	check(Skills.stars_left() < 0, "sans correction, le compte d'étoiles serait négatif")
	check(Skills.fit_to_stars() and Skills.spent() == 0 and Skills.stars_left() == 5,
			"admin désactivé : compétences rendues, compte positif")
	check(not Skills.fit_to_stars(), "aucune remise à zéro quand le compte est bon")
	Skills.reset()


# --- Sauvegarde (fichier réel, restauré ensuite) ----------------------------

func _test_save() -> void:
	var path := Achievements.SAVE_PATH
	var backup := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	Achievements.sandbox = false
	# Part d'une sauvegarde vierge (étoiles, succès, compétences, admin).
	Achievements._cfg = ConfigFile.new()
	Achievements.admin = false
	Achievements._data().set_value("etoiles", "n0", 3)
	Achievements._data().set_value("etoiles", "n1", 3)
	Achievements.save()
	Skills.buy("pi_portee")
	Skills.buy("pi_degats")
	Achievements._cfg = null
	Skills.clear_cache()
	check(Skills.owned("pi_portee") and Skills.owned("pi_degats") and Skills.stars_left() == 4,
			"compétences retrouvées après rechargement")
	Skills.reset()
	Achievements._cfg = null
	check(not Skills.owned("pi_portee") and Skills.stars_left() == 6, "réinitialisation enregistrée sur le disque")
	# Une victoire en mode admin (touche V) ne touche pas à la vraie progression.
	var done := Levels.unlocked()
	Achievements.admin = true
	Levels.mark_won(done + 49)
	Achievements.level_won({"lives": 20, "max_lives": 20, "star_lives": 20, "level": done + 49, "chapter": 4,
			"chapter_end": true, "built": 1, "kinds_used": 1})
	Achievements.add("kills", 100)
	Achievements.admin = false
	check(Levels.unlocked() == done, "admin : aucun niveau ouvert dans la vraie progression")
	check(Achievements.total_stars() == 6 and Achievements.unlocked_count() == 0 and Achievements.stat("kills") == 0,
			"admin : ni étoile, ni succès, ni statistique")
	Levels.mark_won(done)
	check(Levels.unlocked() == done + 1, "hors admin : la victoire ouvre le niveau suivant")
	# Restauration du fichier d'origine.
	if backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	Achievements.sandbox = true
	Achievements._cfg = null
	Skills.clear_cache()


# --- Effets en jeu ----------------------------------------------------------

func _new_game(level_index: int):
	paused = false
	Engine.time_scale = 1.0
	Levels.current = level_index
	var m = load("res://scenes/main.tscn").instantiate()
	m.show_intro = false
	root.add_child(m)
	await process_frame
	m.gold = 5000
	return m


func _free_tile(m) -> Vector2i:
	for y in m.ROWS:
		for x in m.COLS:
			if m.can_build(Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _build(m, kind: String):
	var t := _free_tile(m)
	m.try_build(t, kind)
	return m.towers.get(t)


func _enemy_near(m, tw, kind := "soldier"):
	m._spawn_enemy(kind)
	var e = m.enemies[-1]
	e.wpos = tw.wpos + Vector2(12, 0)
	e.armor = 0.0
	e.hp = 100000.0
	e.max_hp = 100000.0
	return e


## Règle des 3 étoiles : aucune vie perdue, sauf sur les niveaux de Levels.THREE_STARS_LIVES.
func _test_stars() -> void:
	check(Achievements.stars_for(20, 20, 20) == 3 and Achievements.stars_for(19, 20, 20) == 2,
			"niveau normal : 3 étoiles sans perdre de vie")
	check(Achievements.stars_for(16, 20, 16) == 3 and Achievements.stars_for(15, 20, 16) == 2,
			"niveau difficile : 3 étoiles à partir du seuil du niveau")
	check(Achievements.stars_for(10, 20, 16) == 2 and Achievements.stars_for(9, 20, 16) == 1
			and Achievements.stars_for(0, 20, 16) == 0, "2 étoiles à la moitié des vies, 1 en dessous")
	var ok := true
	for i in Levels.count():
		var lv: Dictionary = Levels.get_level(i)
		ok = ok and lv["star_lives"] > lv["lives"] / 2.0 and lv["star_lives"] <= lv["lives"]
	check(ok, "chaque seuil est entre la moitié et la totalité des vies")


func _test_effects() -> void:
	Levels.sandbox_unlocked = 8
	_set_stars(90)
	_own_only(["pi_prix", "pi_portee", "pi_ralenti", "pi_embuscade", "ar_prix", "ar_ingenieurs", "po_degats",
			"po_duree", "po_corrosion", "po_contagion"])
	var m = await _new_game(7)
	for kind in GameData.TOWER_ORDER:
		check(m.tower_available(kind) == (Skills.TOWER_UNLOCK[kind] <= 7),
				"%s disponible au niveau 8 : %s" % [kind, Skills.TOWER_UNLOCK[kind] <= 7])

	# Prix de construction, d'amélioration et revente.
	var g0: int = m.gold
	var pk = _build(m, "pikemen")
	check(pk != null and g0 - m.gold == 75, "Recrues : piquiers à 75 or (payé %d)" % (g0 - m.gold))
	check(is_equal_approx(pk.stats()["range"], GameData.TOWERS["pikemen"]["levels"][0]["range"] * 1.15),
			"Piques longues : portée +15 % en jeu")
	var ar = _build(m, "archer")
	check(ar.spent == 60, "Charpentiers : archers à 60 or")
	check(ar.upgrade_cost() == 50, "Ingénieurs : amélioration à 50 or au lieu de 65 (%d)" % ar.upgrade_cost())
	m.select_tower(ar)
	g0 = m.gold
	m.upgrade_selected()
	check(g0 - m.gold == 50 and ar.spent == 110, "amélioration payée au prix réduit")
	check(ar.sell_value() == int(110 * GameData.SELL_RATIO), "revente basée sur ce qui a été payé")

	# Ralentissement des piquiers (Crocs-en-jambe + Embuscade).
	var e = _enemy_near(m, pk)
	pk._cooldown = 0.0
	pk._process(0.0)
	var base: Dictionary = GameData.TOWERS["pikemen"]["levels"][0]
	check(is_equal_approx(e._slow_factor, base["slow"] - 0.1),
			"Crocs-en-jambe : ralentissement plus fort (%.2f)" % e._slow_factor)
	check(is_equal_approx(e._slow_timer, base["slow_time"] + 0.5), "Embuscade : +0,5 s de ralentissement")

	# Critique et étourdissement des piquiers (chances forcées à 100 % pour le test).
	e._slow_timer = 0.0
	var s: Dictionary = pk.stats()
	s["crit"] = 1.0
	s["stun"] = 1.0
	s["stun_time"] = 0.6
	var hp0: float = e.hp
	pk._cooldown = 0.0
	pk._process(0.0)
	check(is_equal_approx(hp0 - e.hp, s["damage"] * 2.0), "coup critique : dégâts doublés (%.1f)" % (hp0 - e.hp))
	check(e._stun_timer > 0.0, "Muraille de piques : l'ennemi est immobilisé")
	var p0: Vector2 = e.wpos
	e._process(0.3)
	check(e.wpos == p0, "immobilisé : l'ennemi ne bouge plus")
	e._process(0.4)
	e._process(0.1)
	check(e.wpos != p0, "après l'étourdissement, l'ennemi repart")
	e.apply_stun(0.6)
	check(e._stun_timer <= 0.0, "immunité : pas de nouvel étourdissement tout de suite")
	for i in 20:
		e._process(0.1)
	e.apply_stun(0.6)
	check(e._stun_timer > 0.0, "après 1,5 s d'immunité, l'étourdissement refonctionne")
	s["crit"] = 0.0
	s["stun"] = 0.0

	# Volée des archers : seconde flèche sur un autre ennemi.
	var e2 = _enemy_near(m, ar)
	e2.wpos = ar.wpos + Vector2(-12, 0)
	var sa: Dictionary = ar.stats()
	sa["double"] = 1.0
	var n0: int = m._fx.get_child_count()
	ar._cooldown = 0.0
	ar._process(0.0)
	check(m._fx.get_child_count() - n0 == 2, "Volée : deux flèches tirées (%d)" % (m._fx.get_child_count() - n0))

	# Alchimiste : durée du poison, corrosion, contagion.
	var po = _build(m, "poison")
	var bs: Dictionary = GameData.TOWERS["poison"]["levels"][0]
	check(is_equal_approx(po.stats()["damage"], bs["damage"] * 1.15), "Distillation : poison +15 %")
	check(is_equal_approx(po.stats()["poison_time"], bs["poison_time"] + 1.5), "Venin tenace : +1,5 s")
	var a = _enemy_near(m, po)
	var b = _enemy_near(m, po)
	b.wpos = a.wpos + Vector2(20, 0)
	var c = _enemy_near(m, po)
	c.wpos = a.wpos + Vector2(200, 0)
	hp0 = b.hp
	b.take_damage(10.0, 1.0)
	check(is_equal_approx(hp0 - b.hp, 10.0), "sans poison, pas de bonus de corrosion")
	b.apply_poison(1.0, 3.0)
	hp0 = b.hp
	b.take_damage(10.0, 1.0)
	check(is_equal_approx(hp0 - b.hp, 11.5), "Corrosion : +15 %% sur un ennemi empoisonné (%.1f)" % (hp0 - b.hp))
	b._poison_timer = 0.0
	a.apply_poison(10.0, 3.0)
	a.take_damage(a.hp + 10.0, 1.0)
	check(not a.alive, "ennemi empoisonné tué")
	check(b.is_poisoned(), "Contagion : le voisin est empoisonné")
	check(not c.is_poisoned(), "Contagion : un ennemi éloigné ne l'est pas")
	# La contagion ne saute qu'une fois : le voisin contaminé ne la transmet pas.
	var f = _enemy_near(m, po)
	f.wpos = b.wpos + Vector2(20, 0)
	b.take_damage(b.hp + 10.0, 1.0)
	check(not f.is_poisoned(), "Contagion : le poison transmis ne se transmet pas à nouveau")
	# Une fiole qui poursuit un ennemi en fuite retombe au plus à la portée de la tour.
	var g = _enemy_near(m, po)
	var reach: float = Skills.stats("poison", 0)["range"]
	m.spawn_projectile("flask", Vector3.ZERO, g, 1.0, 1.0, 10.0, {"origin": po.wpos, "reach": reach})
	var flask = m._fx.get_child(m._fx.get_child_count() - 1)
	g.wpos = po.wpos + Vector2(reach * 3.0, 0)
	flask._process(0.01)
	check(flask._dest_w.distance_to(po.wpos) <= reach + 0.01,
			"Fiole : ne retombe pas hors de portée (%.0f px)" % flask._dest_w.distance_to(po.wpos))
	flask.queue_free()

	# Onde de choc de la catapulte (rocher).
	var cat = _build(m, "catapult")
	var d = _enemy_near(m, cat)
	m.spawn_projectile("boulder", Vector3.ZERO, d, 1.0, 0.0, 60.0, {"stun": 1.0, "stun_time": 0.5})
	var boulder = m._fx.get_child(m._fx.get_child_count() - 1)
	boulder._dest_w = d.wpos
	boulder._impact()
	check(d._stun_timer > 0.0, "Onde de choc : le rocher étourdit")
	check(is_equal_approx(Skills.stats("catapult", 0)["stun"], 0.0), "sans compétence, la catapulte n'étourdit pas")
	m.queue_free()
	_own_only([])
	await _test_new_towers()
	await _test_layout()
	await _test_guidance()
	await _test_targets()


## Les fiches du bas de l'écran et la carte des niveaux tiennent dans leur cadre, même dans le pire
## cas : toutes les compétences acquises, et la plus longue annonce de vague de la campagne.
func _test_layout() -> void:
	_own_only(Skills.LIST.map(func(s: Array): return s[0]))
	var screen := float(ProjectSettings.get_setting("display/window/size/viewport_height"))
	var m = await _new_game(Levels.count() - 1)
	var battle = m.hud.battle
	var room := Vector2(battle.SIDE, battle.SCREEN.y - battle.BOTTOM)
	check(battle.bar.get_combined_minimum_size().y <= room.y, "la barre des huit tours tient dans sa bande")
	check(battle.bar.position.x >= battle.sheet.position.x + room.x
			and battle.bar.position.x + battle.bar.size.x <= battle.wave_card.position.x,
			"la barre des tours ne touche pas les fiches")
	check(absf(battle.bar.position.x + battle.bar.size.x / 2.0 - battle.SCREEN.x / 2.0) < 1.0,
			"la barre des tours est au milieu de l'écran")
	for kind in GameData.TOWER_ORDER:
		m.select_build(kind)
		await process_frame
		var need: Vector2 = battle.sheet.get_combined_minimum_size()
		var tw = _build(m, kind)
		m.select_tower(tw)
		for lvl in 3:
			await process_frame
			need = need.max(battle.sheet.get_combined_minimum_size())
			m.upgrade_selected()
		check(need.x <= room.x and need.y <= room.y, "%s : la fiche tient dans son cadre (%s / %s)" % [kind, need, room])
	_test_view(m)
	for i in Levels.count():
		m.level = Levels.get_level(i)
		for w in m.total_waves():
			m.wave_index = w
			battle.refresh()
			var need: Vector2 = battle.wave_card.get_combined_minimum_size()
			if need.y > room.y or need.x > room.x:
				check(false, "niveau %d, vague %d : l'annonce déborde %s" % [i + 1, w + 1, need])
	for page in 4:
		m.hud._map_page = page
		m.hud._show_map()
		await process_frame
		var column: Control = m.hud._map_overlay.get_child(0)
		var bottom := column.position.y + column.get_combined_minimum_size().y
		check(bottom <= screen, "carte, page %d : le bouton Retour est dans l'écran (%d / %d)" % [page + 1, bottom, screen])
	m.queue_free()
	paused = false
	_own_only([])


## Texte de la fiche d'une tour, sans couleurs ni espaces insécables.
func _sheet_text(m) -> String:
	return m.hud.battle.info_text.get_parsed_text().replace("\u00a0", " ")


## Toutes les cases de la carte sont visibles, entre les bandes du haut et du bas.
func _test_view(m) -> void:
	for t in [Vector2(0, 0), Vector2(m.COLS, 0), Vector2(0, m.ROWS), Vector2(m.COLS, m.ROWS)]:
		var p: Vector2 = m.camera.unproject_position(Vector3(t.x, m.GROUND_Y, t.y))
		check(p.x >= 0.0 and p.x <= m.hud.battle.SCREEN.x and p.y >= m.hud.battle.TOP and p.y <= m.hud.battle.BOTTOM,
				"coin %s de la carte visible %s" % [t, p])


## Gain affiché avant une amélioration, et explication d'une défaite.
func _test_guidance() -> void:
	for kind in GameData.ENEMIES:
		check(DefeatTips.TIPS.has(kind), "indice de défaite pour %s" % kind)
	check(DefeatTips.worst_first({"peasant": 3, "ram": 1}) == ["ram", "peasant"],
			"l'indice porte sur l'ennemi qui coûte le plus de vies")
	var m = await _new_game(4)
	var tw = _build(m, "archer")
	m.select_tower(tw)
	check(_sheet_text(m).contains("Dégâts : 11 → 17"), "amélioration : gain affiché avant de payer")
	var pk = _build(m, "pikemen")
	m.select_tower(pk)
	check(_sheet_text(m).contains("(1.2 → 1.4 s)"), "piquiers : durée du ralentissement affichée")
	m.select_tower(tw)
	m.upgrade_selected()
	m.upgrade_selected()
	check(not _sheet_text(m).contains("→"), "niveau max : aucun gain affiché")
	# Un éclaireur qui atteint le château est compté, puis nommé sur l'écran de défaite.
	m.sell_selected()
	m.lives = 1
	var e = m._spawn_enemy("rider")
	e.reached_end.emit(e)
	e.queue_free()
	check(m.game_over and not m.victory and m.leaks == {"rider": 1}, "ennemi passé compté")
	# Un ennemi abattu pendant le bandeau de fin rapporte encore de l'or : il ne compte pas.
	m.gold += 5000
	m.hud.show_end(false)
	check(m.hud._end_text.text.contains("%d pièces d'or" % m.final_gold), "or restant relevé au moment de la défaite")
	check(m.hud._end_text.text.contains("Éclaireur × 1") and m.hud._end_text.text.contains(DefeatTips.TIPS["rider"]),
			"écran de défaite : ennemi nommé et indice")
	# Laisse passer l'écran de fin programmé par la défaite avant de quitter la partie.
	await create_timer(m.END_SCREEN_DELAY + 0.1, true, false, true).timeout
	m.queue_free()
	paused = false


## Tours et ennemis des chapitres 4 à 10 (mode admin pour tout ouvrir).
func _test_new_towers() -> void:
	Achievements.admin = true
	var m = await _new_game(0)
	for kind in ["mage", "bombard", "trebuchet", "banner"]:
		check(m.tower_available(kind), "admin : %s disponible" % kind)
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()

	# Spectre : 25 % des dégâts physiques, 100 % des dégâts magiques.
	var mg = _build(m, "mage")
	var sp = _enemy_near(m, mg, "spectre")
	var hp0: float = sp.hp
	sp.take_damage(100.0, 1.0)
	check(is_equal_approx(hp0 - sp.hp, 100.0 * GameData.ETHEREAL_FACTOR),
			"spectre : dégâts physiques réduits (%.1f)" % (hp0 - sp.hp))
	hp0 = sp.hp
	sp.take_damage(100.0, 1.0, true)
	check(is_equal_approx(hp0 - sp.hp, 100.0), "spectre : dégâts magiques entiers")

	# Éclair du mage : la cible puis 2 rebonds, chacun à 75 %.
	var a = sp
	var b = _enemy_near(m, mg)
	b.wpos = a.wpos + Vector2(30, 0)
	var c = _enemy_near(m, mg)
	c.wpos = a.wpos + Vector2(60, 0)
	var far = _enemy_near(m, mg)
	far.wpos = a.wpos + Vector2(400, 0)
	var hs := [a.hp, b.hp, c.hp, far.hp]
	var ms: Dictionary = mg.stats()
	mg._lightning(a, ms, 1.0)
	var dmg: float = ms["damage"]
	check(is_equal_approx(hs[0] - a.hp, dmg), "éclair : la cible prend %.1f" % dmg)
	check(is_equal_approx(hs[1] - b.hp, dmg * 0.75), "éclair : 1er rebond à 75 %")
	check(is_equal_approx(hs[2] - c.hp, dmg * 0.75 * 0.75), "éclair : 2e rebond à 56 %")
	check(far.hp == hs[3], "éclair : un ennemi trop loin n'est pas touché")
	check(Skills.stats("mage", 0)["chain"] == 2 and Skills.stats("mage", 2)["chain"] == 4,
			"rebonds : 2 au niveau 1, 4 au niveau 3")
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()

	# Étendard : les tours voisines frappent plus fort et percent mieux l'armure.
	var ar = _build(m, "archer")
	check(m.aura_for(ar) == [0.0, 0.0], "sans étendard, pas de bonus")
	var bn = _build(m, "banner")
	var bl: Dictionary = GameData.TOWERS["banner"]["levels"][0]
	var aura: Array = m.aura_for(ar)
	check(ar.wpos.distance_to(bn.wpos) <= bl["range"], "l'archer est à portée de l'étendard")
	check(is_equal_approx(aura[0], bl["aura_dmg"]) and is_equal_approx(aura[1], bl["aura_pierce"]),
			"étendard : +%d %% de dégâts, +%d %% d'armure ignorée" % [bl["aura_dmg"] * 100, bl["aura_pierce"] * 100])
	check(m.aura_for(bn) == [0.0, 0.0], "l'étendard ne se renforce pas lui-même")
	_own_only(["ba_force"])
	check(is_equal_approx(Skills.stats("banner", 0)["aura_dmg"], bl["aura_dmg"] + 0.05),
			"Cri de guerre : +5 % de bonus")
	_own_only([])
	var n_proj: int = m._fx.get_child_count()
	bn._cooldown = 0.0
	var tgt = _enemy_near(m, bn)
	bn._process(0.0)
	check(m._fx.get_child_count() == n_proj and tgt.hp == tgt.max_hp, "l'étendard n'attaque pas")

	# Trébuchet : vise le nécromancien en priorité.
	var tb = _build(m, "trebuchet")
	var big = _enemy_near(m, tb)
	big.hp = 200000.0
	var nec = _enemy_near(m, tb, "necromancer")
	nec.hp = 50.0
	check(m.find_target(tb, 300.0) == nec, "trébuchet : le nécromancien d'abord, même presque mort")
	nec.queue_free()
	m.enemies.erase(nec)
	check(m.find_target(tb, 300.0) == big, "sinon l'ennemi le plus résistant")
	for e in m.enemies.duplicate():
		e.queue_free()
	m.enemies.clear()

	# Nécromancien : relève 2 paysans toutes les 4 s.
	var nc = _enemy_near(m, tb, "necromancer")
	var n0: int = m.enemies.size()
	nc._process(4.05)
	check(m.enemies.size() - n0 == 2, "nécromancien : 2 morts relevés (%d)" % (m.enemies.size() - n0))
	check(m.enemies[-1].kind == "peasant", "les morts relevés sont des paysans")
	# Tour de siège : libère 4 soldats en tombant.
	var st = _enemy_near(m, tb, "siege_tower")
	n0 = m.enemies.size()
	st.take_damage(st.hp + 10.0, 1.0)
	var soldiers := 0
	for e in m.enemies:
		soldiers += int(e.kind == "soldier" and e.alive)
	check(not st.alive and soldiers == 4, "tour de siège : 4 soldats en sortent (%d)" % soldiers)

	# Bombarde : boulet sur une cible, éclats autour.
	var bb = _build(m, "bombard")
	check(bb != null, "bombarde construite")
	m.queue_free()
	Achievements.admin = false


## Cible au choix du joueur, et alchimiste : poison réparti, armure rongée.
func _test_targets() -> void:
	_own_only([])
	var m = await _new_game(Levels.count() - 1)
	var ar = _build(m, "archer")
	# [ennemi, points de vie, avance sur le chemin]
	var ahead = _enemy_near(m, ar)
	var tough = _enemy_near(m, ar)
	var feeble = _enemy_near(m, ar)
	ahead.hp = 500.0
	ahead.progress = 300.0
	tough.hp = 900.0
	tough.progress = 200.0
	feeble.hp = 50.0
	feeble.progress = 100.0
	check(m.find_target(ar, 200.0) == ahead, "cible par défaut : le plus avancé")
	m.select_tower(ar)
	for want in [["fort", tough], ["faible", feeble], ["avancé", ahead]]:
		m.hud.battle.target_button.pressed.emit()
		check(m.find_target(ar, 200.0) == want[1], "cible : le plus %s" % want[0])
		check(m.hud.battle.target_button.text == "Cible : " + want[0], "bouton : cible %s" % want[0])
	ar.target_mode = "strong"
	m.upgrade_selected()
	check(ar.target_mode == "strong", "la cible choisie est gardée après une amélioration")
	for kind in GameData.TOWER_ORDER:
		var tw = _build(m, kind)
		m.select_tower(tw)
		var before: String = tw.target_mode
		m.cycle_target()
		var fixed: bool = kind in ["pikemen", "banner"]
		check(m.hud.battle.target_button.visible != fixed and (tw.target_mode == before) == fixed,
				"%s : cible au choix %s" % [kind, not fixed])

	# Alchimiste : la fiole suivante va à ceux qui ne sont pas encore empoisonnés.
	var po = _build(m, "poison")
	for e in [ahead, tough, feeble]:
		e.wpos = po.wpos + Vector2(12, 0)
	check(m.find_target(po, 200.0) == ahead, "alchimiste : le plus avancé d'abord")
	ahead.apply_poison(1.0, 3.0)
	check(m.find_target(po, 200.0) == tough, "alchimiste : passe à un ennemi pas encore empoisonné")
	tough.apply_poison(1.0, 3.0)
	feeble.apply_poison(1.0, 3.0)
	check(m.find_target(po, 200.0) == ahead, "alchimiste : tous empoisonnés, retour au plus avancé")

	# Le poison ronge l'armure tant qu'il dure.
	var melt: float = GameData.TOWERS["poison"]["levels"][0]["melt"]
	tough.armor = 10.0
	var hp0: float = tough.hp
	tough.take_damage(20.0, 0.0)
	check(is_equal_approx(hp0 - tough.hp, 10.0), "armure entière sans fiole d'alchimiste")
	m.spawn_projectile("flask", Vector3.ZERO, tough, 0.0, 3.0, 10.0, {"melt": melt})
	m._fx.get_child(m._fx.get_child_count() - 1)._impact()
	hp0 = tough.hp
	tough.take_damage(20.0, 0.0)
	check(is_equal_approx(hp0 - tough.hp, 20.0 - 10.0 * (1.0 - melt)), "fiole : armure rongée (%.1f)" % (hp0 - tough.hp))
	tough._process(5.0)
	hp0 = tough.hp
	tough.take_damage(20.0, 0.0)
	check(is_equal_approx(hp0 - tough.hp, 10.0), "armure revenue quand le poison s'arrête")
	m.queue_free()
	await process_frame
