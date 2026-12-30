## Objets que le joueur pose un par un dans l'éditeur de niveaux : tous les modèles 3D du jeu.
##
## Un objet posé est une liste d'entiers après son modèle :
## [modèle, x, y, rotation en degrés, taille en %, hauteur], x, y et hauteur en centièmes de case.
extends RefCounted

const Figurine := preload("res://scripts/figurine.gd")
const Models := preload("res://scripts/models.gd")
const AmbientScript := preload("res://scripts/ambient.gd")

## Feu de camp animé : le seul objet qui n'est pas un modèle Kenney.
const FIRE := "fx/fire"

## Hauteur du sol sur lequel les objets sont posés.
const GROUND := 0.2

const SIZES := [10, 400]
const MAX_HEIGHT := 800

## Zone où l'on peut poser un objet (toute l'herbe visible, autour du plateau compris).
const AREA := Rect2i(-6, -7, 33, 21)

## Catalogue : [catégorie, { modèle: nom }].
const CATALOG := [
	["Nature", {
		"forest/tree": "Arbre", "forest/tree-high": "Grand sapin", "castle/tree-large": "Grand arbre",
		"castle/tree-small": "Petit arbre", "td/detail-tree-large": "Sapin", "td/detail-tree": "Petit sapin",
		"castle/tree-trunk": "Souche", "castle/tree-log": "Tronc couché", "forest/plant": "Plante",
		"forest/patch-grass": "Touffe d'herbe", "forest/patch-dirt": "Terre", "td/detail-dirt": "Petite motte",
		"td/detail-dirt-large": "Grosse motte", "forest/stones": "Pierres", "td/detail-rocks": "Cailloux",
		"td/detail-rocks-large": "Gros cailloux", "castle/rocks-small": "Rochers", "castle/rocks-large": "Gros rochers",
		"forest/rocks-low": "Falaise basse", "forest/rocks-high": "Falaise haute", "forest/rocks-ramp": "Rampe rocheuse",
		"td/detail-crystal": "Cristal", "td/detail-crystal-large": "Grands cristaux",
	}],
	["Sols", {
		"td/tile": "Herbe", "td/tile-dirt": "Terre creusée", "td/tile-bump": "Bosse", "td/tile-hill": "Colline",
		"td/tile-rock": "Rocher", "td/tile-crystal": "Cristaux", "td/tile-tree": "Un arbre",
		"td/tile-tree-double": "Deux arbres", "td/tile-tree-quad": "Quatre arbres", "td/tile-slope": "Pente",
		"td/tile-corner-inner": "Pente, angle rentrant", "td/tile-corner-outer": "Pente, angle sortant",
		"td/tile-straight": "Chemin droit", "td/tile-corner-round": "Virage arrondi",
		"td/tile-corner-square": "Virage carré", "td/tile-corner-large": "Grand virage",
		"td/tile-split": "Embranchement", "td/tile-crossing": "Croisement", "td/tile-end": "Bout de chemin",
		"td/tile-end-round": "Bout arrondi", "td/tile-straight-slope": "Chemin en pente",
		"td/tile-straight-slope-large": "Longue pente", "td/tile-transition": "Raccord de chemin",
		"td/tile-wide-straight": "Chemin large", "td/tile-wide-corner": "Virage large",
		"td/tile-wide-split": "Embranchement large", "td/tile-wide-transition": "Raccord large",
		"td/tile-spawn": "Place carrée", "td/tile-spawn-round": "Place ronde", "td/tile-spawn-end": "Bout à place carrée",
		"td/tile-spawn-end-round": "Bout à place ronde", "td/tile-river-straight": "Eau droite",
		"td/tile-river-corner": "Virage d'eau", "td/tile-river-bridge": "Pont sur l'eau",
		"td/tile-river-slope": "Eau en pente", "td/tile-river-slope-large": "Longue pente d'eau",
		"td/tile-river-transition": "Raccord d'eau", "td/tile-river-waterfall": "Cascade",
	}],
	["Murailles", {
		"castle/wall": "Mur", "castle/wall-half": "Demi-mur", "castle/wall-half-modular": "Demi-mur simple",
		"castle/wall-pillar": "Mur à pilier", "castle/wall-stud": "Contrefort", "castle/wall-corner": "Angle",
		"castle/wall-corner-half": "Demi-angle", "castle/wall-corner-half-tower": "Angle à tourelle",
		"castle/wall-corner-slant": "Angle en biais", "castle/wall-doorway": "Mur à passage",
		"castle/wall-to-narrow": "Raccord étroit", "castle/wall-narrow": "Mur étroit",
		"castle/wall-narrow-corner": "Angle étroit", "castle/wall-narrow-gate": "Porte étroite",
		"castle/wall-narrow-stairs": "Escalier de mur", "castle/wall-narrow-stairs-rail": "Escalier à rampe",
		"castle/wall-narrow-wood": "Mur et bois", "castle/wall-narrow-wood-fence": "Mur et palissade",
		"castle/gate": "Porte en bois", "castle/metal-gate": "Herse", "castle/door": "Petite porte",
		"castle/stairs-stone": "Escalier", "castle/stairs-stone-square": "Escalier carré",
		"castle/bridge-draw": "Pont-levis", "castle/bridge-straight": "Pont de pierre",
		"castle/bridge-straight-pillar": "Pont à pilier", "castle/ground": "Dalle d'herbe",
		"castle/ground-hills": "Dalle vallonnée",
	}],
	["Tours de château", {
		"castle/tower-square": "Tour carrée", "castle/tower-base": "Base simple", "castle/tower-top": "Sommet simple",
		"castle/tower-slant-roof": "Tour à toit pentu", "castle/tower-square-base": "Base carrée",
		"castle/tower-square-base-border": "Base à rebord", "castle/tower-square-base-color": "Base colorée",
		"castle/tower-square-arch": "Étage à arches", "castle/tower-square-mid": "Étage plein",
		"castle/tower-square-mid-color": "Étage coloré", "castle/tower-square-mid-door": "Étage à porte",
		"castle/tower-square-mid-open": "Étage ouvert", "castle/tower-square-mid-open-simple": "Étage ouvert simple",
		"castle/tower-square-mid-windows": "Étage à fenêtres", "castle/tower-square-top": "Créneaux",
		"castle/tower-square-top-color": "Créneaux colorés", "castle/tower-square-roof": "Grand toit",
		"castle/tower-square-top-roof": "Toit", "castle/tower-square-top-roof-high": "Toit haut",
		"castle/tower-square-top-roof-high-windows": "Toit à fenêtres",
		"castle/tower-square-top-roof-rounded": "Toit arrondi", "castle/tower-hexagon-base": "Base hexagonale",
		"castle/tower-hexagon-mid": "Étage hexagonal", "castle/tower-hexagon-top": "Sommet hexagonal",
		"castle/tower-hexagon-top-wood": "Sommet en bois", "castle/tower-hexagon-roof": "Toit hexagonal",
		"castle/tower-hexagon-roof-secondary": "Petit toit hexagonal",
	}],
	["Tours de défense", {
		"td/tower-round-base": "Socle rond", "td/tower-round-bottom-a": "Base ronde A",
		"td/tower-round-bottom-b": "Base ronde B", "td/tower-round-bottom-c": "Base ronde C",
		"td/tower-round-middle-a": "Étage rond A", "td/tower-round-middle-b": "Étage rond B",
		"td/tower-round-middle-c": "Étage rond C", "td/tower-round-top-a": "Sommet rond A",
		"td/tower-round-top-b": "Sommet rond B", "td/tower-round-top-c": "Sommet rond C",
		"td/tower-round-roof-a": "Toit rond A", "td/tower-round-roof-b": "Toit rond B",
		"td/tower-round-roof-c": "Toit rond C", "td/tower-round-crystals": "Tour à cristaux",
		"td/tower-round-build-a": "Chantier rond A", "td/tower-round-build-b": "Chantier rond B",
		"td/tower-round-build-c": "Chantier rond C", "td/tower-round-build-d": "Chantier rond D",
		"td/tower-round-build-e": "Chantier rond E", "td/tower-round-build-f": "Chantier rond F",
		"td/tower-square-bottom-a": "Base carrée A", "td/tower-square-bottom-b": "Base carrée B",
		"td/tower-square-bottom-c": "Base carrée C", "td/tower-square-middle-a": "Étage carré A",
		"td/tower-square-middle-b": "Étage carré B", "td/tower-square-middle-c": "Étage carré C",
		"td/tower-square-top-a": "Sommet carré A", "td/tower-square-top-b": "Sommet carré B",
		"td/tower-square-top-c": "Sommet carré C", "td/tower-square-roof-a": "Toit carré A",
		"td/tower-square-roof-b": "Toit carré B", "td/tower-square-roof-c": "Toit carré C",
		"td/tower-square-build-a": "Chantier carré A", "td/tower-square-build-b": "Chantier carré B",
		"td/tower-square-build-c": "Chantier carré C", "td/tower-square-build-d": "Chantier carré D",
		"td/tower-square-build-e": "Chantier carré E", "td/tower-square-build-f": "Chantier carré F",
	}],
	["Guerre", {
		"castle/siege-tower": "Tour de siège", "castle/siege-tower-demolished": "Tour de siège brisée",
		"castle/siege-ram": "Bélier", "castle/siege-ram-demolished": "Bélier brisé",
		"castle/siege-catapult": "Catapulte", "castle/siege-catapult-demolished": "Catapulte brisée",
		"castle/siege-trebuchet": "Trébuchet", "castle/siege-trebuchet-demolished": "Trébuchet brisé",
		"castle/siege-ballista": "Baliste", "castle/siege-ballista-demolished": "Baliste brisée",
		"td/weapon-ballista": "Petite baliste", "td/weapon-catapult": "Petite catapulte", "td/weapon-cannon": "Canon",
		"td/weapon-turret": "Tourelle", "td/weapon-ammo-arrow": "Flèche", "td/weapon-ammo-boulder": "Boulet de pierre",
		"td/weapon-ammo-bullet": "Balle", "td/weapon-ammo-cannonball": "Boulet de canon",
		"forest/target": "Cible", "forest/character-archer": "Archer",
	}],
	["Camp et village", {
		FIRE: "Feu de camp", "forest/tent": "Tente", "forest/fence": "Clôture", "forest/ladder": "Échelle",
		"forest/bridge": "Pont de bois", "forest/platform": "Estrade", "forest/building-platform": "Plancher de cabane",
		"forest/building-structure": "Charpente de cabane", "forest/building-roof": "Toit de cabane",
		"td/wood-structure": "Structure en bois", "td/wood-structure-part": "Pan de bois",
		"td/wood-structure-high": "Haute structure", "td/wood-structure-high-part": "Haut pan de bois",
		"forest/flag": "Fanion", "castle/flag": "Drapeau", "castle/flag-wide": "Drapeau large",
		"castle/flag-pennant": "Flamme", "castle/flag-banner-long": "Longue bannière",
		"castle/flag-banner-short": "Courte bannière", "td/spawn-round": "Socle rond bas",
		"td/spawn-square": "Socle carré bas", "td/selection-a": "Cadre au sol", "td/selection-b": "Cadre en relief",
	}],
]

