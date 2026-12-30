## Scènes toutes faites du décor : hameau, moulin, champs, abbaye, camps de guerre…
## Chacune raconte un bout de l'histoire du niveau (voir levels.gd, "decor"). Leur taille en
## cases est fixée par MapBuilder.FOOT : le décor ne change jamais les cases où l'on construit.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Vegetation := preload("res://scripts/decor/vegetation.gd")

const MAISONS := ["chaumiere", "cabane", "longere", "maison_haute", "grange"]
const TOMBES := ["tombe_1", "tombe_2", "tombe_4", "tombe_3"]

var main
var world: Node3D
var o := Vector2i.ZERO
var rng: RandomNumberGenerator


## Bâtit la scène "kind" dont "o" est la case en haut à gauche.
static func batir(main, world: Node3D, kind: String, o: Vector2i, rng: RandomNumberGenerator) -> void:
	var s := new()
	s.main = main
	s.world = world
	s.o = o
	s.rng = rng
	s.call("_" + kind)


## Position dans la scène, en cases depuis son coin haut-gauche.
func _at(fx: float, fz: float, y := 0.0) -> Vector3:
	return Vector3(o.x + fx, 0.2 + y, o.y + fz)


## Pose un modèle de assets/models/decor ; "foule" : rayon de terre battue tout autour.
func _pose(nom: String, fx: float, fz: float, rot := 0.0, taille := 1.0, foule := 0.0) -> Node3D:
	if foule > 0.0:
		_fouler(fx, fz, foule)
	return Models.spawn(world, "decor/" + nom, _at(fx, fz), rot, taille)


func _nature(nom: String, fx: float, fz: float, taille := 1.0) -> Node3D:
	return Models.spawn(world, "nature/" + nom, _at(fx, fz), rng.randf() * TAU, taille)


func _fouler(fx: float, fz: float, rayon: float, force := 0.85) -> void:
	main.trodden.append([Vector2(o.x + fx, o.y + fz), rayon, force])


## Quelqu'un qui vit là. "cap" en degrés : 0 = face à la caméra, 90 = vers la droite.
func _gens(modele: String, fx: float, fz: float, cap: float, geste: String, y := 0.0) -> void:
	main.add_figurant(modele, _at(fx, fz, y), deg_to_rad(cap), geste)


func _feu(fx: float, fz: float) -> void:
	_fouler(fx, fz, 0.45)
	main.add_ambient("fire", _at(fx, fz))


## Mare, à creuser dans le terrain une fois le décor en place.
func _mare(fx: float, fz: float, rx: float, rz: float) -> void:
	main.ponds.append(["ovale", Vector2(o.x + fx, o.y + fz), rx, rz])


# -- Campagne ------------------------------------------------------------------


func _mill() -> void:
	_pose("moulin", 1.0, 0.85, 0.0, 1.0, 0.95)
	# Ailes du moulin, qui tournent face à la caméra.
	var ailes := Models.spawn(world, "decor/moulin_ailes", _at(1.0, 1.25, 1.10))
	main.add_spinner(ailes, Vector3(0, 0, 1), 0.8)
	_pose("charrette", 1.6, 1.62, 0.25, 0.9, 0.5)
	_pose("meules", 0.32, 1.45, rng.randf() * TAU, 0.8)
	_pose("cloture", 0.5, 1.93)
	_gens("paysan", 1.28, 1.52, 80, "porte" if o.x % 2 else "bras_croises")


func _village() -> void:
	var choix := MAISONS.duplicate()
	for i in 3:
		var k := rng.randi_range(i, choix.size() - 1)
		var m: String = choix[k]
		choix[k] = choix[i]
		choix[i] = m
	_pose(choix[0], 0.55, 0.52, rng.randf_range(-0.12, 0.12), 0.92, 0.75)
	_pose(choix[1], 1.62, 0.46, rng.randf_range(-0.12, 0.12), 0.92, 0.75)
	_pose(choix[2], 2.48, 1.32, -0.55, 0.92, 0.75)
	_pose("etal_fruits", 0.5, 1.42, 0.1, 0.85, 0.4)
	_feu(1.42, 1.32)
	_fouler(1.0, 1.1, 0.8)
	_pose("banc", 1.42, 1.72, 0.1)
	_pose("puits", 2.55, 0.42, 0.0, 0.95, 0.35)
	for k in 2:
		_pose("cloture", 0.5 + k, 1.95)
	_nature("pommier_1", 2.06, 0.62, 0.55)
	_gens("paysan", 1.36, 1.68, 178, "assis_parle")
	_gens("servant", 1.80, 1.42, -80, "parle")
	_gens("marchand", 0.52, 1.24, 0, "bras_croises")
	_gens("paysanne", 0.72, 1.66, 195, "parle")


