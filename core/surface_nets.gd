class_name SurfaceNets
extends RefCounted
## Surface nets -meshaus etäisyyskentästä paloittain (chunk). Vierekkäiset palat jakavat saman SDF:n,
## joten reunoilla pinta sulautuu saumattomasti. Ei solmuriippuvuuksia.

const BLUR_W := 0.25   # naapurin paino (0,25 = [1 2 1]/4); pienempi säilyttää ohuet piirteet ja pitää verkon lähellä SDF:ää (sijoittelu mitataan SDF:stä)
const EDGES := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]


## sampler: Callable(Vector3) -> float (negatiivinen = ilmaa). origin = palan alakulma, cell = ruudun koko, n = ruutuja/sivu.
## Palauttaa {} jos palassa ei ole pintaa, muuten {"v": PackedVector3Array, "n": PackedVector3Array, "i": PackedInt32Array}.
static func build(sampler: Callable, origin: Vector3, cell: float, n: int) -> Dictionary:
	var P := n + 2
	var vals := PackedFloat32Array()
	vals.resize(P * P * P)
	for z in P:
		for y in P:
			for x in P:
				vals[x + P * (y + P * z)] = sampler.call(origin + Vector3(x - 1, y - 1, z - 1) * cell)
	return mesh_field(vals, origin, cell, n)


## Verkottaa valmiin kentän (P = n + 2 näytettä sivulla, näyte x vastaa paikkaa origin + (x - 1) * cell).
static func mesh_field(vals: PackedFloat32Array, origin: Vector3, cell: float, n: int) -> Dictionary:
	var P := n + 2
	var any_neg := false
	var any_pos := false
	for v in vals:
		if v < 0.0:
			any_neg = true
		else:
			any_pos = true
		if any_neg and any_pos:
			break
	if not (any_neg and any_pos):
		return {}
	var C := n + 1
	var vidx := PackedInt32Array()
	vidx.resize(C * C * C)
	vidx.fill(-1)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cv := PackedFloat32Array()
	cv.resize(8)
	var cell_of: Array[Vector3i] = []
	for cz in C:
		for cy in C:
			for cx in C:
				var neg := 0
				for k in 8:
					var v := vals[(cx + (k & 1)) + P * ((cy + ((k >> 1) & 1)) + P * (cz + ((k >> 2) & 1)))]
					cv[k] = v
					if v < 0.0:
						neg += 1
				if neg == 0 or neg == 8:
					continue
				var sum := Vector3.ZERO
				var cnt := 0
				for e in EDGES:
					var a: float = cv[e[0]]
					var b: float = cv[e[1]]
					if (a < 0.0) != (b < 0.0):
						var t := a / (a - b)
						var pa := Vector3(e[0] & 1, (e[0] >> 1) & 1, (e[0] >> 2) & 1)
						var pb := Vector3(e[1] & 1, (e[1] >> 1) & 1, (e[1] >> 2) & 1)
						sum += pa.lerp(pb, t)
						cnt += 1
				var lp := sum / float(cnt)
				var gx := ((cv[1] - cv[0]) + (cv[3] - cv[2]) + (cv[5] - cv[4]) + (cv[7] - cv[6])) * 0.25
				var gy := ((cv[2] - cv[0]) + (cv[3] - cv[1]) + (cv[6] - cv[4]) + (cv[7] - cv[5])) * 0.25
				var gz := ((cv[4] - cv[0]) + (cv[5] - cv[1]) + (cv[6] - cv[2]) + (cv[7] - cv[3])) * 0.25
				var g := Vector3(gx, gy, gz)
				vidx[cx + C * (cy + C * cz)] = verts.size()
				verts.append(origin + (Vector3(cx - 1, cy - 1, cz - 1) + lp) * cell)
				var gn := (-g).normalized() if g.length() > 0.00001 else Vector3.UP
				norms.append(gn)
				cell_of.append(Vector3i(cx, cy, cz))
	# Normaalit pehmennetään 3x3x3-naapuruston yli: yhden ruudun gradientti on kulmissa kohinainen (särmä, tumma viiru varjossa).
	# Tulos riippuu vain kentästä, joten palojen sauma ei näy.
	var raw := norms.duplicate()
	for vi in verts.size():
		var c3: Vector3i = cell_of[vi]
		var acc := Vector3.ZERO
		for dz in range(-1, 2):
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var x := c3.x + dx
					var y := c3.y + dy
					var z := c3.z + dz
					if x < 0 or y < 0 or z < 0 or x >= C or y >= C or z >= C:
						continue
					var j := vidx[x + C * (y + C * z)]
					if j >= 0:
						acc += raw[j]
		if acc.length() > 0.00001:
			norms[vi] = acc.normalized()
	var idx := PackedInt32Array()
	for pz in range(1, n + 1):
		for py in range(1, n + 1):
			for px in range(1, n + 1):
				var v0 := vals[px + P * (py + P * pz)]
				for axis in 3:
					var px1 := px + (1 if axis == 0 else 0)
					var py1 := py + (1 if axis == 1 else 0)
					var pz1 := pz + (1 if axis == 2 else 0)
					var v1 := vals[px1 + P * (py1 + P * pz1)]
					if (v0 < 0.0) == (v1 < 0.0):
						continue
					var q: Array
					match axis:
						0: q = [_ci(vidx, C, px, py - 1, pz - 1), _ci(vidx, C, px, py, pz - 1), _ci(vidx, C, px, py, pz), _ci(vidx, C, px, py - 1, pz)]
						1: q = [_ci(vidx, C, px - 1, py, pz - 1), _ci(vidx, C, px, py, pz - 1), _ci(vidx, C, px, py, pz), _ci(vidx, C, px - 1, py, pz)]
						_: q = [_ci(vidx, C, px - 1, py - 1, pz), _ci(vidx, C, px, py - 1, pz), _ci(vidx, C, px, py, pz), _ci(vidx, C, px - 1, py, pz)]
					if q[0] < 0 or q[1] < 0 or q[2] < 0 or q[3] < 0:
						continue
					# Suunta ratkaistaan kentän merkistä (ilma on negatiivinen puoli), ei gradientista: gradientista arvattu kiertosuunta
					# käänsi viereisiä kolmioita eri tavoin, ja kääntöpuoli katoaa takapuolikarsinnassa (reikä, josta näkee läpi).
					# Listatun järjestyksen oikeankäden normaali on akselille 0 ja 2 +akseli, akselille 1 -akseli; Godotin etupuoli on myötäpäivään.
					var keep := (v0 < 0.0) if axis != 1 else (v0 >= 0.0)
					if keep:
						idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
					else:
						idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]])
	if idx.is_empty():
		return {}
	return {"v": verts, "n": norms, "i": idx}



