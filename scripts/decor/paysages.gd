## Les dix paysages du jeu : lumière, brume, sol, roche, eau et feuillages de chaque chapitre.
## Lumière chaude d'un soleil bas, ombres froides : c'est ce contraste qui donne le ton.
extends RefCounted

## Valeurs communes ; chaque paysage ne redit que ce qui change.
const BASE := {
	# Soleil : hauteur et direction (degrés), couleur, force ; contre-jour sans ombre pour les faces cachées.
	"soleil": Vector2(-42, -40), "soleil_couleur": Color(1.0, 0.82, 0.56), "soleil_force": 2.9,
	"contre": Color(0.45, 0.66, 0.95), "contre_force": 0.22,
	"ambiance": Color(0.36, 0.58, 0.82), "ambiance_force": 0.46,
	"ciel": [Color(0.36, 0.55, 0.82), Color(0.72, 0.82, 0.9), Color(0.3, 0.38, 0.45)],
	"brume": Color(0.62, 0.74, 0.80), "brume_force": 0.0015,
	"contraste": 1.10, "saturation": 1.08, "clarte": 1.0,
	# Sol. Numéros de matières : voir tools/graphismes/matieres.py.
	"couche_herbe": 20, "herbe": [Color(0.86, 0.92, 0.74), Color(1.0, 1.0, 0.86)],
	"brins": [Color(0.20, 0.27, 0.08), Color(0.42, 0.48, 0.17)], "densite": 1.0,
	"couche_terre": 19, "terre": Color(1.0, 0.95, 0.88), "plaques": 0.35,
	"couche_route": 11, "route": Color(1.0, 0.97, 0.92), "pavage": 1.0,
	"couche_roche": 21, "roche": Color(1.0, 1.0, 1.0), "roche_bas": Color(0.72, 0.68, 0.62),
	# Végétation : deux teintes mêlées, une troisième pour un arbre sur cinq (alpha = 1 pour l'activer).
	"feuilles": [Color(0.20, 0.32, 0.07), Color(0.42, 0.50, 0.12), Color(0.5, 0.5, 0.12, 0.0)],
	"sapin": Color(0.12, 0.24, 0.12),
	"arbres": {"chene": 5, "bouleau": 2, "sapin": 2, "buisson": 2},
	"fleurs": [Color(0.95, 0.92, 0.85), Color(0.95, 0.78, 0.25), Color(0.55, 0.42, 0.85)], "part_fleurs": 0.12,
	"eau": [Color(0.05, 0.27, 0.30), Color(0.20, 0.52, 0.50)], "ecume": Color(0.80, 0.93, 0.90),
	"neige": 0.0, "gel": 0.0, "vent": 1.0,
}

