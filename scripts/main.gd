## Scène principale en 3D : terrain, état de la partie (or, vies, vagues),
## construction des tours et gestion des ennemis.
##
## La logique du jeu travaille en « coordonnées monde » 2D (une case = TILE unités,
## x vers l'est, y vers le sud). to_3d() convertit vers la scène 3D, où une case
## mesure 1 mètre : x -> X, y -> Z.
extends Node3D

signal state_changed

const GameData := preload("res://scripts/game_data.gd")
const Levels := preload("res://scripts/levels.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/mesh_kit.gd")
const MapBuilder := preload("res://scripts/map_builder.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const TowerScript := preload("res://scripts/tower.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const EffectScript := preload("res://scripts/effect.gd")
const HudScript := preload("res://scripts/hud.gd")
const Achievements := preload("res://scripts/achievements.gd")
const CustomLevels := preload("res://scripts/custom_levels.gd")
const Skills := preload("res://scripts/skills.gd")
const AmbientScript := preload("res://scripts/ambient.gd")
const SfxScript := preload("res://scripts/sfx.gd")
const DebrisScript := preload("res://scripts/debris.gd")
const Efx := preload("res://scripts/efx.gd")

const TILE := GameData.TILE
const COLS := 16
const ROWS := 11

## Hauteur du dessus des tuiles d'herbe.
const GROUND_Y := 0.2
const PATH_Y := 0.2

## Secondes entre la fin du combat et l'écran de victoire ou de défaite.
const END_SCREEN_DELAY := 2.2

## Lancement automatique des vagues : temps de préparation avant la première,
## puis pause entre deux vagues. Le joueur peut toujours lancer plus tôt.
const FIRST_WAVE_WAIT := 30.0
const NEXT_WAVE_WAIT := 20.0

# --- Scène : caméra, lumière, environnement -------------------------------

## Ambiance lumineuse de chaque chapitre : forêt claire, automne doré, terres de cendre.
## Ciel et lumière de chaque paysage.
const MOODS := {
	"forest": {"sky_top": Color(0.36, 0.55, 0.82), "horizon": Color(0.72, 0.82, 0.9),
			"sky_bottom": Color(0.3, 0.38, 0.45),
		"ambient": Color(0.62, 0.66, 0.75), "ambient_energy": 0.55, "sun": Color(1.0, 0.96, 0.88), "sun_energy": 1.0},
	"autumn": {"sky_top": Color(0.45, 0.52, 0.72), "horizon": Color(0.95, 0.78, 0.58),
			"sky_bottom": Color(0.4, 0.33, 0.3),
		"ambient": Color(0.68, 0.64, 0.62), "ambient_energy": 0.55, "sun": Color(1.0, 0.9, 0.74), "sun_energy": 1.0},
	"ash": {"sky_top": Color(0.16, 0.13, 0.2), "horizon": Color(0.62, 0.3, 0.22), "sky_bottom": Color(0.14, 0.11, 0.12),
		"ambient": Color(0.56, 0.52, 0.66), "ambient_energy": 0.6, "sun": Color(0.95, 0.82, 0.86), "sun_energy": 0.9},
	"swamp": {"sky_top": Color(0.32, 0.4, 0.36), "horizon": Color(0.62, 0.68, 0.58),
			"sky_bottom": Color(0.25, 0.3, 0.26),
		"ambient": Color(0.6, 0.66, 0.6), "ambient_energy": 0.55, "sun": Color(0.92, 0.95, 0.85), "sun_energy": 0.85},
	"snow": {"sky_top": Color(0.5, 0.62, 0.82), "horizon": Color(0.88, 0.92, 0.98),
			"sky_bottom": Color(0.6, 0.65, 0.72),
		"ambient": Color(0.7, 0.74, 0.82), "ambient_energy": 0.6, "sun": Color(1.0, 0.98, 0.95), "sun_energy": 0.95},
	"coast": {"sky_top": Color(0.3, 0.58, 0.88), "horizon": Color(0.78, 0.88, 0.94),
			"sky_bottom": Color(0.3, 0.45, 0.55),
		"ambient": Color(0.64, 0.68, 0.74), "ambient_energy": 0.55, "sun": Color(1.0, 0.97, 0.9), "sun_energy": 1.05},
	"ruins": {"sky_top": Color(0.4, 0.6, 0.85), "horizon": Color(0.98, 0.88, 0.7), "sky_bottom": Color(0.45, 0.4, 0.32),
		"ambient": Color(0.7, 0.66, 0.6), "ambient_energy": 0.55, "sun": Color(1.0, 0.93, 0.8), "sun_energy": 1.05},
	"graveyard": {"sky_top": Color(0.1, 0.12, 0.22), "horizon": Color(0.36, 0.4, 0.55),
			"sky_bottom": Color(0.1, 0.1, 0.14),
		"ambient": Color(0.5, 0.55, 0.7), "ambient_energy": 0.65, "sun": Color(0.75, 0.82, 1.0), "sun_energy": 0.75},
	"burnt": {"sky_top": Color(0.25, 0.16, 0.14), "horizon": Color(0.85, 0.42, 0.2),
			"sky_bottom": Color(0.2, 0.12, 0.1),
		"ambient": Color(0.66, 0.56, 0.5), "ambient_energy": 0.6, "sun": Color(1.0, 0.78, 0.6), "sun_energy": 0.95},
	"citadel": {"sky_top": Color(0.08, 0.05, 0.12), "horizon": Color(0.45, 0.15, 0.3),
			"sky_bottom": Color(0.06, 0.04, 0.08),
		"ambient": Color(0.55, 0.48, 0.66), "ambient_energy": 0.65, "sun": Color(0.9, 0.75, 0.9), "sun_energy": 0.85},
}

## Affiche l'écran titre au lancement (désactivé par les tests automatiques).
var show_intro := true

## Éditeur de niveaux ouvert (level_editor.gd) : la carte s'affiche, mais la partie ne tourne pas.
var editing := false

## Données du niveau en cours (chemin, château, vagues, chapitre…), voir levels.gd.
var level: Dictionary = {}
var gold := 0
var lives := 0
var wave_index := 0 ## Nombre de vagues déjà lancées.
var wave_running := false
var game_over := false
var victory := false

## Une polyligne par voie d'entrée (en coordonnées monde), depuis hors de l'écran.
var lanes: Array = []
var path_points := PackedVector2Array()
var path_tiles := {}

## Liaisons du chemin entre cases voisines (case -> {case voisine: true}) :
## sert à choisir les tuiles de route (virage, croisement, embranchement).
var path_links := {}

## Cases d'eau (rivières, lacs) : on ne peut pas y construire.
var water := {}
var blocked := {}

## Petits détails de décor par case, retirés quand on y construit une tour.
var tile_decor := {}
var towers := {}
var enemies: Array = []

var build_kind := ""
var selected_tower = null
var hover_tile := Vector2i(-100, -100)

var camera: Camera3D
var wave_countdown := FIRST_WAVE_WAIT
var auto_waves := true

## Succès obtenus pendant la partie, rappelés sur l'écran de fin.
var new_achievements: Array = []

## Ennemis qui ont atteint le château pendant la partie { type: nombre }, pour l'écran de défaite.
var leaks := {}

## Or au moment où la partie se termine (les tours tirent encore pendant le bandeau de fin).
var final_gold := 0
var hud

## Bruitages des tours (voir sfx.gd).
var sfx

## Débris physiques (voir debris.gd), et villageois (voir villagers/villagers.gd, null sans LimboAI).
var debris
var villagers

var _spawn_queue: Array = []
var _wave_time := 0.0
var _bounty_rest := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _world: Node3D
var _ambients: Node3D
var _units: Node3D
var _fx: Node3D
var _cursor: MeshInstance3D
var _range_disc: MeshInstance3D
var _range_ring: MeshInstance3D
var _spinners: Array = []
var _hint: MeshInstance3D

## Aperçu translucide de la tour à construire, sous le curseur.
var _ghost: Node3D
var _ghost_kind := ""
var _ghost_ok := true

## Pour les succès : tours construites pendant la partie, et leurs types.
var _built_count := 0
var _kinds_built := {}
var _hint_t := 0.0


func _ready() -> void:
	editing = HudScript.start_mode == "editor"
	level = Levels.to_play()
	Achievements.counting = not level.has("custom")
	gold = level["gold"]
	lives = level["lives"]
	_setup_scene()
	build_world()
	if not editing:
		_preload_enemies()
	_units = Node3D.new()
	_fx = Node3D.new()
	add_child(_units)
	add_child(_fx)
	debris = DebrisScript.new()
	add_child(debris)
	debris.setup(GROUND_Y)
	_add_villagers()
	_build_indicators()
	sfx = SfxScript.new()
	add_child(sfx)
	hud = HudScript.new()
	hud.main = self
	add_child(hud)
	state_changed.emit()


## Construit la carte du niveau. L'éditeur rappelle cette fonction après chaque modification.
func build_world() -> void:
	for old in [_world, _ambients]:
		if old:
			remove_child(old)
			old.queue_free()
	for d in [path_tiles, path_links, water, blocked, tile_decor]:
		d.clear()
	lanes.clear()
	_spinners.clear()
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	_ambients = Node3D.new()
	add_child(_ambients)
	_build_path()
	MapBuilder.build(self, _world)


## Chargés à la demande : sans l'extension LimboAI, leurs scripts ne compilent pas et le jeu s'en passe.
func _add_villagers() -> void:
	if editing or DisplayServer.get_name() == "headless" or not ClassDB.class_exists("BTPlayer"):
		return
	villagers = load("res://scripts/villagers/villagers.gd").new()
	add_child(villagers)
	villagers.setup(self)


## Ciel et lumière du paysage.
func apply_mood() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var mood: Dictionary = MOODS.get(level["theme"], MOODS["forest"])
	sky_mat.sky_top_color = mood["sky_top"]
	sky_mat.sky_horizon_color = mood["horizon"]
	sky_mat.ground_horizon_color = mood["horizon"]
	sky_mat.ground_bottom_color = mood["sky_bottom"]
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_env.sky = sky
	_env.ambient_light_color = mood["ambient"]
	_env.ambient_light_energy = mood["ambient_energy"]
	_sun.light_energy = mood["sun_energy"]
	_sun.light_color = mood["sun"]


func _setup_scene() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_SKY
	# Lumière ambiante neutre et tonemap linéaire : on garde les couleurs d'origine des modèles.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	# Pas d'ombres temps réel (grain sur certaines cartes graphiques) :
	# tours et ennemis ont une ombre "pastille" nette à la place.
	sun.shadow_enabled = false
	add_child(sun)
	_sun = sun
	apply_mood()

	camera = Camera3D.new()
	camera.fov = 34.0
	# Vue de trois quarts assez plongeante : les tours ne masquent pas le chemin.
	var target := Vector3(COLS / 2.0, 0.0, ROWS / 2.0 + 0.4)
	var pitch := deg_to_rad(58.0)
	var dist := 21.0
	add_child(camera)
	camera.look_at_from_position(target + Vector3(0, sin(pitch) * dist, cos(pitch) * dist), target)
	# Décale l'image vers la gauche pour laisser la place au panneau de droite.
	camera.h_offset = 1.55
	camera.current = true


# --- Conversions -------------------------------------------------------------

func to_3d(w: Vector2, y := PATH_Y) -> Vector3:
	return Vector3(w.x / TILE, y, w.y / TILE)


func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t.x * TILE + TILE / 2.0, t.y * TILE + TILE / 2.0)


