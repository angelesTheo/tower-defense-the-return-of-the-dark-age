## Joueur automatique « attentif », qui sert de référence pour l'équilibrage.
## À chaque instant il compare toutes les actions possibles (construire chaque type de
## tour sur chaque case libre, améliorer chaque tour) et choisit la plus rentable :
## dégâts utiles par seconde contre les ennemis des prochaines vagues, multipliés par la
## part du chemin couverte, divisés par le prix. S'il ne peut pas payer la meilleure
## action, il économise au lieu de gaspiller son or.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Skills := preload("res://scripts/skills.gd")
const Levels := preload("res://scripts/levels.gd")
const TILE := 40.0

## Effet de zone moyen : nombre d'ennemis touchés par coup en moyenne.
const AOE := {"archer": 1.0, "catapult": 2.2, "pikemen": 2.4, "poison": 2.0,
	"mage": 1.0, "bombard": 1.3, "trebuchet": 2.0, "banner": 0.0}

## Part des fioles qui touchent vraiment des ennemis pas encore empoisonnés. Mesuré sur des
## convois : l'alchimiste empoisonne environ « durée / cadence » ennemis en même temps.
const POISON_SPREAD := 0.35

## Part du temps où les cibles des tours voisines sont vraiment empoisonnées.
const MELT_UPTIME := 0.6

## Part des rebonds de l'éclair qui trouvent vraiment un ennemi.
const CHAIN_HIT := 0.8

## Bonus de ralentissement des piquiers (les autres tours tirent plus longtemps).
const SLOW_BONUS := 1.25

## Types de tours autorisés (pour mesurer la force de chaque tour seule).
static var allowed: Array = GameData.TOWER_ORDER

## Vrai : économise pour l'achat le plus rentable. Faux : dépense tout de suite son or au mieux.
static var saves := true


## Dégâts utiles par seconde d'une tour d'un type et d'un niveau, contre un mélange
## d'ennemis { type: part des points de vie }.
static func eff_dps(kind: String, lvl: int, mix: Dictionary, melt := 0.0) -> float:
	var s: Dictionary = Skills.stats(kind, lvl)
	var total := 0.0
	if kind == "banner":
		return 0.0
	for ek in mix:
		var foe: Dictionary = GameData.ENEMIES[ek]
		var armor: float = foe["armor"] * (1.0 - melt)
		var per_s: float
		if kind == "pikemen" and foe.get("flying", false) or kind == "poison" and foe.get("immune", []).has("poison"):
			continue
		if kind == "poison":
			per_s = s["damage"] * foe.get("poison_factor", 1.0)
		elif kind == "mage":
			per_s = s["damage"] / s["rate"] * (1.0 + s["crit"]) * foe.get("magic_factor", 1.0)
		else:
			per_s = maxf(1.0, s["damage"] - armor * (1.0 - s["pierce"])) / s["rate"] * (1.0 + s["crit"] + s["double"])
		if foe.get("ethereal", false) and kind != "mage":
			per_s *= GameData.ETHEREAL_FACTOR
		total += mix[ek] * per_s
	var aoe: float = AOE[kind]
	if kind == "poison":
		# Une fiole agit encore pendant que la suivante touche d'autres ennemis.
		aoe *= POISON_SPREAD * s["poison_time"] / s["rate"]
	if kind == "mage":
		# La cible puis chaque rebond, de plus en plus faible.
		var f := 1.0
		for k in int(s["chain"]):
			f *= s["falloff"]
			aoe += f * CHAIN_HIT
	var v: float = total * aoe * (1.0 + s["stun"])
	if kind == "pikemen":
		v *= SLOW_BONUS
	return v


## Intérêt d'un alchimiste de plus (de 0 à 1). Seul, il tue trop lentement : il lui faut
## des tours à épauler. Et les poisons ne se cumulent pas : le deuxième apporte bien moins.
static func poison_share(m) -> float:
	var alchemists := 0
	for tw in m.towers.values():
		if tw.kind == "poison":
			alchemists += 1
	if m.towers.size() - alchemists < 5 * (alchemists + 1):
		return 0.0
	return 1.0 / (1.0 + 2.0 * alchemists)


## Dégâts que gagnent les tours proches d'un alchimiste, qui ronge l'armure de leurs cibles.
static func melt_gain(m, tile: Vector2i, lvl: int, mix: Dictionary) -> float:
	var s: Dictionary = Skills.stats("poison", lvl)
	var gain := 0.0
	for tw in m.towers.values():
		if tw.kind == "poison" or tw.kind == "banner" or Vector2(tw.tile - tile).length() * TILE > s["range"]:
			continue
		gain += eff_dps(tw.kind, tw.level, mix, s["melt"]) - eff_dps(tw.kind, tw.level, mix)
		# La compétence Corrosion renforce aussi tous les coups reçus.
		gain += eff_dps(tw.kind, tw.level, mix) * Skills.corrode()
	return gain * MELT_UPTIME


## Cases de chemin de chaque voie (une table par voie).
static func lane_tiles(m) -> Array:
	var out: Array = []
	for pts in m.level["lanes"]:
		var tiles := {}
		for t in Levels.polyline_tiles(pts):
			tiles[t] = true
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
	# Tours déjà renforcées par un étendard, et valeur de chaque tour en place.
	var tower_val := {}
	for tw in m.towers.values():
		if tw.kind == "banner" or m.aura_for(tw)[0] > 0.0:
			continue
		var cv := coverage(tw.tile, tw.stats()["range"], lanes)
		tower_val[tw] = eff_dps(tw.kind, tw.level, mix) * cov_value(cv, lane_w, dfd)
	for kind in allowed:
		if not m.tower_available(kind) or not saves and Skills.cost(kind) > m.gold:
			continue
		if kind == "banner":
			var bs: Dictionary = Skills.stats("banner", 0)
			for x in m.COLS:
				for y in m.ROWS:
					var tile := Vector2i(x, y)
					if not m.can_build(tile):
						continue
					var gain := 0.0
					for tw in tower_val:
						if Vector2(tw.tile - tile).length() * TILE <= bs["range"]:
							gain += tower_val[tw] * (bs["aura_dmg"] + 0.5 * bs["aura_pierce"])
					var sc := gain / float(Skills.cost("banner"))
					if sc > best_score:
						best_score = sc
						best = ["build", kind, tile, Skills.cost("banner")]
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
				var power := dps
				if kind == "poison":
					power = (dps + melt_gain(m, tile, 0, mix)) * poison_share(m)
				var score := power * cov_value(cov, lane_w, dfd) / float(price)
				if score > best_score:
					best_score = score
					best = ["build", kind, tile, price]
	for tw in m.towers.values():
		if not tw.can_upgrade() or not saves and tw.upgrade_cost() > m.gold:
			continue
		if tw.kind == "banner":
			var s0: Dictionary = Skills.stats("banner", tw.level)
			var s1: Dictionary = Skills.stats("banner", tw.level + 1)
			var bgain := 0.0
			for o in m.towers.values():
				if o.kind == "banner" or not tower_val.has(o) and m.aura_for(o)[0] <= 0.0:
					continue
				var d := Vector2(o.tile - tw.tile).length() * TILE
				var cv := coverage(o.tile, o.stats()["range"], lanes)
				var val: float = eff_dps(o.kind, o.level, mix) * cov_value(cv, lane_w, dfd)
				if d <= s1["range"]:
					var before: float = (s0["aura_dmg"] + 0.5 * s0["aura_pierce"]) if d <= s0["range"] else 0.0
					bgain += val * ((s1["aura_dmg"] + 0.5 * s1["aura_pierce"]) - before)
			var bsc := bgain / float(tw.upgrade_cost())
			if bsc > best_score:
				best_score = bsc
				best = ["upgrade", tw, null, tw.upgrade_cost()]
			continue
		var gain := eff_dps(tw.kind, tw.level + 1, mix) - eff_dps(tw.kind, tw.level, mix)
		if tw.kind == "poison":
			# Mieux vaut d'abord d'autres tours, à qui l'armure rongée profitera.
			if m.towers.size() < 6 + 3 * tw.level:
				continue
			gain += melt_gain(m, tw.tile, tw.level + 1, mix) - melt_gain(m, tw.tile, tw.level, mix)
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
	# Les étoiles gagnées par les niveaux joués juste avant (même en mode test) ne
	# doivent pas s'ajouter : seul le budget prévu compte.
	if ach._data().has_section("etoiles"):
		ach._data().erase_section("etoiles")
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
