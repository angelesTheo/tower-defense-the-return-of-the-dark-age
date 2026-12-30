## Végétation du niveau : herbe et fleurs des champs, arbres de la forêt autour du plateau.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Paysages := preload("res://scripts/decor/paysages.gd")
const Qualite := preload("res://scripts/qualite.gd")

## Modèles de chaque essence (assets/models/nature), échelle mini et maxi.
const ESSENCES := {
	"chene": [["chene_1", "chene_2", "chene_3"], 0.72, 1.0],
	"bouleau": [["bouleau_1", "bouleau_2"], 0.72, 1.0],
	"sapin": [["sapin_1", "sapin_2", "sapin_3"], 0.62, 0.95],
	"mort": [["mort_1", "mort_2", "mort_3"], 0.7, 1.05],
	"saule": [["saule_1", "saule_2"], 0.8, 1.05],
	"cypres": [["cypres_1", "cypres_2"], 0.7, 1.0],
	"pin": [["pin_1", "pin_2"], 0.75, 1.0],
	"pommier": [["pommier_1"], 0.8, 0.95],
	"fleuri": [["fleuri_1"], 0.8, 0.95],
	"buisson": [["buisson_1", "buisson_2", "buisson_3"], 0.8, 1.25],
	"broussaille": [["buisson_1", "buisson_2"], 0.8, 1.25],
	"rocher": [["rocher_1", "rocher_2", "rocher_3"], 0.8, 1.3],
	"souche": [["souche_1", "tronc_1"], 0.9, 1.2],
	"cristal": [["cristal_1", "cristal_2"], 0.7, 1.1],
}

## Petites choses posées sur les cases libres.
const DETAILS := [["cailloux_1", 0.8, 1.2], ["cailloux_2", 0.7, 1.0], ["buisson_1", 0.5, 0.7],
	["buisson_2", 0.45, 0.65], ["champignons_1", 0.9, 1.2], ["cailloux_1", 0.8, 1.2]]

static var _touffes := {}


## Tire une essence selon les parts du paysage.
static func essence(theme: String, rng: RandomNumberGenerator, sans := []) -> String:
	var parts: Dictionary = Paysages.lire(theme)["arbres"]
	var total := 0
	for k in parts:
		total += 0 if sans.has(k) else int(parts[k])
	var tir := rng.randi() % maxi(1, total)
	for k in parts:
		if sans.has(k):
			continue
		tir -= int(parts[k])
		if tir < 0:
			return buisson(theme) if k == "buisson" else k
	return buisson(theme)


## Buissons du paysage : jamais en fleurs sur la cendre ni sous la neige.
static func buisson(theme: String) -> String:
	return "buisson" if float(Paysages.lire(theme)["part_fleurs"]) > 0.0 else "broussaille"


## Plante un arbre de cette essence. Renvoie le nœud.
static func planter(parent: Node3D, nom: String, pos: Vector3, rng: RandomNumberGenerator, facteur := 1.0) -> Node3D:
	var e: Array = ESSENCES[nom]
	var modele: String = e[0][rng.randi() % e[0].size()]
	return Models.spawn(parent, "nature/" + modele, pos, rng.randf() * TAU, rng.randf_range(e[1], e[2]) * facteur)


# --- Herbe -------------------------------------------------------------------