func tile_3d(t: Vector2i, y := GROUND_Y) -> Vector3:
	return Vector3(t.x + 0.5, y, t.y + 0.5)


func in_map(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < COLS and t.y < ROWS


func can_build(t: Vector2i) -> bool:
	return in_map(t) and not path_tiles.has(t) and not blocked.has(t) and not towers.has(t)


func add_spinner(node: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append([node, axis, speed])


## Charge d'avance les modèles et animations des ennemis du niveau (en en construisant
## un de chaque type, aussitôt libéré) : sinon la première apparition de chaque type
## fige le jeu de 10 à 35 ms en pleine vague.
func _preload_enemies() -> void:
	var kinds := {}
	for wave in level["waves"]:
		for group in wave:
			var d: Dictionary = GameData.ENEMIES[group["type"]]
			kinds[group["type"]] = true
			if d.has("raise"):
				kinds[d["raise"]["kind"]] = true
			for follower in d.get("spawn_on_death", {}):
				kinds[follower] = true
	for kind in kinds:
		var e = EnemyScript.new()
		e.setup(kind, 1.0, lanes[0], self)
		e.free()


## Nœuds du décor animés par add_spinner (à ne pas figer dans un MultiMesh).
func spinner_nodes() -> Array:
	return _spinners.map(func(entry: Array): return entry[0])


# --- Carte -----------------------------------------------------------------

func _build_path() -> void:
	for pts in level["lanes"]:
		var lane := PackedVector2Array()
		# Les ennemis partent loin dans la forêt, hors de l'écran, et arrivent par la route.
		lane.append(tile_center(spawn_tile(pts[0])))
		for p in pts:
			lane.append(tile_center(p))
		var tiles: Array = Levels.polyline_tiles(pts)
		for k in tiles.size():
			path_tiles[tiles[k]] = true
			if k > 0:
				_link(tiles[k - 1], tiles[k])
		lanes.append(lane)
	path_points = PackedVector2Array() if lanes.is_empty() else lanes[0]
	for t in level["water"]:
		water[t] = true
		blocked[t] = true
	var c: Rect2i = level["castle"]
	# Le château est recentré sur l'arrivée du chemin (voir castle_shift) : il déborde
	# alors d'une demi-case, et ces cases ne peuvent plus recevoir de tour.
	var shift := castle_shift()
	var over := Vector2i(int(signf(shift.x)), int(signf(shift.y)))
	for x in range(c.position.x, c.end.x):
		for y in range(c.position.y, c.end.y):
			blocked[Vector2i(x, y)] = true
			var t := Vector2i(x, y) + over
			if not c.has_point(t) and in_map(t) and not path_tiles.has(t):
				blocked[t] = true


## Décalage (en cases) du château par rapport au centre de ses 2x2 cases, pour que
## sa porte soit dans l'axe de la case où arrive la première voie.
func castle_shift() -> Vector2:
	# L'éditeur peut afficher une carte sans aucune route.
	if level["lanes"].is_empty():
		return Vector2.ZERO
	var c: Rect2i = level["castle"]
	var lane: Array = level["lanes"][0]
	var e: Vector2i = lane[lane.size() - 1]
	var p: Vector2i = lane[lane.size() - 2]
	var diff := Vector2(e) + Vector2(0.5, 0.5) - (Vector2(c.position) + Vector2(c.size) / 2.0)
	diff = diff.clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	return Vector2(0.0, diff.y) if e.x != p.x else Vector2(diff.x, 0.0)


func _link(a: Vector2i, b: Vector2i) -> void:
	if not path_links.has(a):
		path_links[a] = {}
	if not path_links.has(b):
		path_links[b] = {}
	path_links[a][b] = true
	path_links[b][a] = true


## Direction vers l'extérieur d'une case d'entrée (hors de la carte).
func entry_dir(entry: Vector2i) -> Vector2i:
	if entry.x < 0:
		return Vector2i(-1, 0)
	if entry.x >= COLS:
		return Vector2i(1, 0)
	if entry.y < 0:
		return Vector2i(0, -1)
	return Vector2i(0, 1)


## Point d'apparition, loin dans la forêt dans le prolongement de l'entrée.
func spawn_tile(entry: Vector2i) -> Vector2i:
	var d := entry_dir(entry)
	var t := entry
	while t.x >= MapBuilder.RING_MIN.x - 3 and t.x <= MapBuilder.RING_MAX.x + 3 \
			and t.y >= MapBuilder.RING_MIN.y - 3 and t.y <= MapBuilder.RING_MAX.y + 3:
		t += d
	return t


func _build_indicators() -> void:
	_cursor = Kit.box(self, Vector3(0.96, 0.03, 0.96), Vector3.ZERO, Color(1, 1, 1, 0.35))
	_range_disc = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.02
	disc.radial_segments = 48
	_range_disc.mesh = disc
	_range_disc.material_override = Kit.mat(Color(1, 1, 0.8, 0.13))
	_range_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_range_disc)
	_range_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.97
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 4
	_range_ring.mesh = ring
	_range_ring.material_override = Kit.mat(Color(1, 1, 0.8, 0.8))
	_range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_range_ring)
	_update_indicators()