func _field() -> void:
	_pose("champ_ble" if (o.x + o.y) % 2 == 0 else "champ_choux", 1.0, 0.92, 0.0, 1.0, 1.05)
	_gens("paysan", rng.randf_range(0.35, 0.8), rng.randf_range(0.9, 1.5), rng.randf_range(-60, 60), "moisson")
	_gens("paysanne", rng.randf_range(1.2, 1.7), rng.randf_range(0.5, 1.2), rng.randf_range(-60, 60),
			"arrose" if rng.randf() < 0.5 else "moisson")
	for k in 2:
		_pose("cloture", 0.5 + k, 1.95)


func _orchard() -> void:
	for i in 3:
		for j in 2:
			Models.spawn(world, "nature/pommier_1", _at(0.5 + i, 0.5 + j), rng.randf() * TAU, rng.randf_range(0.72, 0.85))
	_pose("moutons", 1.05, 1.0, rng.randf() * TAU, 0.95)
	_pose("caisses", 2.05, 0.95, 0.4, 0.8)
	_gens("paysanne", 2.02, 1.2, 150, "moisson")
	_gens("moine", 0.62, 1.12, 70, "bras_croises")


func _woodcutters() -> void:
	_pose("tente", 0.5, 0.5, 0.35, 0.95, 0.55)
	_feu(0.72, 1.45)
	_pose("banc", 0.72, 1.85, 0.15)
	_pose("tas_bois", 1.45, 0.5, 0.0, 1.0, 0.5)
	_nature("souche_1", 1.6, 1.35)
	_nature("tronc_1", 1.3, 1.75, 0.8)
	_gens("bucheron", 1.34, 1.42, 75, "hache")
	_gens("servant", 0.72, 1.80, 180, "assis")


func _range() -> void:
	_pose("cible", 0.55, 0.32, 0.12, 1.0, 0.3)
	_pose("cible", 1.45, 0.32, -0.12, 1.0, 0.3)
	_fouler(1.0, 0.75, 0.45)
	_gens("archer", 0.72, 0.86, 195, "arc_tir")
	_gens("archer", 1.32, 0.88, 170, "arc_tir")
	_pose("ratelier", 0.3, 0.8, 0.5, 0.75)
	_pose("fanion_royaume", 1.86, 0.62, 0.0, 0.9)


func _watch() -> void:
	_pose("tour_guet", 0.5, 0.45, 0.0, 0.95, 0.5)
	_gens("archer", 0.5, 0.52, rng.randf_range(-50, 50), "arc_repos", 0.69)


func _rocks() -> void:
	_nature("rocher_1", 0.5, 0.45)
	_nature("rocher_2", 1.45, 0.42, 0.95)
	_nature("rocher_3", 1.0, 0.75, 0.9)
	if main.is_barren():
		_nature("cristal_2", 1.62, 0.8, 0.8)
	else:
		Vegetation.planter(world, Vegetation.essence(main.level["theme"], rng, ["buisson"]), _at(0.15, 0.25), rng, 0.8)


func _grove() -> void:
	for i in 2:
		for j in 2:
			var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			var essence := Vegetation.essence(main.level["theme"], rng, ["buisson"])
			Vegetation.planter(world, essence, _at(0.5 + i, 0.5 + j) + off, rng, 0.9)
			if rng.randf() < 0.6:
				Vegetation.planter(world, Vegetation.buisson(main.level["theme"]), _at(0.2 + i, 0.8 + j), rng, 0.7)


## Cercle de pierres levées autour d'un cristal.
func _stones() -> void:
	_pose("cercle_pierres", 1.5, 1.5, 0.0, 1.0, 1.5)


# -- Édifices --------------------------------------------------------------------


func _abbey() -> void:
	_pose("abbaye", 1.0, 1.0, 0.0, 1.0, 1.1)
	_gens("moine", 1.22, 1.52, 20, "bras_croises")
	_gens("moine", 1.52, 1.62, -70, "parle")


## Cimetière : rangées de pierres tombales, croix et arbre mort.
func _graves() -> void:
	for i in 4:
		for j in 2:
			_pose(TOMBES[(i + j * 3) % 4], 0.42 + i * 0.66 + rng.randf_range(-0.05, 0.05), 0.42 + j * 0.78,
					rng.randf_range(-0.12, 0.12), 1.0, 0.28)
	Models.spawn(world, "nature/mort_2", _at(2.72, 0.4), rng.randf() * TAU, 0.8)
	for k in 3:
		_pose("barriere", 0.5 + k, 1.93)
	_gens("moine", 1.4, 1.62, 190, "bras_croises")


