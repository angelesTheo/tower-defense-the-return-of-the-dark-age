## Catalogue de l'éditeur de niveaux : tous les objets et scènes du jeu, avec leur image.
## Les images sont prises à l'ouverture de chaque catégorie, puis gardées en mémoire.
extends PanelContainer

const CustomLevels := preload("res://scripts/custom_levels.gd")
const Figurine := preload("res://scripts/figurine.gd")
const MapBuilder := preload("res://scripts/map_builder.gd")
const Paysages := preload("res://scripts/decor/paysages.gd")
const Props := preload("res://scripts/props.gd")
const UiSkin := preload("res://scripts/ui_skin.gd")

const SCENES := "Scènes toutes faites"
const COLUMNS := 6
const PICTURE := 128

## Images déjà prises { modèle ou scène: texture }.
static var _pictures := {}

var _editor
var _hud
var _group := SCENES
var _tabs := {}
var _grid: GridContainer
var _scroll: ScrollContainer
var _items := {}
var _studio: SubViewport
var _camera: Camera3D
var _busy := false


## Remplace main.gd pour construire une scène dans le studio photo.
class Stage:
	extends RefCounted
	var level := {"theme": "forest"}
	var ponds: Array = []
	var trodden: Array = []
	var holder: Node3D

	func is_barren() -> bool:
		return false

	func add_spinner(_node: Node3D, _axis: Vector3, _speed: float) -> void:
		pass

	func add_ambient(kind: String, pos: Vector3) -> void:
		if kind == "fire":
			Props.make(holder, Props.FIRE).position = pos

	func add_figurant(modele: String, pos: Vector3, rot_y: float, geste: String, taille := 1.15) -> void:
		Figurine.creer(holder, modele, pos, rot_y, taille).jouer(geste, geste)


func setup(editor, hud) -> void:
	_editor = editor
	_hud = hud
	visible = false
	position = Vector2(40, 40)
	size = Vector2(960, 640)
	add_theme_stylebox_override("panel", UiSkin.frame("card", Color(UiSkin.SLATE, 0.98), UiSkin.EDGE_LIGHT, 24.0))


func _ready() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var title: Label = _hud._label("Tous les objets du jeu", 30, UiSkin.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var shut: Button = _hud._button("Fermer", close)
	shut.custom_minimum_size = Vector2(120, 34)
	head.add_child(shut)
	var tabs := HFlowContainer.new()
	vb.add_child(tabs)
	for group in [SCENES] + Props.CATALOG.map(func(g): return g[0]):
		var b: Button = _hud._button(group, _open_group.bind(group))
		b.toggle_mode = true
		tabs.add_child(b)
		_tabs[group] = b
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_scroll.add_child(_grid)
	_build_studio()


func toggle() -> void:
	visible = not visible
	if visible:
		_open_group(_group)


func close() -> void:
	visible = false


static func title_of(kind: String) -> String:
	return CustomLevels.DECOR_NAMES[kind] if CustomLevels.DECOR_NAMES.has(kind) else Props.title(kind)


static func picture_of(kind: String) -> Texture2D:
	return _pictures.get(kind)


func _open_group(group: String) -> void:
	_group = group
	for tab in _tabs:
		_tabs[tab].set_pressed_no_signal(tab == group)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_items.clear()
	_scroll.scroll_vertical = 0
	for kind in _kinds(group):
		var b: Button = _hud._button(title_of(kind), _editor.choose.bind(kind))
		b.custom_minimum_size = Vector2(143, 142)
		b.add_theme_font_size_override("font_size", 14)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = true
		b.icon = picture_of(kind)
		_grid.add_child(b)
		_items[kind] = b
	_take_pictures()


static func _kinds(group: String) -> Array:
	for g in Props.CATALOG:
		if g[0] == group:
			return g[1].keys()
	return CustomLevels.DECOR_NAMES.keys()


# --- Studio photo -----------------------------------------------------------------

func _build_studio() -> void:
	_studio = SubViewport.new()
	_studio.size = Vector2i(PICTURE, PICTURE)
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	# Lumière d'un beau jour en forêt, quel que soit le paysage du niveau.
	var jour := Paysages.lire("forest")
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = jour["ambiance"]
	env.ambient_light_energy = jour["ambiance_force"] * 1.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	_camera = Camera3D.new()
	_camera.environment = env
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees = Vector3(-32, 32, 0)
	_studio.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 68, 0)
	sun.light_color = jour["soleil_couleur"]
	sun.light_energy = jour["soleil_force"]
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	_studio.add_child(sun)


## Photographie un par un les objets affichés qui n'ont pas encore d'image.
func _take_pictures() -> void:
	# Sans affichage (tests), il n'y a rien à photographier.
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	while visible:
		var todo := _items.keys().filter(func(k): return not _pictures.has(k))
		if todo.is_empty():
			break
		var kind: String = todo[0]
		var subject := _pose(kind)
		_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_pictures[kind] = ImageTexture.create_from_image(_studio.get_texture().get_image())
		subject.free()
		if _items.has(kind):
			_items[kind].icon = _pictures[kind]
	_busy = false


## Dans le jeu, l'eau des mares fait partie du terrain : ici, un simple disque la montre.
func _pour(holder: Node3D, pond: Array) -> void:
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = pond[2]
	disc.bottom_radius = pond[2]
	disc.height = 0.01
	water.mesh = disc
	water.scale.z = pond[3] / pond[2]
	water.position = Vector3(pond[1].x, Props.GROUND + 0.01, pond[1].y)
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.07, 0.36, 0.38)
	look.roughness = 0.25
	water.material_override = look
	holder.add_child(water)


func _pose(kind: String) -> Node3D:
	var holder := Node3D.new()
	_studio.add_child(holder)
	var frame: AABB
	if MapBuilder.FOOT.has(kind):
		var stage := Stage.new()
		stage.holder = holder
		MapBuilder.build_scene(stage, holder, kind, Vector2i.ZERO, RandomNumberGenerator.new())
		for pond in stage.ponds:
			_pour(holder, pond)
		var foot: Vector2i = MapBuilder.FOOT[kind]
		frame = AABB(Vector3(0, Props.GROUND, 0), Vector3(foot.x, 0.6, foot.y))
		for b in Props.mesh_boxes(holder, Transform3D.IDENTITY):
			frame = frame.merge(b)
	else:
		Props.make(holder, kind)
		frame = Props.box(kind)
	var view := _camera.basis
	var half := 0.1
	for i in 8:
		var corner := view.inverse() * (frame.get_endpoint(i) - frame.get_center())
		half = maxf(half, maxf(absf(corner.x), absf(corner.y)))
	_camera.size = half * 2.1
	_camera.position = frame.get_center() + view.z * 20.0
	return holder