func _show_range(center: Vector3, r_world: float) -> void:
	var r := r_world / TILE
	_range_disc.visible = true
	_range_ring.visible = true
	_range_disc.position = center + Vector3(0, 0.03, 0)
	_range_disc.scale = Vector3(r, 1, r)
	_range_ring.position = center + Vector3(0, 0.04, 0)
	_range_ring.scale = Vector3(r, 1, r)


## Repère clignotant sur une case (tutoriel). Une case hors carte le cache.
func set_hint_tile(t: Vector2i) -> void:
	if _hint == null:
		_hint = Kit.box(self, Vector3(0.9, 0.04, 0.9), Vector3.ZERO, Color(1.0, 0.85, 0.2, 0.55))
		_hint.material_override = _hint.material_override.duplicate()
	_hint.visible = in_map(t)
	_hint.position = tile_3d(t, GROUND_Y + 0.03)


func _update_indicators() -> void:
	if _cursor == null:
		return
	_range_disc.visible = false
	_range_ring.visible = false
	_cursor.visible = false
	if game_over or editing:
		return
	_update_ghost()
	if is_instance_valid(selected_tower):
		_cursor.visible = true
		_cursor.position = tile_3d(selected_tower.tile, GROUND_Y + 0.02)
		_cursor.material_override = Kit.mat(Color(1, 0.85, 0.3, 0.45))
		_show_range(tile_3d(selected_tower.tile), selected_tower.stats()["range"])
	elif in_map(hover_tile):
		_cursor.visible = true
		_cursor.position = tile_3d(hover_tile, GROUND_Y + 0.02)
		if build_kind != "":
			var ok := can_build(hover_tile) and gold >= Skills.cost(build_kind)
			_cursor.material_override = Kit.mat(Color(0.3, 1.0, 0.3, 0.45) if ok else Color(1.0, 0.25, 0.2, 0.45))
			_show_range(tile_3d(hover_tile), Skills.stats(build_kind, 0)["range"])
		else:
			_cursor.material_override = Kit.mat(Color(1, 1, 1, 0.25))


