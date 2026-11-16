class_name CaveSdf
extends RefCounted
## Luolaston etäisyyskenttä (SDF). Negatiivinen arvo = avointa ilmaa, positiivinen = kallio.
## Rakennetaan datasta primitiiveistä: salit (soikiot), käytävät (putket), kuilut, sekä kallioksi takaisin lisättävät
## kielekkeet, kasat, pilarit ja tippukivet. Pintaa epäsäännöllistetään 3D-kohinalla.
## Ei solmuriippuvuuksia, joten testattavissa ilman grafiikkaa.

const SMOOTH_K := 5.0

var halls: Array = []    # {c: Vector3, r: Vector3(x, y_ylös, z), r_low: float}
var tubes: Array = []    # {pts: Array[Vector3], radii: Array[float]}
var pits: Array = []     # {c: Vector3, r: Vector3}
var solids: Array = []   # {c: Vector3, r: Vector3}  kallio takaisin ilmaan
var amp_big := 3.0
var amp_small := 0.5
var _noise_big := FastNoiseLite.new()
var _noise_small := FastNoiseLite.new()
var bounds_min := Vector3(-40, -6, -40)
var bounds_max := Vector3(40, 40, 60)


func _init(d: Dictionary) -> void:
	for h in d.get("halls", []):
		halls.append({"c": _v(h["center"]), "r": _v(h["radii"]), "r_low": float(h.get("radius_low", h["radii"][1]))})
	for t in d.get("tubes", []):
		var pts: Array = []
		for p in t["points"]:
			pts.append(_v(p))
		tubes.append({"pts": pts, "radii": t["radius"]})
	for p in d.get("pits", []):
		pits.append({"c": _v(p["center"]), "r": _v(p["radii"])})
	for s in d.get("solids", []):
		solids.append({"c": _v(s["center"]), "r": _v(s["radii"])})
	var nz: Dictionary = d.get("noise", {})
	amp_big = float(nz.get("amp_big", 3.0))
	amp_small = float(nz.get("amp_small", 0.5))
	var seed_v := int(d.get("seed", 1))
	_noise_big.seed = seed_v
	_noise_big.frequency = float(nz.get("freq_big", 0.045))
	_noise_big.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise_big.fractal_octaves = 3
	_noise_small.seed = seed_v + 101
	_noise_small.frequency = float(nz.get("freq_small", 0.22))
	if d.has("bounds"):
		bounds_min = _v(d["bounds"]["min"])
		bounds_max = _v(d["bounds"]["max"])


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


## Soikion likimääräinen etäisyys (iq).
static func ellipsoid(p: Vector3, c: Vector3, r: Vector3) -> float:
	var q := p - c
	var k0 := Vector3(q.x / r.x, q.y / r.y, q.z / r.z).length()
	var k1 := Vector3(q.x / (r.x * r.x), q.y / (r.y * r.y), q.z / (r.z * r.z)).length()
	if k1 < 0.00001:
		return -minf(r.x, minf(r.y, r.z))
	return k0 * (k0 - 1.0) / k1


static func segment_dist(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var h := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (p - a - ab * h).length() - lerpf(ra, rb, h)


## Etäisyys ilman kohinaa.
func base(p: Vector3) -> float:
	var d := 1000.0
	for h in halls:
		var r: Vector3 = h["r"]
		if p.y < (h["c"] as Vector3).y:
			r = Vector3(r.x, h["r_low"], r.z)
		d = smin(d, ellipsoid(p, h["c"], r), SMOOTH_K) if d < 999.0 else ellipsoid(p, h["c"], r)
	for t in tubes:
		var pts: Array = t["pts"]
		var radii: Array = t["radii"]
		for i in pts.size() - 1:
			d = smin(d, segment_dist(p, pts[i], pts[i + 1], float(radii[i]), float(radii[i + 1])), SMOOTH_K) if d < 999.0 else segment_dist(p, pts[i], pts[i + 1], float(radii[i]), float(radii[i + 1]))
	for pit in pits:
		d = smin(d, ellipsoid(p, pit["c"], pit["r"]), 2.5)
	for s in solids:
		d = maxf(d, -ellipsoid(p, s["c"], s["r"]))
	return d


func noise_amp() -> float:
	return amp_big + amp_small


## Etäisyys kohinan kanssa (varsinainen pinta).
func air(p: Vector3) -> float:
	return base(p) + _noise_big.get_noise_3dv(p) * amp_big + _noise_small.get_noise_3dv(p) * amp_small


## Lattian korkeus pisteen (x, z) kohdalla ylhäältä alas etsien. -INF, jos ei löydy.
func floor_y(x: float, z: float, y_from: float, y_to: float, step: float = 0.25) -> float:
	var y := y_from
	var was_air := false
	while y >= y_to:
		var d := air(Vector3(x, y, z))
		if d < 0.0:
			was_air = true
		elif was_air:
			return y + step * 0.5
		y -= step
	return -INF