## Objets plats ou minuscules : on peut construire une tour dessus, ils disparaissent alors.
const SMALL := ["forest/plant", "forest/patch-grass", "forest/patch-dirt", "td/detail-dirt", "td/detail-dirt-large",
	"td/detail-rocks", "td/detail-tree", "td/tile", "td/tile-dirt", "castle/ground", "td/selection-a", "td/selection-b",
	"td/spawn-round", "td/spawn-square", "td/weapon-ammo-arrow", "td/weapon-ammo-boulder", "td/weapon-ammo-bullet",
	"td/weapon-ammo-cannonball", FIRE]

## Personnages du catalogue, joués par ceux du jeu : [modèle, geste, taille].
const PEOPLE := {"forest/character-archer": ["archer", "arc_repos", 2.0]}

static var _names := {}
static var _boxes := {}


## Nom d'un modèle dans l'éditeur, ou "" s'il n'est pas au catalogue.
static func title(model: String) -> String:
	if _names.is_empty():
		for group in CATALOG:
			_names.merge(group[1])
	return _names.get(model, "")


## Un sol remplace l'herbe de ses cases : il est toujours aligné, à plat et à sa taille d'origine.
static func is_ground(model: String) -> bool:
	return model.begins_with("td/tile")


## Taille proposée : les modèles des packs château et forêt sont plus grands que ceux des tours.
static func usual_size(model: String) -> int:
	return 100 if model.begins_with("td/") or model == FIRE else 55


