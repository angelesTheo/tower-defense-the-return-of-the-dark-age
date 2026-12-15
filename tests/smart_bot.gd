## Joueur automatique « attentif », qui sert de référence pour l'équilibrage.
## À chaque instant il compare toutes les actions possibles (construire chaque type de
## tour sur chaque case libre, améliorer chaque tour) et choisit la plus rentable :
## dégâts utiles par seconde contre les ennemis des prochaines vagues, multipliés par la
## part du chemin couverte, divisés par le prix. S'il ne peut pas payer la meilleure
## action, il économise au lieu de gaspiller son or.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const TILE := 40.0
## Effet de zone moyen : nombre d'ennemis touchés par coup en moyenne.
const AOE := {"archer": 1.0, "catapult": 2.2, "pikemen": 2.4, "poison": 2.0}
## Bonus de ralentissement des piquiers (les autres tours tirent plus longtemps).
const SLOW_BONUS := 1.25
## Types de tours autorisés (pour mesurer la force de chaque tour seule).
static var allowed: Array = GameData.TOWER_ORDER


## Dégâts utiles par seconde d'une tour d'un type et d'un niveau, contre un mélange
## d'ennemis { type: part des points de vie }.
static func eff_dps(kind: String, lvl: int, mix: Dictionary) -> float:
	var s: Dictionary = Skills.stats(kind, lvl)
	var total := 0.0
	for ek in mix:
		var armor: float = GameData.ENEMIES[ek]["armor"]
		var per_s: float
		if kind == "poison":
			per_s = s["damage"]
		else:
			per_s = maxf(1.0, s["damage"] - armor * (1.0 - s["pierce"])) / s["rate"] * (1.0 + s["crit"] + s["double"])
		total += mix[ek] * per_s
	var v: float = total * AOE[kind] * (1.0 + s["stun"])
	if kind == "pikemen":
		v *= SLOW_BONUS
	return v


## Cases de chemin de chaque voie (une table par voie).
static func lane_tiles(m) -> Array:
	var out: Array = []
	for pts in m.level["lanes"]:
		var tiles := {}
		for i in range(1, pts.size()):
			var a: Vector2i = pts[i - 1]
			var b: Vector2i = pts[i]
			var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
			var t := a
			while true:
				tiles[t] = true
				if t == b:
					break
				t += step
		out.append(tiles)
	return out


## Nombre de cases de chaque voie à portée d'une tour posée sur t.
static func coverage(t: Vector2i, rng: float, lanes: Array) -> Array:
	var r := int(ceil(rng / TILE))
	var cov: Array = []
	for tiles in lanes:
		var n := 0.0
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var p := t + Vector2i(dx, dy)
				if tiles.has(p) and Vector2(dx, dy).length() * TILE <= rng + TILE * 0.5:
					n += 1.0
		cov.append(n)
	return cov


## Mélange d'ennemis et poids de chaque voie pour les deux prochaines vagues.
static func threat(m) -> Array:
	var mix := {}
	var lane_w: Array = []
	lane_w.resize(m.lanes.size())
	lane_w.fill(0.0)
	var waves: Array = m.level["waves"]
	for w in range(m.wave_index, mini(m.wave_index + 2, waves.size())):
		for g in waves[w]:
			var hp: float = GameData.ENEMIES[g["type"]]["hp"] * g["count"] * float(g.get("hp", 1.0))
			mix[g["type"]] = mix.get(g["type"], 0.0) + hp
			lane_w[int(g.get("lane", 0)) % lane_w.size()] += hp
	var total := 0.0
	for k in mix:
		total += mix[k]
	if total <= 0.0:
		mix = {"peasant": 1.0}
		total = 1.0
	for k in mix:
		mix[k] /= total
	var lw_total := 0.0
	for x in lane_w:
		lw_total += x
	for i in lane_w.size():
		lane_w[i] = lane_w[i] / lw_total if lw_total > 0.0 else 1.0
	return [mix, lane_w]


## Valeur d'une couverture : chaque voie compte selon sa part de la menace, avec des
## rendements décroissants quand elle est déjà bien défendue.
static func cov_value(cov: Array, lane_w: Array, dfd: Array) -> float:
	var v := 0.0
	for k in cov.size():
		v += cov[k] * lane_w[k] / (1.0 + dfd[k] / 60.0)
	return v


## Dégâts par seconde déjà en place sur chaque voie (pondérés par la couverture).
static func defended(m, lanes: Array, mix: Dictionary) -> Array:
	var d: Array = []
	d.resize(lanes.size())
	d.fill(0.0)
	for tw in m.towers.values():
		var s: Dictionary = tw.stats()
		var cov := coverage(tw.tile, s["range"], lanes)
		var dps := eff_dps(tw.kind, tw.level, mix)
		for k in cov.size():
			d[k] += dps * cov[k] / 6.0
	return d


## Une action : la plus rentable, si on peut la payer (sinon on attend).
static func step(m) -> bool:
	var th := threat(m)
	var mix: Dictionary = th[0]
	var lane_w: Array = th[1]
	var lanes := lane_tiles(m)
	var dfd := defended(m, lanes, mix)
	var best := []
	var best_score := 0.0
	for kind in allowed:
		if not m.tower_available(kind):
			continue
		var dps := eff_dps(kind, 0, mix)
		var price := Skills.cost(kind)
		var rng: float = Skills.stats(kind, 0)["range"]
		for x in m.COLS:
			for y in m.ROWS:
				var tile := Vector2i(x, y)
				if not m.can_build(tile):
					continue
				var cov := coverage(tile, rng, lanes)
				var score := dps * cov_value(cov, lane_w, dfd) / float(price)
				if score > best_score:
					best_score = score
					best = ["build", kind, tile, price]
	for tw in m.towers.values():
		if not tw.can_upgrade():
			continue
		var gain := eff_dps(tw.kind, tw.level + 1, mix) - eff_dps(tw.kind, tw.level, mix)
		var cov := coverage(tw.tile, Skills.stats(tw.kind, tw.level + 1)["range"], lanes)
		var score := gain * cov_value(cov, lane_w, dfd) / float(tw.upgrade_cost())
		if score > best_score:
			best_score = score
			best = ["upgrade", tw, null, tw.upgrade_cost()]
	if best.is_empty() or m.gold < best[3]:
		return false
	if best[0] == "build":
		return m.try_build(best[2], best[1])
	m.select_tower(best[1])
	m.upgrade_selected()
	m.select_tower(null)
	return true


## Achète des compétences avec « budget » étoiles, comme le ferait un joueur : la
## moins chère d'abord, en répartissant entre les tours déjà rencontrées.
static func buy_skills(budget: int) -> void:
	Skills.reset()
	var ach = load("res://scripts/achievements.gd")
	ach._data().set_value("etoiles", "n0", budget)
	while true:
		var pick := []
		var pick_key := 1e9
		for s in Skills.LIST:
			if not Skills.can_buy(s) or not allowed.has(s[1]):
				continue
			var owned_n := 0
			for o in Skills.LIST:
				if o[1] == s[1] and Skills.owned(o[0]):
					owned_n += 1
			var key: float = s[4] * 100 + owned_n
			if key < pick_key:
				pick_key = key
				pick = s
		if pick.is_empty():
			break
		Skills.buy(pick[0])


static func spend(m) -> void:
	for i in 12:
		if not step(m):
			break