## Koko luolan kentän pehmennys kerralla ([1 2 1]/4 akseleittain): terävät 90 asteen taitteet pyöristyvät ruudun mittakaavassa, ja pinta siirtyy vain murto-osan ruudusta.
## Palakohtainen näytteenotto laski reunakerrokset uudelleen joka palalle (3x aika); yhteinen ruudukko lasketaan kerran ja palat lukevat siitä.
## Reunakerrokset (viisi näytettä) eivät ole kelvollisia. Ohuiden piirteiden "siivous" (yhden näytteen rakojen täyttö) kokeiltiin ja hylättiin: se sulki r3:n kapeat käytävät.
static func smooth_field(raw: PackedFloat32Array, gx: int, gy: int, gz: int) -> PackedFloat32Array:
	var sm := raw.duplicate()
	for axis in 3:
		var step := 1 if axis == 0 else (gx if axis == 1 else gx * gy)
		var src := sm.duplicate()
		for z in range(1, gz - 1):
			for y in range(1, gy - 1):
				var row := gx * (y + gy * z)
				for x in range(1, gx - 1):
					var i := row + x
					sm[i] = BLUR_W * (src[i - step] + src[i + step]) + (1.0 - 2.0 * BLUR_W) * src[i]
	return sm


static func _ci(vidx: PackedInt32Array, C: int, x: int, y: int, z: int) -> int:
	return vidx[x + C * (y + C * z)]


## Godotissa etupuoli on myötäpäivään: pinnan normaaliin nähden leikkaus (b-a)x(c-a) osoittaa poispäin katsojasta.
static func _tri(idx: PackedInt32Array, verts: PackedVector3Array, norms: PackedVector3Array, a: int, b: int, c: int) -> void:
	var f := (verts[b] - verts[a]).cross(verts[c] - verts[a])
	var n := norms[a] + norms[b] + norms[c]
	if f.dot(n) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])
