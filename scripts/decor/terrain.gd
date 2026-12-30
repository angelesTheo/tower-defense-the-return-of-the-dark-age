## Relief du niveau : plateau de jeu plat, falaises en gradins tout autour, berges des rivières
## et des lacs, et la carte qui dit au sol où peindre l'herbe, la terre et les dalles.
##
## Le terrain est découpé en petits carrés de 25 cm. Le plateau (là où l'on joue) reste
## toujours plat : le relief n'est qu'un décor et ne change rien aux règles.
extends RefCounted

const Levels := preload("res://scripts/levels.gd")

## Côté d'un carré de terrain, hauteur d'une marche, hauteur du sol du plateau.
const PAS := 0.25
const MARCHE := 0.5
const SOL := 0.2

## Rectangle couvert (mètres) et nombre de carrés.
const ORIGINE := Vector2(-7.0, -6.0)
const NX := 136
const NZ := 80

const EAU := 0.075
const FOND := -0.2

## Finesse de la carte de contrôle (pixels par mètre) et portée de ses distances (mètres).
const FIN := 8
const PORTEE := 1.5

var niveaux := PackedInt32Array()
var eau := PackedByteArray()

## Carrés sans herbe ni terre : le joueur y a posé un sol du catalogue, avec son propre relief.
var trou := PackedByteArray()
var courants := {}
var controle: Image
var texture: ImageTexture

var _bruit := FastNoiseLite.new()
var _couloirs: Array = []
var _camp: Array = []
var _sauvage := true


## Prépare le relief d'un niveau. "formes_eau" : voir _creuser. "dehors" : cases hors du plateau
## déjà occupées ({case: "road", "river" ou "camp"}). "sols" : cases dont le joueur a choisi le sol.
func preparer(main, dehors: Dictionary, formes_eau: Array, sauvage: bool, sols := {}) -> void:
	_sauvage = sauvage
	_bruit.seed = main.level["seed"]
	_bruit.frequency = 0.23
	_bruit.fractal_octaves = 2
	for lane in main.level["lanes"]:
		var d: Vector2i = main.entry_dir(lane[0])
		_couloirs.append([Vector2(lane[0]) + Vector2(0.5, 0.5), Vector2(d)])
	for river in main.level["rivers"]:
		var tuiles: Array = Levels.polyline_tiles(river)
		_couloirs.append([Vector2(tuiles[0]) + Vector2(0.5, 0.5), Vector2(tuiles[0] - tuiles[1])])
		var n := tuiles.size()
		_couloirs.append([Vector2(tuiles[n - 1]) + Vector2(0.5, 0.5), Vector2(tuiles[n - 1] - tuiles[n - 2])])
	for t in dehors:
		if dehors[t] == "camp":
			_camp.append(Rect2(Vector2(t), Vector2.ONE).grow(0.3))
	niveaux.resize(NX * NZ)
	eau.resize(NX * NZ)
	trou.resize(NX * NZ)
	for t: Vector2i in sols:
		var coin := Vector2i(((Vector2(t) - ORIGINE) / PAS).round())
		for k in 16:
			trou[(coin.y + (k >> 2)) * NX + coin.x + (k & 3)] = 1
	if sauvage:
		_relever()
	_creuser(formes_eau)
	_peindre_controle(main)


## Hauteur du sol à cet endroit (mètres).
func hauteur(x: float, z: float) -> float:
	return SOL + MARCHE * niveau(x, z)


func niveau(x: float, z: float) -> int:
	var cx := clampi(int((x - ORIGINE.x) / PAS), 0, NX - 1)
	var cz := clampi(int((z - ORIGINE.y) / PAS), 0, NZ - 1)
	return niveaux[cz * NX + cx]


func est_eau(x: float, z: float) -> bool:
	var cx := clampi(int((x - ORIGINE.x) / PAS), 0, NX - 1)
	var cz := clampi(int((z - ORIGINE.y) / PAS), 0, NZ - 1)
	return eau[cz * NX + cx] == 1


