## Campagne : 3 chapitres de 10 niveaux, avec leur histoire, leur carte,
## leurs vagues et leur musique. Les cartes et les vagues des niveaux sont
## générées à partir d'une graine fixe : elles sont identiques à chaque partie.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")

const LEVELS_PER_CHAPTER := 10
const SAVE_PATH := "user://progression.cfg"

## Niveau choisi pour la prochaine partie (0 à 29).
static var current := 0

const CHAPTERS := [
	{
		"title": "La Forêt de Brumeval",
		"theme": "forest",
		"intro": "Trois cents ans après sa défaite, le Seigneur des Ténèbres s'éveille. Ses squelettes sortent des brumes de Brumeval et brûlent les hameaux de la lisière. Jeune commandant du fort d'Aubépine, vous recevez l'ordre de tenir la forêt.",
		"outro": "Le nécromancien Malgrave, lieutenant du Seigneur, s'effondre sous vos flèches. Mais avant de tomber, il murmure : « Les Marches d'Automne sont déjà à nous. » Il faut marcher vers l'est.",
	},
	{
		"title": "Les Marches d'Automne",
		"theme": "autumn",
		"intro": "Sous les feuilles rousses, les Marches d'Automne sont en flammes. Les chevaliers noirs y ont rejoint l'armée des morts, et Malgrave s'est relevé de sa tombe. Les seigneurs de l'est attendent vos ordres.",
		"outro": "Malgrave est vaincu pour de bon, et ses chevaliers noirs fuient vers l'horizon de cendre. Au loin, la Tour d'Obsidienne s'illumine : le Seigneur des Ténèbres vous attend.",
	},
	{
		"title": "Les Terres de Cendre",
		"theme": "ash",
		"intro": "Aucun soldat n'est revenu des Terres de Cendre depuis trois siècles. Le ciel y est violet, les arbres sont morts et la route mène à la Tour d'Obsidienne. C'est là que tout doit finir.",
		"outro": "Le Seigneur des Ténèbres tombe et sa tour s'écroule. La brume se lève sur les Terres de Cendre pour la première fois depuis trois cents ans. L'Âge Sombre est terminé… et votre nom entre dans la légende.",
	},
]

## [titre, récit avant le niveau]. Un par niveau, dans l'ordre de la campagne.
const STORIES := [
	# Chapitre 1 : La Forêt de Brumeval
	["Le fort d'Aubépine", "Les premiers pillards squelettes approchent du fort. Montrez à vos hommes que les morts peuvent tomber une seconde fois."],
	["Le moulin de la Saule", "Le meunier signale des silhouettes dans la brume, le long de la rivière. Protégez le moulin : il nourrit toute la vallée."],
	["Le gué des Corbeaux", "Les éclaireurs à capuche rouge traversent le gué à toute allure. Ils sont rapides : postez vos archers tôt."],
	["Le village de Fougères", "Les villageois se sont réfugiés derrière la palissade. Les hommes d'armes squelettes arrivent en rangs serrés."],
	["La clairière des Pierres", "Au centre de la forêt, un cercle de pierres anciennes. Malgrave y puise sa magie. Repoussez ses gardes."],
	["Les premiers chevaliers", "Pour la première fois, des chevaliers en armure noire marchent avec les squelettes. Leurs armures arrêtent les flèches : pensez à l'alchimiste."],
	["Le pont de bois", "Le seul pont vers l'est doit tenir. Si l'ennemi le franchit, les renforts du roi seront coupés de vous."],
	["L'abbaye de Saint-Fiacre", "Les moines ont sonné les cloches toute la nuit. Un bélier de siège approche de leurs portes."],
	["La nuit sans lune", "La brume est si épaisse qu'on n'y voit rien. Les morts frappent par vagues, sans répit."],
	["Malgrave", "Le nécromancien Malgrave en personne mène l'assaut final sur Brumeval. Abattez-le et la forêt sera libre."],
	# Chapitre 2 : Les Marches d'Automne
	["La route des Marches", "Votre colonne entre dans les Marches d'Automne. Une avant-garde ennemie attend au bord de la route."],
	["Le château de Rousseval", "Le vieux baron de Rousseval vous ouvre ses portes. En échange, il vous demande de défendre ses terres."],
	["Les vergers brûlés", "Les vergers de pommiers fument encore. Des éclaireurs y pillent les dernières récoltes."],
	["La foire de Mirecourt", "La ville marchande a fermé ses portes. Les chevaliers noirs veulent prendre son or pour payer leur guerre."],
	["Le col du Faucon", "Un passage étroit entre deux collines. L'ennemi doit s'y engager en file : c'est l'endroit idéal pour une catapulte."],
	["Les béliers de Vorn", "Le maître de siège Vorn a construit de nouveaux béliers. Ils sont lents mais énormes : ralentissez-les avec les piquiers."],
	["Le monastère rouge", "Les moines guerriers du monastère rouge se joignent à vous, mais les morts sont plus nombreux que jamais."],
	["La vallée des Vents", "Le vent emporte les feuilles et les cris des morts. Trois armées convergent vers la vallée."],
	["Le siège de Hautemure", "La forteresse de Hautemure est assiégée depuis dix jours. Brisez l'encerclement avant qu'elle ne tombe."],
	["Le retour de Malgrave", "Relevé d'entre les morts, Malgrave revient avec toute sa puissance. Cette fois, il ne doit pas se relever."],
	# Chapitre 3 : Les Terres de Cendre
	["La frontière de cendre", "Au-delà de la dernière colline, la terre devient grise. Installez un camp avant que la nuit tombe."],
	["Les ruines d'Ostrel", "Une ancienne cité engloutie par les ténèbres. Ses morts se relèvent pour défendre leur maître."],
	["Le lac de suie", "Une eau noire et immobile. Les squelettes en sortent par centaines, encore ruisselants."],
	["La forge des Ombres", "C'est ici que sont forgées les armures des chevaliers noirs. Détruisez la forge en tenant la position."],
	["Le cimetière des rois", "Les anciens rois oubliés reposent ici. Le Seigneur des Ténèbres a réveillé leur garde personnelle."],
	["Le pont d'os", "Un pont fait d'ossements traverse un gouffre sans fond. L'ennemi ne doit pas atteindre l'autre rive."],
	["Les cristaux maudits", "Des cristaux violets nourrissent l'armée des morts. Chaque vague est plus forte que la précédente."],
	["L'éclipse", "Le soleil disparaît derrière la lune. Pendant l'éclipse, les morts ne craignent plus rien."],
	["Les portes d'Obsidienne", "Les portes de la tour du Seigneur sont devant vous. Toute son armée s'y est rassemblée."],
	["Le Seigneur des Ténèbres", "Le Seigneur des Ténèbres descend lui-même sur le champ de bataille. Tenez bon : c'est la dernière bataille de l'Âge Sombre."],
]