## Aperçu de la tour pendant le placement : le vrai modèle, translucide,
## teinté de vert si l'emplacement est libre et l'or suffisant, de rouge sinon.
func _update_ghost() -> void:
	var wanted := build_kind != "" and not game_over and in_map(hover_tile) and not is_instance_valid(selected_tower)
	if not wanted:
		if _ghost:
			_ghost.visible = false
		return
	if _ghost == null or _ghost_kind != build_kind:
		if _ghost:
			_ghost.queue_free()
		_ghost = TowerScript.new()
		_ghost.setup(build_kind, self, hover_tile)
		_ghost.set_process(false)
		add_child(_ghost)
		_ghost_kind = build_kind
		_ghost_ok = not _ghost_ok
	var ok := can_build(hover_tile) and gold >= Skills.cost(build_kind)
	if ok != _ghost_ok:
		_ghost_ok = ok
		_tint_ghost(_ghost, Color(0.75, 1.0, 0.75, 0.6) if ok else Color(1.0, 0.45, 0.4, 0.55))
	_ghost.position = tile_3d(hover_tile)
	_ghost.visible = true


func _tint_ghost(node: Node, tint: Color) -> void:
	for c in node.get_children():
		_tint_ghost(c, tint)
	var mi := node as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mi.mesh.get_surface_count():
		var meta := "ghost_base_%d" % i
		var base: Material = mi.get_meta(meta) if mi.has_meta(meta) else mi.get_active_material(i)
		mi.set_meta(meta, base)
		var m := base.duplicate() as BaseMaterial3D
		if m == null:
			continue
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = m.albedo_color * tint
		mi.set_surface_override_material(i, m)
	mi.material_override = null