## Vrai si le joueur a choisi le sol de cet endroit.
func est_trou(x: float, z: float) -> bool:
	var cx := clampi(int((x - ORIGINE.x) / PAS), 0, NX - 1)
	var cz := clampi(int((z - ORIGINE.y) / PAS), 0, NZ - 1)
	return trou[cz * NX + cx] == 1


## Vrai si le sol est au même niveau tout autour (on n'y plante pas un arbre à cheval sur une falaise).
func est_plat(x: float, z: float, rayon: float) -> bool:
	var n := niveau(x, z)
	for d: Vector2 in [Vector2(rayon, 0), Vector2(-rayon, 0), Vector2(0, rayon), Vector2(0, -rayon)]:
		if niveau(x + d.x, z + d.y) != n or est_eau(x + d.x, z + d.y):
			return false
	return not est_eau(x, z)


# --- Relief ------------------------------------------------------------------

## Gradins : de plus en plus hauts vers le fond et les côtés, en contrebas au premier plan.
func _relever() -> void:
	for bz in int(NZ / 2.0):
		for bx in int(NX / 2.0):
			var x := ORIGINE.x + (bx + 0.5) * PAS * 2.0
			var z := ORIGINE.y + (bz + 0.5) * PAS * 2.0
			var n := _gradin(x, z)
			for k in 4:
				niveaux[(bz * 2 + (k >> 1)) * NX + bx * 2 + (k & 1)] = n


func _gradin(x: float, z: float) -> int:
	if x > -0.5 and x < 16.5 and z > -0.5 and z < 11.5:
		return 0
	for r: Rect2 in _camp:
		if r.has_point(Vector2(x, z)):
			return 0
	var b := _bruit.get_noise_2d(x, z) * 1.5
	var h := 0.0
	if z > 11.0:
		h = -(z - 11.4) / 0.9 + b * 0.6
		h = clampf(h, -2.0, 0.0) if z > 12.0 else clampf(h, -1.0, 0.0)
		h = minf(0.0, ceilf(h - 0.35))
	else:
		h = maxf((-z - 0.1) / 0.85, maxf((-x - 0.35) / 1.3, (x - 16.3) / 1.3)) + b
		# Les côtés restent bas vers le premier plan, pour ne rien masquer.
		if z > 0.0:
			h = minf(h, lerpf(3.0, 0.4, clampf(z / 11.0, 0.0, 1.0)))
		h = clampf(floorf(h), 0.0, 4.0)
	var n := int(h)
	for c in _couloirs:
		n = _degager(n, Vector2(x, z), c[0], c[1])
	return n


## Garde le passage des routes et des rivières au niveau du plateau, avec des bords en gradins.
func _degager(n: int, p: Vector2, depart: Vector2, sens: Vector2) -> int:
	var v := p - depart
	if v.dot(sens) < -0.5:
		return n
	var d := absf(v.dot(Vector2(-sens.y, sens.x)))
	var libre := 0.75
	# Route qui arrive de côté : rien de haut devant elle, elle doit rester visible.
	if sens.x != 0.0 and v.y > 0.0:
		libre = 1.75
	var k := int(maxf(0.0, ceilf((d - libre) / 0.5)))
	return clampi(n, -k, k)


# --- Eau -----------------------------------------------------------------------

## Creuse les étendues d'eau. Chaque forme : ["ligne", points, demi-largeur] pour une rivière ou
## ["ovale", centre, rayon x, rayon z] pour un lac ou une mare.
func _creuser(formes: Array) -> void:
	for f in formes:
		if f[0] == "ligne":
			_creuser_ligne(f[1], f[2])
		else:
			_creuser_ovale(f[1], f[2], f[3])


