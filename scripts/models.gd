## Chargement des modèles 3D Kenney (Tower Defense Kit, Castle Kit et Mini Forest, CC0).
extends RefCounted

## Tirages purement visuels (animations décalées, rotations, étincelles) : séparés des
## tirages du jeu (critiques, étourdissements), pour que l'affichage ne change jamais
## le déroulement d'une partie.
static var visual_rng := RandomNumberGenerator.new()
static var _cache := {}


## Instancie "td/tile-straight" ou "castle/wall" sous "parent".
static func spawn(parent: Node3D, model: String, pos := Vector3.ZERO, rot_y := 0.0, scale := 1.0) -> Node3D:
	if not _cache.has(model):
		_cache[model] = load("res://assets/models/%s.glb" % model)
	var n: Node3D = _cache[model].instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale
	parent.add_child(n)
	return n