const PAYSAGES := {
	"forest": {},
	"autumn": {
		"soleil": Vector2(-36, -44), "soleil_couleur": Color(1.0, 0.77, 0.48), "soleil_force": 2.7,
		"ambiance": Color(0.36, 0.55, 0.80), "ambiance_force": 0.52,
		"brume": Color(0.85, 0.70, 0.52), "brume_force": 0.003,
		"herbe": [Color(0.98, 0.86, 0.64), Color(1.14, 0.95, 0.66)],
		"brins": [Color(0.34, 0.27, 0.08), Color(0.60, 0.48, 0.16)],
		"plaques": 0.7,
		"feuilles": [Color(0.62, 0.13, 0.05), Color(0.80, 0.42, 0.06), Color(0.86, 0.62, 0.10, 1.0)],
		"arbres": {"chene": 6, "bouleau": 3, "sapin": 1, "buisson": 2}, "part_fleurs": 0.03,
	},
	"ash": {
		"soleil": Vector2(-33, -47), "soleil_couleur": Color(1.0, 0.72, 0.46), "soleil_force": 2.7,
		"ambiance": Color(0.38, 0.52, 0.76), "ambiance_force": 0.52,
		"brume": Color(0.52, 0.46, 0.44), "brume_force": 0.004,
		"couche_herbe": 24, "herbe": [Color(0.86, 0.86, 0.88), Color(1.12, 1.08, 1.04)],
		"brins": [Color(0.20, 0.17, 0.14), Color(0.38, 0.31, 0.22)], "densite": 0.45,
		"terre": Color(0.46, 0.38, 0.34), "plaques": 0.5, "route": Color(0.98, 0.94, 0.90),
		"roche": Color(0.55, 0.53, 0.55), "roche_bas": Color(0.34, 0.32, 0.35),
		"feuilles": [Color(0.30, 0.20, 0.14), Color(0.42, 0.28, 0.16), Color(0.5, 0.2, 0.1, 0.0)],
		"arbres": {"mort": 6, "souche": 2, "rocher": 2}, "part_fleurs": 0.0,
		"eau": [Color(0.05, 0.12, 0.16), Color(0.18, 0.27, 0.32)], "ecume": Color(0.5, 0.55, 0.6), "vent": 0.7,
	},
	"swamp": {
		"soleil": Vector2(-44, -32), "soleil_couleur": Color(1.0, 0.92, 0.62), "soleil_force": 1.95,
		"ambiance": Color(0.36, 0.56, 0.56), "ambiance_force": 0.62,
		"brume": Color(0.50, 0.60, 0.48), "brume_force": 0.007,
		"herbe": [Color(0.62, 0.72, 0.52), Color(0.86, 0.86, 0.56)],
		"brins": [Color(0.16, 0.22, 0.09), Color(0.36, 0.40, 0.16)],
		"terre": Color(0.52, 0.46, 0.38), "plaques": 0.8, "route": Color(0.80, 0.82, 0.70),
		"roche": Color(0.62, 0.66, 0.54), "roche_bas": Color(0.40, 0.43, 0.34),
		"feuilles": [Color(0.13, 0.20, 0.07), Color(0.30, 0.33, 0.10), Color(0.4, 0.36, 0.1, 0.0)],
		"arbres": {"saule": 5, "mort": 3, "buisson": 3}, "part_fleurs": 0.05,
		"eau": [Color(0.05, 0.12, 0.07), Color(0.17, 0.27, 0.14)], "ecume": Color(0.45, 0.52, 0.32), "vent": 0.6,
	},
	"snow": {
		"soleil": Vector2(-32, -46), "soleil_couleur": Color(1.0, 0.85, 0.66), "soleil_force": 2.3,
		"ambiance": Color(0.42, 0.62, 0.90), "ambiance_force": 0.58,
		"brume": Color(0.76, 0.83, 0.92), "brume_force": 0.003,
		"contraste": 1.06, "saturation": 1.04,
		"couche_herbe": 22, "herbe": [Color(0.86, 0.90, 0.96), Color(0.97, 0.98, 1.0)],
		"brins": [Color(0.45, 0.42, 0.30), Color(0.72, 0.68, 0.52)], "densite": 0.3,
		"terre": Color(0.72, 0.68, 0.68), "plaques": 0.0, "route": Color(1.08, 1.09, 1.13),
		"roche": Color(0.80, 0.82, 0.88), "roche_bas": Color(0.56, 0.58, 0.66),
		"feuilles": [Color(0.20, 0.26, 0.14), Color(0.34, 0.36, 0.18), Color(0, 0, 0, 0.0)],
		"sapin": Color(0.09, 0.20, 0.13),
		"arbres": {"sapin": 7, "mort": 2, "rocher": 1}, "part_fleurs": 0.0,
		"eau": [Color(0.30, 0.48, 0.62), Color(0.62, 0.78, 0.88)], "neige": 1.0, "gel": 0.85, "vent": 0.8,
	},
	"coast": {
		"soleil": Vector2(-46, -38), "soleil_couleur": Color(1.0, 0.87, 0.63), "soleil_force": 2.8,
		"ambiance": Color(0.36, 0.60, 0.84), "ambiance_force": 0.48,
		"brume": Color(0.66, 0.82, 0.88), "brume_force": 0.002,
		"herbe": [Color(0.88, 0.94, 0.72), Color(1.06, 1.03, 0.76)],
		"brins": [Color(0.28, 0.34, 0.10), Color(0.58, 0.58, 0.24)],
		"terre": Color(1.25, 1.14, 0.92), "plaques": 0.55, "route": Color(1.08, 1.03, 0.94),
		"roche": Color(1.12, 1.07, 0.98), "roche_bas": Color(0.80, 0.77, 0.72),
		"arbres": {"pin": 5, "buisson": 4, "rocher": 1}, "part_fleurs": 0.12,
		"eau": [Color(0.02, 0.22, 0.29), Color(0.11, 0.46, 0.47)], "vent": 1.6,
	},
	"ruins": {
		"soleil": Vector2(-38, -42), "soleil_couleur": Color(1.0, 0.82, 0.55), "soleil_force": 2.7,
		"ambiance": Color(0.38, 0.57, 0.80), "ambiance_force": 0.50,
		"brume": Color(0.88, 0.80, 0.64), "brume_force": 0.003,
		"herbe": [Color(1.02, 0.95, 0.64), Color(1.20, 1.06, 0.70)],
		"brins": [Color(0.36, 0.33, 0.12), Color(0.64, 0.56, 0.24)],
		"terre": Color(1.12, 1.0, 0.84), "plaques": 0.75, "route": Color(1.06, 1.01, 0.92),
		"roche": Color(1.10, 1.03, 0.92), "roche_bas": Color(0.78, 0.70, 0.60),
		"feuilles": [Color(0.26, 0.32, 0.09), Color(0.48, 0.48, 0.14), Color(0.6, 0.5, 0.15, 0.0)],
		"arbres": {"cypres": 4, "chene": 3, "buisson": 3, "rocher": 1}, "part_fleurs": 0.08,
	},
	"graveyard": {
		"soleil": Vector2(-46, -36), "soleil_couleur": Color(0.66, 0.79, 1.0), "soleil_force": 1.45,
		"contre": Color(0.30, 0.40, 0.75), "contre_force": 0.18,
		"ambiance": Color(0.28, 0.40, 0.64), "ambiance_force": 0.70,
		"brume": Color(0.18, 0.24, 0.36), "brume_force": 0.006,
		"herbe": [Color(0.80, 0.74, 0.74), Color(1.0, 0.88, 0.84)],
		"brins": [Color(0.19, 0.21, 0.14), Color(0.38, 0.39, 0.27)],
		"terre": Color(0.72, 0.62, 0.54), "plaques": 0.6, "route": Color(0.96, 0.92, 0.86),
		"roche": Color(0.78, 0.76, 0.76), "roche_bas": Color(0.48, 0.47, 0.52),
		"feuilles": [Color(0.14, 0.20, 0.12), Color(0.26, 0.30, 0.14), Color(0.3, 0.2, 0.3, 0.0)],
		"arbres": {"mort": 5, "cypres": 3, "buisson": 2}, "part_fleurs": 0.03,
		"eau": [Color(0.03, 0.09, 0.09), Color(0.11, 0.21, 0.21)], "ecume": Color(0.4, 0.5, 0.5), "vent": 0.7,
	},
	"burnt": {
		"soleil": Vector2(-28, -48), "soleil_couleur": Color(1.0, 0.70, 0.44), "soleil_force": 2.7,
		"ambiance": Color(0.38, 0.50, 0.70), "ambiance_force": 0.50,
		"brume": Color(0.58, 0.42, 0.30), "brume_force": 0.005,
		"couche_herbe": 24, "herbe": [Color(0.62, 0.59, 0.56), Color(0.92, 0.87, 0.80)],
		"brins": [Color(0.16, 0.11, 0.07), Color(0.44, 0.30, 0.13)], "densite": 0.6,
		"terre": Color(0.58, 0.45, 0.36), "plaques": 0.7, "route": Color(0.98, 0.92, 0.84),
		"roche": Color(0.58, 0.50, 0.44), "roche_bas": Color(0.34, 0.29, 0.26),
		"feuilles": [Color(0.32, 0.12, 0.05), Color(0.52, 0.24, 0.06), Color(0, 0, 0, 0.0)],
		"arbres": {"mort": 7, "souche": 2, "rocher": 1}, "part_fleurs": 0.0,
		"eau": [Color(0.05, 0.09, 0.10), Color(0.20, 0.22, 0.21)], "ecume": Color(0.5, 0.45, 0.4), "vent": 0.8,
	},
	"citadel": {
		"soleil": Vector2(-36, -40), "soleil_couleur": Color(0.93, 0.87, 1.0), "soleil_force": 1.75,
		"contre": Color(0.80, 0.28, 0.36), "contre_force": 0.35,
		"ambiance": Color(0.32, 0.38, 0.60), "ambiance_force": 0.68,
		"brume": Color(0.19, 0.17, 0.25), "brume_force": 0.006,
		"couche_herbe": 24, "herbe": [Color(0.62, 0.62, 0.69), Color(0.87, 0.86, 0.93)],
		"brins": [Color(0.14, 0.10, 0.16), Color(0.30, 0.24, 0.30)], "densite": 0.35,
		"terre": Color(0.44, 0.36, 0.40), "plaques": 0.4, "route": Color(0.92, 0.90, 0.98),
		"roche": Color(0.44, 0.43, 0.52), "roche_bas": Color(0.25, 0.24, 0.32),
		"feuilles": [Color(0.24, 0.08, 0.16), Color(0.38, 0.14, 0.20), Color(0, 0, 0, 0.0)],
		"arbres": {"mort": 6, "rocher": 3, "cristal": 1}, "part_fleurs": 0.0,
		"eau": [Color(0.05, 0.04, 0.10), Color(0.20, 0.15, 0.30)], "ecume": Color(0.45, 0.36, 0.58), "vent": 0.6,
	},
}