func _creuser_ligne(points: Array, demi: float) -> void:
	for k in points.size() - 1:
		var a: Vector2 = points[k]
		var b: Vector2 = points[k + 1]
		var sens := (b - a).normalized()
		var r := Rect2(a, Vector2.ZERO).expand(b).grow(demi + 0.3)
		for c in _carres(r):
			var p := _centre(c)
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			# Bords en marches d'escalier, un peu irréguliers.
			if p.distance_to(q) < demi + _bruit.get_noise_2d(p.x * 5.0, p.y * 5.0) * 0.13:
				_mouiller(c, sens)


func _creuser_ovale(centre: Vector2, rx: float, rz: float) -> void:
	for c in _carres(Rect2(centre - Vector2(rx, rz), Vector2(rx, rz) * 2.0)):
		var p := _centre(c) - centre
		var d := sqrt(pow(p.x / rx, 2.0) + pow(p.y / rz, 2.0))
		if d < 0.97 + _bruit.get_noise_2d((p.x + centre.x) * 4.0, p.y * 4.0) * 0.18:
			_mouiller(c, Vector2.ZERO)


func _mouiller(c: Vector2i, sens: Vector2) -> void:
	var i := c.y * NX + c.x
	eau[i] = 1
	niveaux[i] = 0
	courants[i] = sens


func _carres(r: Rect2) -> Array:
	var out := []
	var a := ((r.position - ORIGINE) / PAS).floor()
	var b := ((r.end - ORIGINE) / PAS).ceil()
	for cz in range(maxi(0, int(a.y)), mini(NZ, int(b.y))):
		for cx in range(maxi(0, int(a.x)), mini(NX, int(b.x))):
			out.append(Vector2i(cx, cz))
	return out


func _centre(c: Vector2i) -> Vector2:
	return ORIGINE + (Vector2(c) + Vector2(0.5, 0.5)) * PAS


# --- Carte de contrôle du sol ----------------------------------------------------

## r = distance à la route, g = terre battue, b = distance à l'eau, a = distance à la berge (dans l'eau).
func _peindre_controle(main) -> void:
	var w := int(NX * PAS * FIN)
	var h := int(NZ * PAS * FIN)
	var data := PackedByteArray()
	data.resize(w * h * 4)
	for i in w * h:
		data[i * 4] = 255
		data[i * 4 + 2] = 255
	_distance_routes(main, data, w, h)
	_distance_eau(data, w)
	controle = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, data)
	texture = ImageTexture.create_from_image(controle)


func _distance_routes(main, data: PackedByteArray, w: int, h: int) -> void:
	var traits := []
	for t: Vector2i in main.path_links:
		for u: Vector2i in main.path_links[t]:
			if u.x > t.x or u.y > t.y:
				traits.append([Vector2(t) + Vector2(0.5, 0.5), Vector2(u) + Vector2(0.5, 0.5)])
	for lane in main.level["lanes"]:
		var a := Vector2(lane[0]) + Vector2(0.5, 0.5)
		traits.append([a, a + Vector2(main.entry_dir(lane[0])) * 14.0])
	for s in traits:
		var a: Vector2 = (s[0] - ORIGINE) * FIN
		var b: Vector2 = (s[1] - ORIGINE) * FIN
		var r := Rect2(a, Vector2.ZERO).expand(b).grow(PORTEE * FIN)
		var lo := a.min(b)
		var hi := a.max(b)
		for y in range(maxi(0, int(r.position.y)), mini(h, int(r.end.y))):
			var dy := maxf(0.0, maxf(lo.y - y - 0.5, y + 0.5 - hi.y))
			for x in range(maxi(0, int(r.position.x)), mini(w, int(r.end.x))):
				var dx := maxf(0.0, maxf(lo.x - x - 0.5, x + 0.5 - hi.x))
				var v := int(sqrt(dx * dx + dy * dy) * (255.0 / (PORTEE * FIN)))
				var i := (y * w + x) * 4
				if v < data[i]:
					data[i] = v