## Carte du premier niveau (dessinée à la main), les autres sont générées.
const FIRST_PATH := [
	Vector2i(-1, 2), Vector2i(2, 2), Vector2i(2, 8), Vector2i(5, 8), Vector2i(5, 1), Vector2i(8, 1),
	Vector2i(8, 9), Vector2i(11, 9), Vector2i(11, 3), Vector2i(13, 3), Vector2i(13, 5), Vector2i(14, 5),
]

## Coût relatif de chaque ennemi pour composer les vagues.
const ENEMY_COST := {"peasant": 1.0, "soldier": 2.2, "rider": 4.0, "knight": 8.0, "ram": 30.0, "warlord": 60.0}
## Niveau global (0-29) à partir duquel chaque ennemi apparaît.
const UNLOCK := {"peasant": 0, "soldier": 0, "rider": 2, "knight": 5, "ram": 7}
## Intervalle entre deux apparitions, par type.
const INTERVAL := {"peasant": 0.6, "soldier": 0.8, "rider": 0.55, "knight": 1.4, "ram": 5.0, "warlord": 1.0}

## Longueur minimale du chemin, en cases (celui du premier niveau en fait 44).
const MIN_PATH_LENGTH := 38

## Quelques niveaux tirés au sort étaient injouables (vagues mal réparties) :
## on garde pour eux une autre graine, validée par tests/campaign.gd.
const RESEED := {16: 1, 23: 2}

static var _cache := {}


static func count() -> int:
	return STORIES.size()


static func chapter_of(i: int) -> int:
	return int(float(i) / LEVELS_PER_CHAPTER)


static func is_chapter_start(i: int) -> bool:
	return i % LEVELS_PER_CHAPTER == 0


static func is_chapter_end(i: int) -> bool:
	return i % LEVELS_PER_CHAPTER == LEVELS_PER_CHAPTER - 1