func _crystals() -> void:
	_nature("cristal_1", 0.7, 0.7, 1.3)
	_nature("cristal_1", 1.45, 1.3)
	for k in 4:
		_nature("cristal_2", 0.3 + k * 0.45, 1.6 - (k % 2) * 1.1, 0.8)
	_nature("rocher_3", 1.5, 0.4, 0.8)


## Foire : pavillons, étendards et étals.
func _fair() -> void:
	_pose("pavillon", 0.55, 0.55, 0.0, 1.0, 0.6)
	_pose("pavillon_rouge", 1.55, 0.5, 0.3, 0.92, 0.6)
	_pose("etal_etoffes", 2.5, 0.5, -0.1, 0.95, 0.45)
	_pose("etal_fruits", 2.5, 1.4, -0.35, 0.95, 0.45)
	_pose("etendard_royaume", 1.05, 1.3)
	_pose("tonneaux", 0.4, 1.5, 0.5)
	_feu(1.7, 1.45)
	_fouler(1.4, 1.2, 1.0, 0.7)
	_pose("banc", 1.7, 1.83, 0.1)
	_gens("marchand", 2.5, 0.80, 0, "parle")
	_gens("paysanne", 2.2, 1.02, 140, "bras_croises")
	_gens("paysan", 1.36, 1.28, 60, "danse")
	_gens("paysanne", 2.02, 1.34, -60, "danse")
	_gens("servant", 1.64, 1.78, 178, "assis_parle")
	_gens("garde", 0.86, 1.05, 10, "garde")


func _ruins() -> void:
	_pose("ruines", 1.5, 1.0, 0.0, 1.0, 1.2)
	Vegetation.planter(world, Vegetation.buisson(main.level["theme"]), _at(1.1, 0.75), rng, 0.6)
	Vegetation.planter(world, Vegetation.buisson(main.level["theme"]), _at(2.2, 1.6), rng, 0.6)


## Forge des Ombres : grande cheminée fumante, foyer et enclume.
func _forge() -> void:
	_pose("forge_ombres", 1.0, 1.0, 0.0, 1.0, 1.1)
	_gens("servant", 1.42, 1.72, 200, "travaille")
	main.add_ambient("glow", _at(0.6, 1.15, 0.2))
	main.add_ambient("smoke", _at(0.6, 0.62, 1.4))


## Portes d'Obsidienne : deux flèches noires et un voile de lumière.
func _obsidian() -> void:
	_pose("porte_obsidienne", 1.0, 1.0, 0.0, 1.0, 1.1)


func _lighthouse() -> void:
	_pose("phare", 0.5, 0.5, 0.0, 1.0, 0.55)
	_gens("servant", 0.82, 0.88, 30, "repos")
	main.add_ambient("glow", _at(0.5, 0.5, 1.4))


func _columns() -> void:
	_pose("colonnade", 1.5, 1.0, 0.0, 1.0, 1.0)
	Vegetation.planter(world, Vegetation.buisson(main.level["theme"]), _at(0.35, 1.5), rng, 0.6)


## Statue d'un ancien roi sur son socle.
func _statue() -> void:
	_pose("statue", 0.5, 0.5, 0.0, 1.0, 0.5)
	_gens("moine", 0.5, 0.90, 180, "travaille")


## Mausolée : petite chapelle funéraire entourée de tombes.
func _mausoleum() -> void:
	_pose("mausolee", 1.0, 0.62, 0.0, 1.0, 0.8)
	for k in 3:
		_pose(TOMBES[k], 0.35 + k * 0.65, 1.55, rng.randf_range(-0.12, 0.12), 0.95, 0.25)
	Models.spawn(world, "nature/mort_1", _at(0.2, 0.3), rng.randf() * TAU, 0.7)


# -- Eau ---------------------------------------------------------------------------


func _pond() -> void:
	_mare(1.0, 0.5, 0.74, 0.42)
	_nature("rocher_3", 1.72, 0.22, 0.7)
	_nature("roseaux_1", 0.3, 0.72, 0.9)
	_nature("roseaux_2", 1.55, 0.86, 0.8)


## Village sur pilotis : deux huttes au-dessus d'une mare, et une passerelle.
func _stilts() -> void:
	_mare(1.5, 1.0, 1.35, 0.8)
	_pose("maison_pilotis", 0.62, 0.72)
	_pose("maison_pilotis", 2.36, 0.86, 0.12)
	_pose("passerelle", 0.95, 1.02, 0.0, 0.9).position.y += 0.08
	_nature("roseaux_1", 0.3, 1.6)
	_nature("roseaux_2", 1.35, 0.3)
	_nature("roseaux_1", 2.7, 1.7)
	_gens("paysan", 0.95, 1.02, 80, "porte", 0.12)


func _reeds() -> void:
	_mare(1.0, 0.5, 0.72, 0.38)
	for k in 4:
		_nature("roseaux_%d" % (1 + k % 2), 0.3 + k * 0.48, 0.25 + (k % 2) * 0.5, 0.95)