# --- Tours -------------------------------------------------------------------

## Une tour est disponible à partir du niveau où elle se débloque (ou si on a déjà
## dépassé ce niveau dans la campagne, ou en mode admin).
func tower_available(kind: String) -> bool:
	# Dans un niveau de joueur, c'est son créateur qui choisit les tours.
	if level.has("towers"):
		return level["towers"].has(kind)
	var u: int = Skills.TOWER_UNLOCK[kind]
	# Seul le niveau joué compte (même en rejouant un ancien niveau), pour que
	# chaque tour arrive avec l'ennemi qui la rend nécessaire.
	return level["index"] >= u or Achievements.is_admin()


func select_build(kind: String) -> void:
	if game_over or not tower_available(kind):
		return
	build_kind = "" if build_kind == kind else kind
	selected_tower = null
	_update_indicators()
	state_changed.emit()


func cancel_actions() -> void:
	build_kind = ""
	selected_tower = null
	_update_indicators()
	state_changed.emit()


func try_build(t: Vector2i, kind: String) -> bool:
	var cost: int = Skills.cost(kind)
	if not tower_available(kind):
		return false
	if not can_build(t):
		hud.flash("Impossible de construire ici.")
		return false
	if gold < cost:
		hud.flash("Pas assez d'or.")
		return false
	gold -= cost
	for n in tile_decor.get(t, []):
		n.queue_free()
	tile_decor.erase(t)
	var tw = TowerScript.new()
	tw.setup(kind, self, t)
	_units.add_child(tw)
	towers[t] = tw
	spawn_effect("build", tile_center(t))
	_built_count += 1
	_kinds_built[kind] = true
	var kinds_now := {}
	for other in towers.values():
		kinds_now[other.kind] = true
	_notify(Achievements.add("built") + Achievements.add("built_" + kind) + Achievements.best("best_kinds",
			kinds_now.size()))
	_update_indicators()
	state_changed.emit()
	return true