## Une touffe : quelques brins pointus en éventail (fleurs : une corolle au bout de la tige).
static func _touffe(fleur: Color) -> ArrayMesh:
	if _touffes.has(fleur):
		return _touffes[fleur]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 3 if fleur.a > 0.0 else 6
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(a), 0, sin(a))
		var cote := Vector3(-sin(a), 0, cos(a)) * 0.012
		var pied := dir * rng.randf_range(0.0, 0.05)
		var h := rng.randf_range(0.07, 0.13)
		var bout := pied + dir * h * rng.randf_range(0.25, 0.7) + Vector3(0, h, 0)
		var normale := (dir * 0.4 + Vector3.UP).normalized()
		for s in [[pied - cote, 0.0], [pied + cote, 0.0], [bout, 1.0]]:
			st.set_normal(normale)
			st.set_color(Color(0, 0, 0, s[1]))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(s[0])
	if fleur.a > 0.0:
		for k in 2:
			var c := Vector3(0.03 - 0.07 * k, 0.12 + 0.02 * k, 0.02 * k)
			for q in 5:
				var a := TAU * q / 5.0
				for v in [Vector3.ZERO, Vector3(cos(a - 0.5), 0.35, sin(a - 0.5)), Vector3(cos(a + 0.5), 0.35, sin(a + 0.5))]:
					st.set_normal(Vector3.UP)
					st.set_color(Color(fleur.r, fleur.g, fleur.b, 0.9))
					st.set_uv2(Vector2(1, 0))
					st.add_vertex(c + v * 0.026)
	_touffes[fleur] = st.commit()
	return _touffes[fleur]


## Sème l'herbe sur tout le terrain. Renvoie {case: [[multimesh, numéro], …]} pour pouvoir la
## faucher là où le joueur construit.
static func semer(main, parent: Node3D, terrain, theme: String, part: float) -> Dictionary:
	var p := Paysages.lire(theme)
	var par_case := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = main.level["seed"] + 77
	var bruit := FastNoiseLite.new()
	bruit.seed = main.level["seed"]
	bruit.frequency = 0.35
	var lots := [[]]
	for f in p["fleurs"]:
		lots.append([])
	var pas := 0.2 / sqrt(maxf(0.05, float(p["densite"]) * part))
	var z := -4.6
	while z < 13.0:
		var x := -5.6
		while x < 21.0:
			var q := Vector2(x + rng.randf_range(-0.5, 0.5) * pas, z + rng.randf_range(-0.5, 0.5) * pas)
			x += pas
			var c: Color = terrain.controle.get_pixelv(((q - terrain.ORIGINE) * terrain.FIN).floor())
			var b := bruit.get_noise_2dv(q)
			# Pas d'herbe sur la route, la terre battue ou l'eau ; des plaques plus ou moins fournies.
			if c.r * 1.5 < 0.62 + b * 0.12 or c.g > 0.35 or c.b * 1.5 < 0.06 \
					or terrain.est_eau(q.x, q.y) or terrain.est_trou(q.x, q.y):
				continue
			if rng.randf() > 0.55 + b * 0.9:
				continue
			var lot := 0
			if rng.randf() < float(p["part_fleurs"]) * (0.4 + maxf(0.0, b) * 2.5):
				lot = 1 + rng.randi() % (lots.size() - 1)
			var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.35)),
					Vector3(q.x, terrain.hauteur(q.x, q.y), q.y))
			lots[lot].append(t)
		z += pas
	for i in lots.size():
		if lots[i].is_empty():
			continue
		_melanger(lots[i], rng)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _touffe(Color(0, 0, 0, 0) if i == 0 else p["fleurs"][i - 1])
		mm.instance_count = lots[i].size()
		for k in lots[i].size():
			mm.set_instance_transform(k, lots[i][k])
			var o: Vector3 = lots[i][k].origin
			par_case.get_or_add(Vector2i(floori(o.x), floori(o.z)), []).append([mm, k])
		Qualite.eclaircir(mm)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.add_to_group("herbe")
		mmi.material_override = _materiau_herbe()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)
	return par_case


## Mélange les touffes, pour pouvoir n'en montrer qu'une partie (voir qualite.gd).
static func _melanger(lot: Array, rng: RandomNumberGenerator) -> void:
	for i in range(lot.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Transform3D = lot[i]
		lot[i] = lot[j]
		lot[j] = t


static func _materiau_herbe() -> ShaderMaterial:
	if not _touffes.has("materiau"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/matieres/herbe.gdshader")
		_touffes["materiau"] = m
	return _touffes["materiau"]


## Fauche l'herbe d'une case (une tour vient d'y être construite).
static func faucher(par_case: Dictionary, t: Vector2i) -> void:
	for brin in par_case.get(t, []):
		brin[0].set_instance_transform(brin[1], Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -5, 0)))
	par_case.erase(t)