func _distance_eau(data: PackedByteArray, w: int) -> void:
	var px := int(PAS * FIN)
	for i: int in courants:
		var cx := i % NX
		var cz := int(i / float(NX))
		var pres := []
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				var x := cx + dx
				var z := cz + dz
				if x >= 0 and z >= 0 and x < NX and z < NZ and eau[z * NX + x] == 0:
					pres.append(Rect2(x, z, 1, 1))
					if absi(dx) <= 1 and absi(dz) <= 1:
						_approcher_eau(data, w, px, Vector2i(x, z), Rect2(cx, cz, 1, 1))
		for py in px:
			for qx in px:
				var p := Vector2(cx + (qx + 0.5) / px, cz + (py + 0.5) / px)
				var d := 4.0
				for r: Rect2 in pres:
					d = minf(d, p.distance_to(p.clamp(r.position, r.end)))
				data[((cz * px + py) * w + cx * px + qx) * 4 + 3] = int(d * PAS * 255.0)


func _approcher_eau(data: PackedByteArray, w: int, px: int, terre: Vector2i, eau_r: Rect2) -> void:
	for py in px:
		for qx in px:
			var p := Vector2(terre.x + (qx + 0.5) / px, terre.y + (py + 0.5) / px)
			var v := int(p.distance_to(p.clamp(eau_r.position, eau_r.end)) * PAS / PORTEE * 255.0)
			var i := ((terre.y * px + py) * w + terre.x * px + qx) * 4 + 2
			if v < data[i]:
				data[i] = v