## Toutes les données d'un niveau : titre, récit, chemin, château, vagues, or, musique.
static func get_level(i: int) -> Dictionary:
	if _cache.has(i):
		return _cache[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (i + 1) + RESEED.get(i, 0)
	var path: Array = FIRST_PATH if i == 0 else _make_path(rng)
	var end: Vector2i = path[path.size() - 1]
	var castle := Rect2i(end.x, end.y - 1, 2, 2) if end.y >= 1 else Rect2i(end.x, end.y, 2, 2)
	var lvl := {
		"index": i,
		"chapter": chapter_of(i),
		"title": STORIES[i][0],
		"story": STORIES[i][1],
		"path": path,
		"castle": castle,
		"waves": _make_waves(i, rng),
		"gold": GameData.START_GOLD + 30 * chapter_of(i) + (60 if is_chapter_end(i) else 0),
		"lives": GameData.START_LIVES,
		"hp_mult": 1.0 + 0.015 * i,
		"music": "res://assets/audio/niveau_%02d.ogg" % (i + 1),
		"seed": 1347 + i * 31,
	}
	_cache[i] = lvl
	return lvl


## Chemin en serpentin d'ouest en est : des allers-retours verticaux sur des
## colonnes espacées d'au moins 3 cases, pour laisser de la place aux tours.
static func _make_path(rng: RandomNumberGenerator) -> Array:
	# Un chemin trop court laisse trop peu de temps aux tours : on retire au sort.
	var best: Array = []
	for attempt in 40:
		var pts := _draw_path(rng)
		if _path_length(pts) > _path_length(best):
			best = pts
		if _path_length(pts) >= MIN_PATH_LENGTH:
			return pts
	return best


static func _path_length(pts: Array) -> int:
	var n := 0
	for k in range(1, pts.size()):
		n += absi(pts[k].x - pts[k - 1].x) + absi(pts[k].y - pts[k - 1].y)
	return n


static func _draw_path(rng: RandomNumberGenerator) -> Array:
	var y := rng.randi_range(2, 8)
	var pts: Array = [Vector2i(-1, y)]
	var x := rng.randi_range(1, 3)
	while true:
		pts.append(Vector2i(x, y))
		# Nouvelle ligne bien éloignée de la précédente.
		var ny := y
		for attempt in 20:
			ny = rng.randi_range(1, 9)
			if absi(ny - y) >= 3:
				break
		y = ny
		pts.append(Vector2i(x, y))
		var nx := x + rng.randi_range(3, 4)
		if nx > 12:
			break
		x = nx
	# Dernière ligne droite jusqu'au château, à l'est.
	pts.append(Vector2i(14, y))
	return pts


## Vagues : un budget de puissance qui grandit avec la vague et le niveau,
## réparti entre les ennemis déjà apparus dans la campagne.
static func _make_waves(i: int, rng: RandomNumberGenerator) -> Array:
	var local := i % LEVELS_PER_CHAPTER
	var n := 6 + int(local / 3.0) + chapter_of(i)
	var base := 7.0 + 0.03 * i
	var tiers := ["peasant", "soldier", "rider", "knight", "ram"]
	var waves: Array = []
	for w in n:
		var budget := base * (1.0 + 1.1 * w)
		# Les ennemis plus coriaces n'arrivent qu'au fil des vagues : d'abord les
		# pillards, puis hommes d'armes, éclaireurs, chevaliers et béliers.
		var kinds: Array = []
		for t in tiers.size():
			if i >= UNLOCK[tiers[t]] and t <= 1 + int(w / 2.0):
				kinds.append(tiers[t])
		if w == 0:
			kinds = ["peasant"]
		var groups: Array = []
		var used := {}
		var delay := 0.0
		var n_groups := 1 if w == 0 else rng.randi_range(2, 3)
		for g in n_groups:
			var kind: String = kinds[rng.randi() % kinds.size()]
			# Pas deux groupes du même type dans une vague, si possible.
			for retry in 4:
				if not used.has(kind):
					break
				kind = kinds[rng.randi() % kinds.size()]
			# Les ennemis les plus forts arrivent surtout en fin de niveau.
			if g == n_groups - 1 and w >= int(n / 2.0) and kinds.size() > 2:
				var strong: String = kinds[kinds.size() - 1 - rng.randi() % 2]
				if not used.has(strong):
					kind = strong
			var share := budget / n_groups
			# Un ennemi trop cher pour la part de la vague est remplacé par un plus faible.
			while share < ENEMY_COST[kind] * 0.8 and kinds.find(kind) > 0:
				kind = kinds[kinds.find(kind) - 1]
			used[kind] = true
			var cnt := maxi(1, int(round(share / ENEMY_COST[kind])))
			groups.append({"type": kind, "count": cnt, "interval": INTERVAL[kind], "delay": delay})
			delay += 3.0 + cnt * INTERVAL[kind] * 0.5
		waves.append(groups)
	# Boss de fin de chapitre.
	if is_chapter_end(i):
		var last: Array = waves[waves.size() - 1]
		# L'escorte du boss est plus réduite que les autres groupes de la vague.
		for g in last:
			g["count"] = maxi(1, int(g["count"] * 0.6))
		last.append({"type": "warlord", "count": 1 + (1 if chapter_of(i) == 2 else 0), "interval": 14.0, "delay": 10.0})
	return waves


# --- Progression sauvegardée ------------------------------------------------

## Nombre de niveaux terminés (le niveau suivant est débloqué).
static func unlocked() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("campagne", "termines", 0))


static func mark_won(i: int) -> void:
	if i + 1 <= unlocked():
		return
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("campagne", "termines", i + 1)
	cfg.save(SAVE_PATH)