const COULEURS := preload("res://assets/matieres/couleurs.png")
const RELIEFS := preload("res://assets/matieres/reliefs.png")
const BRUITS := preload("res://assets/matieres/bruit.png")
const DALLES := preload("res://assets/matieres/dalles.png")

static var _cache := {}


## Toutes les valeurs d'un paysage.
static func lire(theme: String) -> Dictionary:
	if not _cache.has(theme):
		_cache[theme] = BASE.merged(PAYSAGES.get(theme, {}), true)
	return _cache[theme]


## Règle le ciel, le soleil et les teintes partagées par tous les matériaux.
static func eclairer(theme: String, env: Environment, soleil: DirectionalLight3D, contre: DirectionalLight3D) -> void:
	var p := lire(theme)
	soleil.rotation_degrees = Vector3(p["soleil"].x, p["soleil"].y, 0)
	soleil.light_color = p["soleil_couleur"]
	soleil.light_energy = p["soleil_force"]
	contre.rotation_degrees = Vector3(-35, p["soleil"].y + 150.0, 0)
	contre.light_color = p["contre"]
	contre.light_energy = p["contre_force"]
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = p["ciel"][0]
	ciel.sky_horizon_color = p["ciel"][1]
	ciel.ground_horizon_color = p["ciel"][1]
	ciel.ground_bottom_color = p["ciel"][2]
	env.sky = Sky.new()
	env.sky.sky_material = ciel
	env.ambient_light_color = p["ambiance"]
	env.ambient_light_energy = p["ambiance_force"]
	env.fog_enabled = true
	env.fog_light_color = p["brume"]
	env.fog_density = p["brume_force"]
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_brightness = p["clarte"]
	env.adjustment_contrast = p["contraste"]
	env.adjustment_saturation = p["saturation"]
	var rs := RenderingServer
	rs.global_shader_parameter_set("climat_neige", p["neige"])
	rs.global_shader_parameter_set("climat_vent", p["vent"])
	rs.global_shader_parameter_set("climat_feuilles_a", p["feuilles"][0])
	rs.global_shader_parameter_set("climat_feuilles_b", p["feuilles"][1])
	rs.global_shader_parameter_set("climat_feuilles_c", p["feuilles"][2])
	rs.global_shader_parameter_set("climat_sapin", p["sapin"])
	rs.global_shader_parameter_set("climat_herbe_a", p["brins"][0])
	rs.global_shader_parameter_set("climat_herbe_b", p["brins"][1])