## Objet animé (feu, personnage) : il reste à part du décor immobile.
static func is_alive(model: String) -> bool:
	return model == FIRE or PEOPLE.has(model)


static func make(parent: Node3D, model: String) -> Node3D:
	if PEOPLE.has(model):
		var holder := Node3D.new()
		parent.add_child(holder)
		var who: Array = PEOPLE[model]
		Figurine.creer(holder, who[0], Vector3.ZERO, 0.0, who[2]).jouer(who[1])
		return holder
	if model != FIRE:
		return Models.spawn(parent, model)
	var fire: Node3D = AmbientScript.new()
	parent.add_child(fire)
	fire.setup("fire")
	return fire


static func place(node: Node3D, prop: Array) -> void:
	# Un sol se pose dans le trou laissé par l'herbe, un cheveu plus bas : ses bords la rejoignent.
	var base: float = -0.004 if is_ground(prop[0]) else GROUND + prop[5] / 100.0
	node.position = Vector3(prop[1] / 100.0, base, prop[2] / 100.0)
	node.rotation.y = deg_to_rad(prop[3])
	node.scale = Vector3.ONE * prop[4] / 100.0


## Volume d'un modèle, à taille réelle et sans rotation.
static func box(model: String) -> AABB:
	if model == FIRE:
		return AABB(Vector3(-0.12, 0, -0.12), Vector3(0.24, 0.3, 0.24))
	if not _boxes.has(model):
		var holder := Node3D.new()
		var found := mesh_boxes(Models.spawn(holder, model), Transform3D.IDENTITY)
		var all: AABB = found[0]
		for b in found:
			all = all.merge(b)
		_boxes[model] = all
		holder.free()
	return _boxes[model]