## Bois mort : arbre nu, souches, troncs couchés et champignons.
func _deadwood() -> void:
	Models.spawn(world, "nature/mort_2", _at(0.5, 0.5), rng.randf() * TAU, 0.95)
	Models.spawn(world, "nature/tronc_1", _at(1.35, 0.7), 0.6, 1.1)
	Models.spawn(world, "nature/tronc_1", _at(0.9, 1.5), -0.3)
	_nature("souche_1", 1.6, 1.45, 1.1)
	_nature("rocher_3", 0.35, 1.4, 0.7)
	_nature("champignons_1", 1.05, 1.12, 1.2)
	_nature("champignons_1", 1.75, 1.1)


## Voilier amarré à un ponton, dans une anse.
func _boat() -> void:
	_mare(1.6, 1.0, 1.35, 0.85)
	_pose("ponton", 0.1, 1.0).position.y -= 0.02
	_pose("voilier", 1.95, 0.8, 0.15).position.y -= 0.13
	_pose("barque", 1.35, 1.5, 2.9, 0.85).position.y -= 0.13
	_pose("tonneaux", 0.3, 0.45, 0.6)
	_pose("caisses", 0.28, 1.6, 0.2, 0.9)
	_nature("rocher_3", 2.8, 0.4, 0.7)
	_gens("servant", 0.95, 1.0, 60, "bras_croises", 0.02)


# -- Guerre --------------------------------------------------------------------------


## Machines de siège des Ténèbres, à l'arrêt.
func _siege() -> void:
	_pose("belier", 0.62, 0.55, 0.25, 0.9, 0.6)
	_pose("catapulte", 1.6, 0.5, -0.3, 1.05, 0.5)
	_pose("trebuchet", 2.45, 1.2, 0.2, 1.05, 0.55)
	_pose("tente_sombre", 0.95, 1.5, 0.6, 0.9, 0.5)
	_pose("etendard_tenebres", 2.72, 0.35)
	_pose("munitions", 0.3, 1.45, 0.0, 0.75)
	_feu(1.75, 1.5)


## Campement ami : deux tentes, un feu et des rondins pour s'asseoir.
func _camp() -> void:
	_pose("tente", 0.5, 0.5, 0.35, 0.95, 0.55)
	_pose("tente_bleue", 1.5, 0.48, -0.3, 0.95, 0.55)
	_feu(1.0, 1.3)
	for a in 3:
		var ang := 0.4 + a * TAU / 3.0
		_pose("banc", 1.0 + cos(ang) * 0.42, 1.3 + sin(ang) * 0.36, PI / 2.0 - ang, 0.9)
	_pose("fanion_royaume", 1.85, 1.55)
	_pose("caisses", 0.28, 1.55, 0.3, 0.85)
	var assis := [["servant", "assis_parle"], ["paysan", "assis"], ["servant", "assis"]]
	for a in 3:
		var ang := 0.4 + a * TAU / 3.0
		_gens(assis[a][0], 1.0 + cos(ang) * 0.42, 1.3 + sin(ang) * 0.36, rad_to_deg(-PI / 2.0 - ang), assis[a][1])
	_gens("garde", 1.66, 1.12, 25, "garde")


## Camp de guerre des Ténèbres : tentes, étendards, râteliers et feux.
func _warcamp() -> void:
	_pose("tente_sombre", 0.5, 0.52, 0.2, 0.95, 0.55)
	_pose("pavillon_sombre", 1.5, 0.5, 0.0, 1.0, 0.6)
	_pose("tente_sombre", 2.5, 0.52, -0.2, 0.95, 0.55)
	_pose("etendard_tenebres", 1.0, 1.25)
	_pose("etendard_tenebres", 2.75, 1.5)
	_pose("ratelier", 1.95, 1.4, 0.0, 0.95)
	_pose("camp_armes", 1.3, 1.65, 0.1, 0.8)
	_feu(0.45, 1.5)
	_fouler(1.6, 1.3, 1.1, 0.7)


## Machines de siège brisées, encore fumantes.
func _wreck() -> void:
	_pose("epave_catapulte", 0.55, 0.55, 0.5, 1.0, 0.6)
	_pose("epave_belier", 1.65, 1.35, -0.3, 0.95, 0.7)
	_pose("epave_tour", 2.35, 0.5, 0.2, 0.9, 0.7)
	_nature("rocher_3", 1.35, 0.4, 0.6)
	_nature("cailloux_1", 0.5, 1.5, 1.2)
	main.add_ambient("smoke", _at(2.3, 0.5, 0.35))
	main.add_ambient("smoke", _at(0.6, 0.6, 0.2))
