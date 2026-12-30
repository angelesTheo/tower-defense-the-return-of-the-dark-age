## Photographie le portrait de chaque tour pour l'interface (assets/ui/tours/<tour>.png).
## À relancer quand l'apparence des tours change (sous Linux sans écran, « xvfb-run -a » devant) :
##   godot --path . -s tools/portraits_tours.gd
extends SceneTree

const TAILLE := 256
const FINESSE := 3
const TowerLook := preload("res://scripts/tower_look.gd")
const Paysages := preload("res://scripts/decor/paysages.gd")

## Cadrage de chaque tour : point visé, largeur de la vue (en cases), cap de la caméra, cap de
## l'arme ou des soldats, geste des soldats.
const CADRES := {
	"pikemen": [Vector3(0.0, 0.40, 0.05), 0.98, 28.0, 0.0, ""],
	"archer": [Vector3(0.0, 0.70, 0.02), 0.88, 24.0, -50.0, "arc_vise"],
	"catapult": [Vector3(0.02, 0.61, 0.0), 1.02, 38.0, 20.0, ""],
	"poison": [Vector3(0.0, 0.62, -0.02), 0.80, 28.0, 0.0, ""],
	"mage": [Vector3(0.0, 0.58, 0.0), 0.86, 30.0, 0.0, ""],
	"bombard": [Vector3(0.0, 0.53, 0.0), 0.88, 40.0, 10.0, ""],
	"trebuchet": [Vector3(0.0, 0.52, 0.0), 1.10, 48.0, 0.0, ""],
	"banner": [Vector3(0.0, 0.52, 0.0), 1.02, 28.0, 0.0, ""],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var studio := SubViewport.new()
	studio.size = Vector2i.ONE * TAILLE * FINESSE
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 2.0
	var soleil := DirectionalLight3D.new()
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 30.0
	studio.add_child(soleil)
	var contre := DirectionalLight3D.new()
	studio.add_child(contre)
	Paysages.eclairer("forest", env, soleil, contre)
	env.fog_enabled = false
	env.ambient_light_energy *= 1.5
	soleil.rotation_degrees = Vector3(-42, 62, 0)
	var camera := Camera3D.new()
	camera.environment = env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	studio.add_child(camera)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/tours"))
	for kind in CADRES:
		var c: Array = CADRES[kind]
		var tour: Node3D = TowerLook.new()
		studio.add_child(tour)
		tour.batir(kind, 0)
		tour.reprendre(deg_to_rad(c[3]))
		if c[4] != "":
			for g in tour._gens:
				g.jouer(c[4])
				g.rotation.y = deg_to_rad(c[3])
			tour.set_process(false)
		camera.size = c[1]
		camera.rotation_degrees = Vector3(-27, c[2], 0)
		camera.position = c[0] + camera.basis.z * 8.0
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := studio.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		img.resize(TAILLE, TAILLE, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/ui/tours/%s.png" % kind)
		print("portrait ", kind)
		tour.free()
	quit()