static func mesh_boxes(node: Node, above: Transform3D) -> Array:
	var here: Transform3D = above * node.transform if node is Node3D else above
	var out := [here * node.get_aabb()] if node is MeshInstance3D else []
	for c in node.get_children():
		out += mesh_boxes(c, here)
	return out


## Emprise au sol d'un objet posé, en cases.
static func area(prop: Array) -> Rect2:
	var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(prop[3])).scaled(Vector3.ONE * prop[4] / 100.0)) * box(prop[0])
	return Rect2(turned.position.x + prop[1] / 100.0, turned.position.z + prop[2] / 100.0, turned.size.x, turned.size.z)


## Hauteur du dessus d'un objet par rapport au sol, en centièmes de case.
static func top(prop: Array) -> int:
	var high: float = box(prop[0]).end.y * prop[4]
	return maxi(0, roundi(high - GROUND * 100.0 if is_ground(prop[0]) else high + prop[5]))


## Cases occupées : celle du centre, et celles dont le milieu est recouvert.
static func tiles(prop: Array) -> Array:
	var r := area(prop)
	var out := []
	if not is_ground(prop[0]):
		out.append(Vector2i(floori(prop[1] / 100.0), floori(prop[2] / 100.0)))
	for x in range(floori(r.position.x), ceili(r.end.x)):
		for y in range(floori(r.position.y), ceili(r.end.y)):
			var t := Vector2i(x, y)
			if r.has_point(Vector2(x + 0.5, y + 0.5)) and not out.has(t):
				out.append(t)
	return out


## Aligne un point sur les cases : un sol recouvre des cases entières, un objet se pose au
## milieu, sur un bord ou dans un coin de case.
static func snap(model: String, point: Vector2, turn: int) -> Vector2:
	if not is_ground(model):
		return point.snapped(Vector2(0.5, 0.5))
	var size := box(model).size
	var wide := Vector2(size.x, size.z) if turn % 180 == 0 else Vector2(size.z, size.x)
	return Vector2(_snap_axis(point.x, wide.x), _snap_axis(point.y, wide.y))


static func _snap_axis(v: float, wide: float) -> float:
	return roundf(v) if wide > 1.5 else floorf(v) + 0.5