static func _shader(nom: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/matieres/%s.gdshader" % nom)
	return m


## Matériaux du terrain (sol, falaises, eau), réglés pour un paysage et une carte.
static func materiaux_terrain(theme: String, terrain) -> Array:
	var p := lire(theme)
	var zone := Vector4(terrain.ORIGINE.x, terrain.ORIGINE.y, terrain.NX * terrain.PAS, terrain.NZ * terrain.PAS)
	var sol := _shader("sol")
	var falaise := _shader("falaise")
	var eau := _shader("eau")
	for m: ShaderMaterial in [sol, falaise]:
		m.set_shader_parameter("couleurs", COULEURS)
		m.set_shader_parameter("reliefs", RELIEFS)
		m.set_shader_parameter("herbe_a", p["herbe"][0])
		m.set_shader_parameter("herbe_b", p["herbe"][1])
		m.set_shader_parameter("couche_herbe", float(p["couche_herbe"]))
	for m: ShaderMaterial in [sol, falaise, eau]:
		m.set_shader_parameter("bruits", BRUITS)
	for m: ShaderMaterial in [sol, eau]:
		m.set_shader_parameter("controle", terrain.texture)
		m.set_shader_parameter("zone", zone)
	sol.set_shader_parameter("dalles", DALLES)
	for nom in ["couche_terre", "couche_route", "terre", "route", "pavage", "plaques", "neige"]:
		sol.set_shader_parameter(nom, float(p[nom]) if p[nom] is int else p[nom])
	falaise.set_shader_parameter("couche_roche", float(p["couche_roche"]))
	falaise.set_shader_parameter("roche", p["roche"])
	falaise.set_shader_parameter("roche_bas", p["roche_bas"])
	eau.set_shader_parameter("motif", preload("res://assets/textures/eau.png"))
	eau.set_shader_parameter("profonde", p["eau"][0])
	eau.set_shader_parameter("claire", p["eau"][1])
	eau.set_shader_parameter("ecume", p["ecume"])
	eau.set_shader_parameter("gel", p["gel"])
	return [sol, falaise, eau]