func select_tower(tw) -> void:
	build_kind = ""
	selected_tower = tw
	_update_indicators()
	state_changed.emit()


func upgrade_selected() -> void:
	var tw = selected_tower
	if game_over or not is_instance_valid(tw) or not tw.can_upgrade():
		return
	var cost: int = tw.upgrade_cost()
	if gold < cost:
		hud.flash("Pas assez d'or.")
		return
	gold -= cost
	tw.upgrade(cost)
	spawn_effect("build", tile_center(tw.tile))
	Efx.play(_fx, "amelioration", tile_3d(tw.tile), 0.9)
	_notify(Achievements.add("upgrades") + (Achievements.add("max_level") if not tw.can_upgrade() else []))
	_update_indicators()
	state_changed.emit()


## Passe la tour choisie à la cible suivante : le plus avancé, le plus fort, le plus faible.
func cycle_target() -> void:
	var tw = selected_tower
	if game_over or not is_instance_valid(tw) or not tw.can_target():
		return
	var modes: Array = GameData.TARGET_MODES.keys()
	tw.target_mode = modes[(modes.find(tw.target_mode) + 1) % modes.size()]
	hud.flash("Cette tour vise l'ennemi le plus %s." % GameData.TARGET_MODES[tw.target_mode])
	state_changed.emit()


func sell_selected() -> void:
	var tw = selected_tower
	if game_over or not is_instance_valid(tw):
		return
	gold += tw.sell_value()
	_notify(Achievements.add("sold"))
	towers.erase(tw.tile)
	selected_tower = null
	tw.queue_free()
	_update_indicators()
	state_changed.emit()


# --- Vagues ------------------------------------------------------------------

func total_waves() -> int:
	return level["waves"].size()


## Le décompte s'arrête pendant le tutoriel, qui avance au rythme du joueur.
func auto_waves_active() -> bool:
	return auto_waves and not (hud and is_instance_valid(hud._tutorial))


## Ennemis de la prochaine vague : { type: nombre }, vide après la dernière.
func next_wave_foes() -> Dictionary:
	var foes := {}
	if wave_index < total_waves():
		for group in level["waves"][wave_index]:
			foes[group["type"]] = foes.get(group["type"], 0) + int(group["count"])
	return foes


func can_start_wave() -> bool:
	return not wave_running and not game_over and wave_index < total_waves()


func start_next_wave() -> void:
	if not can_start_wave():
		return
	if auto_waves_active() and wave_countdown > 0.5:
		_notify(Achievements.add("early_waves"))
	_spawn_queue.clear()
	for group in level["waves"][wave_index]:
		for i in int(group["count"]):
			_spawn_queue.append({"time": group["delay"] + i * group["interval"], "type": group["type"],
					"lane": int(group.get("lane", 0)), "hp": float(group.get("hp", 1.0))})
	_spawn_queue.sort_custom(func(a, b): return a["time"] < b["time"])
	_wave_time = 0.0
	wave_index += 1
	wave_running = true
	hud.flash("Vague %d en approche !" % wave_index)
	state_changed.emit()


func _process(delta: float) -> void:
	for s in _spinners:
		if is_instance_valid(s[0]):
			s[0].rotate_object_local(s[1], s[2] * delta)
	_update_hover()
	if editing:
		return
	if _hint and _hint.visible:
		_hint_t += delta
		(_hint.material_override as StandardMaterial3D).albedo_color.a = 0.25 + 0.4 * absf(sin(_hint_t * 4.0))
	if not wave_running:
		if can_start_wave() and auto_waves_active():
			# En secondes réelles : la vitesse x2 ou x3 accélère les combats, pas la préparation.
			wave_countdown -= delta / maxf(Engine.time_scale, 0.001)
			if wave_countdown <= 0.0:
				start_next_wave()
		return
	_wave_time += delta
	while not _spawn_queue.is_empty() and _spawn_queue[0]["time"] <= _wave_time:
		var next: Dictionary = _spawn_queue.pop_front()
		_spawn_enemy(next["type"], next["lane"], next["hp"])
	if _spawn_queue.is_empty() and enemies.is_empty():
		_end_wave()


func _spawn_enemy(kind: String, lane := 0, hp_scale := 1.0):
	var e = EnemyScript.new()
	# La résistance gagnée à chaque vague plafonne à la 9e vague.
	var hp_mult: float = (1.0 + GameData.HP_GROWTH_PER_WAVE * mini(wave_index - 1, 8)) * level["hp_mult"]
	if kind == "warlord":
		hp_mult = 1.8 * level["hp_mult"]
	e.setup(kind, hp_mult * hp_scale, lanes[lane % lanes.size()], self)
	e.died.connect(_on_enemy_died)
	e.reached_end.connect(_on_enemy_escaped)
	_units.add_child(e)
	enemies.append(e)
	return e


## Ennemi qui apparaît là où se trouve un autre : morts relevés par un nécromancien,
## soldats qui sortent d'une tour de siège détruite.
func spawn_follower(kind: String, source, back := 0.0) -> void:
	if game_over:
		return
	var e = _spawn_enemy(kind, 0, 0.7)
	e.follow(source, back)


func _end_wave() -> void:
	wave_running = false
	if wave_index >= total_waves():
		_finish(true)
		return
	var bonus := 20 + 5 * wave_index
	gold += bonus
	_notify(Achievements.add("gold", bonus))
	hud.flash("Vague %d repoussée ! +%d or" % [wave_index, bonus])
	wave_countdown = NEXT_WAVE_WAIT
	state_changed.emit()


func _on_enemy_died(e) -> void:
	enemies.erase(e)
	# Dans les armées, chaque ennemi rapporte moins : les fractions de pièce s'additionnent.
	_bounty_rest += e.reward * level.get("bounty", 1.0)
	var pay := int(_bounty_rest + 0.001)
	_bounty_rest -= pay
	gold += pay
	_notify(Achievements.add("kills") + Achievements.add("kills_" + e.kind) + Achievements.add("gold", pay))
	if pay > 0:
		spawn_effect("coin", e.wpos, pay)
	state_changed.emit()


func _on_enemy_escaped(e) -> void:
	enemies.erase(e)
	if game_over:
		return
	leaks[e.kind] = leaks.get(e.kind, 0) + 1
	lives = max(0, lives - e.lives_cost)
	hud.flash("Le château est touché ! -%d" % e.lives_cost)
	state_changed.emit()
	if lives <= 0:
		_finish(false)


func _finish(won: bool) -> void:
	game_over = true
	final_gold = gold
	victory = won
	if won and level.has("custom"):
		if not Achievements.is_admin():
			CustomLevels.record_win(level["custom"], Achievements.stars_for(lives, level["lives"], level["star_lives"]))
	elif won:
		Levels.mark_won(level["index"])
		_notify(Achievements.level_won({"lives": lives, "max_lives": int(level["lives"]),
			"star_lives": int(level["star_lives"]), "level": int(level["index"]),
			"chapter": int(level["chapter"]), "chapter_end": Levels.is_chapter_end(level["index"]),
			"built": _built_count, "kinds_used": _kinds_built.size()}))
	else:
		_notify(Achievements.add("defeats"))
	Achievements.save()
	wave_running = false
	build_kind = ""
	selected_tower = null
	_update_indicators()
	Engine.time_scale = 1.0
	state_changed.emit()
	# Courte pause avant l'écran de fin : on voit tomber le dernier ennemi
	# (ou le château céder) et un bandeau annonce le résultat.
	if hud:
		hud.show_end_banner(won)
	get_tree().create_timer(END_SCREEN_DELAY, true, false, true).timeout.connect(_show_end_screen)


func _show_end_screen() -> void:
	get_tree().paused = true
	hud.show_end(victory)


## Succès obtenus : bandeau à l'écran et rappel en fin de niveau.
func _notify(got: Array) -> void:
	for a in got:
		new_achievements.append(a)
		if hud:
			hud.show_achievement(a)


func restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


# --- Ciblage et projectiles ------------------------------------------------

func enemies_in_range(pos: Vector2, radius: float) -> Array:
	var out: Array = []
	var r2 := radius * radius
	for e in enemies:
		if is_instance_valid(e) and e.alive and e.wpos.distance_squared_to(pos) <= r2:
			out.append(e)
	return out


## Cible d'une tour selon le choix du joueur (GameData.TARGET_MODES), ou null si personne
## n'est à portée. À égalité, l'ennemi le plus avancé l'emporte.
## L'alchimiste vise d'abord ceux qui ne sont pas encore empoisonnés, car ses fioles ne se
## cumulent pas. Le trébuchet réglé sur « le plus fort » vise d'abord les nécromanciens.
func find_target(tw, radius: float):
	var best = null
	var best_score := -INF
	for e in enemies_in_range(tw.wpos, radius):
		var score := 0.0
		if tw.target_mode == "strong":
			score = e.hp
			if tw.kind == "trebuchet" and e.kind == "necromancer":
				score += 1.0e6
		elif tw.target_mode == "weak":
			score = -e.hp
		if tw.kind == "poison" and e.is_poisoned():
			score -= 1.0e7
		if best == null or score > best_score or (score == best_score and e.progress > best.progress):
			best_score = score
			best = e
	return best


## Bonus d'étendard pour une tour : [dégâts en plus, armure ignorée en plus].
## Seul le meilleur étendard à portée compte.
func aura_for(tw) -> Array:
	var best := [0.0, 0.0]
	for other in towers.values():
		if other.kind != "banner" or other == tw:
			continue
		var s: Dictionary = other.stats()
		if other.wpos.distance_to(tw.wpos) <= s["range"] and s["aura_dmg"] > best[0]:
			best = [s["aura_dmg"], s["aura_pierce"]]
	return best


## Éclair de la tour de mage, de point en point.
func spawn_bolt(points: Array) -> void:
	var fx = EffectScript.new()
	fx.kind = "bolt"
	fx.points = points
	fx.main = self
	_fx.add_child(fx)
	# La foudre tombe sur la cible visée ; les rebonds gardent le seul éclair.
	Efx.play(_fx, "eclair", points[1] - Vector3(0, 0.3, 0), 0.17)


func spawn_projectile(kind: String, from: Vector3, target, damage: float, pierce: float, splash: float,
		extra := {}) -> void:
	var p = ProjectileScript.new()
	_fx.add_child(p)
	p.setup(kind, self, from, target, damage, pierce, splash)
	p.extra = extra


## Animation de décor (feu de camp…) posée au sol à "pos".
func add_ambient(kind: String, pos: Vector3) -> void:
	var a = AmbientScript.new()
	a.position = pos
	_ambients.add_child(a)
	a.setup(kind)


func ambients() -> Node3D:
	return _ambients


## Pose un objet de plus sans reconstruire toute la carte (éditeur).
func add_prop(prop: Array) -> void:
	MapBuilder.add_late_prop(self, _world, prop)


func spawn_effect(kind: String, world_pos: Vector2, value := 0) -> void:
	var fx = EffectScript.new()
	fx.kind = kind
	fx.value = value
	fx.main = self
	_fx.add_child(fx)
	fx.position = to_3d(world_pos, GROUND_Y)
	if kind == "blast":
		debris.stones(fx.position)
		Efx.play(_fx, "impact", fx.position + Vector3(0, 0.15, 0), 0.3)


# --- Entrées -----------------------------------------------------------------

## Point du terrain sous la souris, en cases (rayon de la caméra contre le plan du sol).
func mouse_point() -> Vector2:
	var mp := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mp)
	var dir := camera.project_ray_normal(mp)
	if absf(dir.y) < 0.0001:
		return Vector2(-100, -100)
	var t := (GROUND_Y - origin.y) / dir.y
	if t < 0.0:
		return Vector2(-100, -100)
	var hit := origin + dir * t
	return Vector2(hit.x, hit.z)


func mouse_tile() -> Vector2i:
	return Vector2i(mouse_point().floor())


func _update_hover() -> void:
	if camera == null:
		return
	var t := mouse_tile()
	if t != hover_tile:
		hover_tile = t
		_update_indicators()


func _unhandled_input(event: InputEvent) -> void:
	if game_over or editing:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var t := mouse_tile()
			if build_kind != "":
				if not in_map(t):
					return
				# Maj enfoncée : on garde le mode construction pour poser plusieurs tours.
				if try_build(t, build_kind) and not event.shift_pressed:
					build_kind = ""
			else:
				selected_tower = towers.get(t)
			_update_indicators()
			state_changed.emit()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_actions()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				select_build(GameData.TOWER_ORDER[event.keycode - KEY_1])
			# Raccourcis du mode admin : G = +1000 or, V = victoire immédiate.
			KEY_G:
				if Achievements.is_admin() and not game_over:
					gold += 1000
					state_changed.emit()
			KEY_V:
				if Achievements.is_admin() and not game_over:
					_finish(true)
			KEY_ESCAPE:
				cancel_actions()
			KEY_SPACE:
				start_next_wave()
			KEY_U:
				upgrade_selected()
			KEY_C:
				cycle_target()
			KEY_DELETE, KEY_BACKSPACE:
				sell_selected()