## Terre foulée autour d'un bâtiment, d'une tour ou d'un feu de camp.
func fouler(centre: Vector2, rayon: float, force := 1.0) -> void:
	var c := (centre - ORIGINE) * FIN
	var r := rayon * FIN
	for y in range(maxi(0, int(c.y - r)), mini(controle.get_height(), int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(controle.get_width(), int(c.x + r) + 1)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / r
			if d < 1.0:
				var px := controle.get_pixel(x, y)
				px.g = maxf(px.g, force * smoothstep(1.0, 0.55, d))
				controle.set_pixel(x, y, px)


func rafraichir() -> void:
	texture.update(controle)


# --- Maillages -------------------------------------------------------------------

## Construit les trois maillages (sol, falaises, eau) sous "parent".
func batir(parent: Node3D, mat_sol: Material, mat_falaise: Material, mat_eau: Material) -> void:
	_poser(parent, _mesh_sol(), mat_sol, "Sol")
	var murs := _mesh_falaises()
	if murs:
		_poser(parent, murs, mat_falaise, "Falaises")
	if not courants.is_empty():
		var n := _poser(parent, _mesh_eau(), mat_eau, "Eau")
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _poser(parent: Node3D, mesh: Mesh, mat: Material, nom: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nom
	mi.mesh = mesh
	mi.material_override = mat
	mi.set_meta("terrain", true)
	parent.add_child(mi)
	return mi


## Rang d'un carré pour comparer les hauteurs : l'eau et les sols choisis sont sous tout le reste.
func _rang(cx: int, cz: int) -> int:
	cx = clampi(cx, 0, NX - 1)
	cz = clampi(cz, 0, NZ - 1)
	var i := cz * NX + cx
	return niveaux[i] * 2 - maxi(eau[i], trou[i])


## Sens vers lequel un sommet du bord déborde, pour le palier de rang "r".
func _debord(ix: int, iz: int, r: int) -> Vector2:
	var a := 1 if _rang(ix - 1, iz - 1) >= r else 0
	var b := 1 if _rang(ix, iz - 1) >= r else 0
	var c := 1 if _rang(ix - 1, iz) >= r else 0
	var d := 1 if _rang(ix, iz) >= r else 0
	return Vector2(signf(a + c - b - d), signf(a + b - c - d))


static func _hasard(a: int, b: int, c: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0xffff) / 65535.0


## Position d'un sommet, poussé vers le vide pour le banc de roche numéro "banc".
func _noeud(ix: int, iz: int, r: int, banc: int) -> Vector2:
	var p := ORIGINE + Vector2(ix, iz) * PAS
	var e := _debord(ix, iz, r)
	if e == Vector2.ZERO:
		return p
	var force := 0.006 + 0.05 * _hasard(ix, iz, banc) + (0.022 if banc % 3 == 2 else 0.0)
	return p + e * force


func _mesh_sol() -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var ids := {}
	for cz in NZ:
		for cx in NX:
			var i := cz * NX + cx
			if eau[i] == 1 or trou[i] == 1:
				continue
			var n := niveaux[i]
			var quatre := PackedInt32Array([0, 0, 0, 0])
			for k in 4:
				var ix := cx + (k & 1)
				var iz := cz + (k >> 1)
				var cle := (n + 4) * 100000 + iz * (NX + 1) + ix
				var id: int = ids.get(cle, -1)
				if id < 0:
					id = verts.size()
					ids[cle] = id
					var p := _noeud(ix, iz, n * 2, _banc(SOL + n * MARCHE - 0.02))
					verts.append(Vector3(p.x, SOL + n * MARCHE, p.y))
					cols.append(Color(1, 1, 1, _ombre_pied(ix, iz, n)))
				quatre[k] = id
			idx.append_array([quatre[0], quatre[1], quatre[2], quatre[1], quatre[3], quatre[2]])
	var normales := PackedVector3Array()
	normales.resize(verts.size())
	normales.fill(Vector3.UP)
	return _mesh(verts, normales, cols, PackedVector2Array(), PackedVector2Array(), idx)


## Le sol s'assombrit au pied des falaises.
func _ombre_pied(ix: int, iz: int, n: int) -> float:
	var r := n * 2
	var a := 1.0
	for d in 4:
		if _rang(ix - (d & 1), iz - (d >> 1)) > r:
			return 0.55
	for d in [[-2, 0], [1, 0], [0, -2], [0, 1], [-2, -2], [1, 1], [-2, 1], [1, -2]]:
		if _rang(ix + d[0], iz + d[1]) > r:
			a = 0.82
	return a


static func _banc(y: float) -> int:
	return int(floorf((y + 3.0) / (MARCHE / 3.0)))


func _mesh_falaises() -> ArrayMesh:
	var m := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(),
		PackedVector2Array(), PackedInt32Array()]
	for cz in NZ:
		for cx in NX:
			var r := _rang(cx, cz)
			if cx + 1 < NX:
				var e := _rang(cx + 1, cz)
				if e < r:
					_mur(m, Vector2i(cx + 1, cz + 1), Vector2i(cx + 1, cz), Vector3(1, 0, 0), cx + 1, cz, cx, cz)
				elif e > r:
					_mur(m, Vector2i(cx + 1, cz), Vector2i(cx + 1, cz + 1), Vector3(-1, 0, 0), cx, cz, cx + 1, cz)
			if cz + 1 < NZ:
				var s := _rang(cx, cz + 1)
				if s < r:
					_mur(m, Vector2i(cx, cz + 1), Vector2i(cx + 1, cz + 1), Vector3(0, 0, 1), cx, cz + 1, cx, cz)
				elif s > r:
					_mur(m, Vector2i(cx + 1, cz + 1), Vector2i(cx, cz + 1), Vector3(0, 0, -1), cx, cz, cx, cz + 1)
	if m[0].is_empty():
		return null
	return _mesh(m[0], m[1], m[2], m[3], m[4], m[5])


## Un pan de falaise entre le carré bas (bx, bz) et le carré haut (hx, hz) : bancs superposés,
## chacun un peu en avant ou en retrait du précédent.
func _mur(m: Array, a: Vector2i, b: Vector2i, dehors: Vector3, bx: int, bz: int, hx: int, hz: int) -> void:
	var bas := SOL + MARCHE * niveaux[bz * NX + bx]
	if eau[bz * NX + bx] == 1:
		bas = FOND
	elif trou[bz * NX + bx] == 1:
		bas = 0.0
	var haut := SOL + MARCHE * niveaux[hz * NX + hx]
	var y := bas
	var h_banc := MARCHE / 3.0
	var pa := Vector2.ZERO
	var pb := Vector2.ZERO
	var premier := true
	while y < haut - 0.01:
		var banc := _banc(y + 0.01)
		var y2 := minf(haut, (banc + 1) * h_banc - 3.0)
		if y2 - y < 0.02:
			y2 = minf(haut, y2 + h_banc)
		# Palier auquel appartient ce banc : décide des coins sortants et rentrants.
		var palier := int(ceilf((y2 - SOL) / MARCHE - 0.02)) * 2
		var qa := _noeud(a.x, a.y, palier, banc)
		var qb := _noeud(b.x, b.y, palier, banc)
		if not premier:
			_marche(m, pa, pb, qa, qb, y, haut)
		var ombre_bas := 0.62 if premier else 0.86
		_face(m, [Vector3(qa.x, y, qa.y), Vector3(qb.x, y, qb.y), Vector3(qb.x, y2, qb.y), Vector3(qa.x, y2, qa.y)],
				dehors, haut, ombre_bas, 1.0)
		pa = qa
		pb = qb
		premier = false
		y = y2


## Petit replat (ou surplomb) entre deux bancs.
func _marche(m: Array, pa: Vector2, pb: Vector2, qa: Vector2, qb: Vector2, y: float, haut: float) -> void:
	var recul := (pa - qa).length() + (pb - qb).length()
	if recul < 0.01:
		return
	var dessus := true
	var milieu := (pa + pb) * 0.5
	var ab := pb - pa
	# Le banc du dessus est-il en retrait ? (à droite de a->b se trouve la roche)
	dessus = ab.cross((qa + qb) * 0.5 - milieu) < 0.0
	var v := [Vector3(pa.x, y, pa.y), Vector3(pb.x, y, pb.y), Vector3(qb.x, y, qb.y), Vector3(qa.x, y, qa.y)]
	_face(m, v, Vector3.UP if dessus else Vector3.DOWN, haut, 1.0 if dessus else 0.55, 0.9 if dessus else 0.55)


func _face(m: Array, v: Array, normale: Vector3, haut: float, ombre_bas: float, ombre_haut: float) -> void:
	var i: int = m[0].size()
	for k in 4:
		var p: Vector3 = v[k]
		m[0].append(p)
		m[1].append(normale)
		m[2].append(Color(1, 1, 1, ombre_bas if k < 2 else ombre_haut))
		m[3].append(Vector2(p.x + p.z, p.y))
		m[4].append(Vector2(haut - p.y, 0))
	m[5].append_array([i, i + 2, i + 1, i, i + 3, i + 2])


func _mesh_eau() -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var sens := PackedVector2Array()
	var idx := PackedInt32Array()
	for i: int in courants:
		var x := ORIGINE.x + (i % NX) * PAS
		var z := ORIGINE.y + int(i / float(NX)) * PAS
		var k := verts.size()
		for q in 4:
			verts.append(Vector3(x + (q & 1) * PAS, EAU, z + (q >> 1) * PAS))
			cols.append(Color.WHITE)
			sens.append(courants[i])
		idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var normales := PackedVector3Array()
	normales.resize(verts.size())
	normales.fill(Vector3.UP)
	return _mesh(verts, normales, cols, PackedVector2Array(), sens, idx)


static func _mesh(verts: PackedVector3Array, normales: PackedVector3Array, cols: PackedColorArray,
		uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normales
	a[Mesh.ARRAY_COLOR] = cols
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh
