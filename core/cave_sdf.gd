class_name CaveSdf
extends RefCounted
## Luolaston etäisyyskenttä (SDF). Negatiivinen arvo = avointa ilmaa, positiivinen = kallio.
## Rakennetaan datasta primitiiveistä: salit (soikiot), käytävät (putket), kuilut, sekä kallioksi takaisin lisättävät
## kielekkeet, kasat, pilarit ja tippukivet. Pintaa epäsäännöllistetään 3D-kohinalla.
## Ei solmuriippuvuuksia, joten testattavissa ilman grafiikkaa.

const SMOOTH_K := 5.0

var halls: Array = []    # {c: Vector3, r: Vector3(x, y_ylös, z), r_low: float}
var flats: Array = []    # tasaiset vyöhykkeet maanpinnalla: {c: Vector2, r: float}; kohina vaimenee niiden sisällä (kylä)
var rooms: Array = []    # rakennetut huoneet: suorakulmainen kaiverrus, tasainen lattia: {c: Vector3, h: Vector3 (puolikkaat mitat)}
var basins: Array = []   # loivareunaiset painaumat lattiassa (altaat): {c: Vector2, y: lattia, r: säde, depth: syvyys}
var platforms: Array = [] # pyöreät tasaiset alustat (pesät): {c: Vector2 (x, z), y: lattia, r: säde, h: korkeus}
var areas: Array = []    # asutusalueet (soikiot), joihin populaatio sijoitetaan; tyhjä = käytetään saleja
var tubes: Array = []    # {pts: Array[Vector3], radii: Array[float]}
var ground_y := 1000.0   # maanpinnan korkeus; yläpuolella taivas (1000 = ei maanpintaa)
var ground_amp := 2.5
var pits: Array = []     # {c: Vector3, r: Vector3}
var solids: Array = []   # {c: Vector3, r: Vector3}  kallio takaisin ilmaan
var calms: Array = []    # kohinan vaimennus pallona (siirtymäaukon kohtaus pysyy suunnitellun muotoisena): {c: Vector3, r: float, min: float}
var bores: Array = []    # myöhäinen kaiverrus (6.12.2026, r5:n kalliotorni): putket, salit ja tasalattiaiset laatikot, jotka kaivetaan kallioon kallioiden (solids, slabs) JÄLKEEN; kerrokset ja nousut kiinteän pilarin sisään: {kind: tube|hall|box, ...}
var slabs: Array = []    # kallioon kuuluvat kallistuneet laatat ja lohkot (siirtymäaukkojen kohtaukset, 5.12.): {c, inv: Basis, h: puolikkaat mitat, maxr}; tasaiset pinnat, kohina vaimea
var hills: Array = []    # maanpinnan kumpareet ja harjanteet (vain ulkoalue): {c: Vector2, h, rx, rz, cs, sn}; korottavat maanpinnan pehmeästi (ei ulokkeita)
var hill_max := 0.0      # korkein kumpare (maanpinnan haut alkavat näin paljon korkeammalta)
var _hill_grid := PackedFloat32Array()   # kumpareiden korkeus 1 m ruudukossa (laskettu kerran; SDF:n arvio on muuten liian hidas)
var _hg_min := Vector2.ZERO
var _hg_n := Vector2i.ZERO
const HILL_CELL := 1.0
var amp_big := 3.0
var amp_small := 0.5
var _noise_big := FastNoiseLite.new()
var _noise_small := FastNoiseLite.new()
# Sharp rock, opt-in with data `crags`: {amp, step, freq, above, keep: [[x, z, r]]}. Horizontal ledges and blocky faces, only above
# `above` so floors stay walkable; `keep` circles stay smooth (buildings).
var crag_amp := 0.0
var crag_step := 2.6
var crag_above := 1.0
var crag_keep: Array = []   # Vector3(x, z, radius)
var _noise_crag := FastNoiseLite.new()
# A level floor, opt-in with data `level`: {y, holes: [[x0, z0, x1, z1]]}. Everything below `y` is rock (bores still cut into it)
# and the noise fades out near that height, so the ground only rolls a little. `holes` keep their own depth (a chasm).
var level_y := -INF
var level_holes: Array = []   # Rect2 in x, z
const LEVEL_FADE := 2.4
const LEVEL_ROLL := 0.07
var voids: Array = []   # poistetut irralliset kallionpalat: {lo, hi} (CaveIslands.strip); laatikon sisällä ilmaa
var bounds_min := Vector3(-40, -6, -40)
var bounds_max := Vector3(40, 40, 60)


func _init(d: Dictionary) -> void:
	for h in d.get("halls", []):
		var hr := _v(h["radii"])
		halls.append({"c": _v(h["center"]), "r": hr, "r_low": float(h.get("radius_low", h["radii"][1])), "maxr": maxf(hr.x, maxf(hr.y, maxf(hr.z, float(h.get("radius_low", 0.0)))))})
	for f in d.get("ground_flat", []):
		flats.append({"c": Vector2(float(f["center"][0]), float(f["center"][1])), "r": float(f["radius"])})
	for rm in d.get("rooms", []):
		var rh := _v(rm["half"])
		rooms.append({"c": _v(rm["center"]), "h": rh})
		flats.append({"c": Vector2(float(rm["center"][0]), float(rm["center"][2])), "r": Vector2(rh.x, rh.z).length() + 3.0})
	for bs in d.get("basins", []):
		basins.append({"c": Vector2(float(bs["center"][0]), float(bs["center"][1])), "y": float(bs["y"]), "r": float(bs["radius"]), "depth": minf(float(bs["depth"]), 10.0), "bucket": float(bs.get("bucket", 1.0)), "beach": bs.get("beach", {})})
		flats.append({"c": Vector2(float(bs["center"][0]), float(bs["center"][1])), "r": float(bs["radius"]) + 1.0})
	for pf in d.get("platforms", []):
		platforms.append({"c": Vector2(float(pf["center"][0]), float(pf["center"][1])), "y": float(pf["y"]), "r": float(pf["radius"]), "h": float(pf.get("height", 4.5))})
		flats.append({"c": Vector2(float(pf["center"][0]), float(pf["center"][1])), "r": float(pf["radius"]) + 3.0})
	for a in d.get("areas", []):
		areas.append({"c": _v(a["center"]), "r": _v(a["radii"]), "r_low": float(a.get("radius_low", a["radii"][1]))})
	for t in d.get("tubes", []):
		var pts: Array = []
		for p in t["points"]:
			pts.append(_v(p))
		var bb := AABB(pts[0], Vector3.ZERO)
		var rmax := 0.0
		for i in pts.size():
			bb = bb.expand(pts[i])
			rmax = maxf(rmax, float(t["radius"][i]))
		tubes.append({"pts": pts, "radii": t["radius"], "bc": bb.get_center(), "br": bb.size.length() * 0.5 + rmax})
	for p in d.get("pits", []):
		pits.append({"c": _v(p["center"]), "r": _v(p["radii"])})
	for s in d.get("solids", []):
		var sr := _v(s["radii"])
		var sc := _v(s["center"])
		# Pilari on pystysuora kapseli (tarkka euklidinen etäisyys, vähintään MIN_SOLID_R): soikion likimääräinen etäisyys oli epätasainen ja ohuet kärjet (alle kaksi ruutua) taittuivat verkossa (F8, test_cave_mesh)
		var pillar := sr.y >= 1.8 * maxf(sr.x, sr.z)   # tanakka pystypilari: kapseli; leveät ja matalat muodot (kasa, ulokkeet, harjanne) pysyvät soikioina
		var rr := maxf(minf(sr.x, sr.z) * 0.85, MIN_SOLID_R)
		var half := maxf(sr.y - rr, 0.0)
		solids.append({"c": sc, "r": sr, "pillar": pillar, "maxr": (maxf(sr.y, rr) + rr) if pillar else maxf(sr.x, maxf(sr.y, sr.z)), "a": sc - Vector3(0, half, 0), "b": sc + Vector3(0, half, 0), "rr": rr})
	for bo in d.get("bores", []):
		var kind := str(bo.get("kind", "tube"))
		if kind == "tube":
			var bpts: Array = []
			for p in bo["points"]:
				bpts.append(_v(p))
			var bb2 := AABB(bpts[0], Vector3.ZERO)
			var rmax2 := 0.0
			var radii2: Array = bo["radius"] if bo["radius"] is Array else bpts.map(func(_q: Variant) -> float: return float(bo["radius"]))
			for i in bpts.size():
				bb2 = bb2.expand(bpts[i])
				rmax2 = maxf(rmax2, float(radii2[i]))
			bores.append({"kind": "tube", "pts": bpts, "radii": radii2, "bc": bb2.get_center(), "br": bb2.size.length() * 0.5 + rmax2})
		elif kind == "hall":
			var br := _v(bo["radii"])
			bores.append({"kind": "hall", "c": _v(bo["center"]), "r": br, "r_low": float(bo.get("radius_low", br.y)), "bc": _v(bo["center"]), "br": maxf(br.x, maxf(br.y, br.z))})
		else:
			var bh := _v(bo["half"])
			bores.append({"kind": "box", "c": _v(bo["center"]), "h": bh, "bc": _v(bo["center"]), "br": bh.length()})
	for cz in d.get("calm", []):
		calms.append({"c": _v(cz["center"]), "r": float(cz["radius"]), "min": float(cz.get("min", 0.25))})
	for sl in d.get("slabs", []):
		var rot: Array = sl.get("rot", [0, 0, 0])
		var b := Basis.from_euler(Vector3(deg_to_rad(float(rot[0])), deg_to_rad(float(rot[1])), deg_to_rad(float(rot[2]))))
		var hh := _v(sl["half"])
		slabs.append({"c": _v(sl["center"]), "inv": b.inverse(), "h": hh, "maxr": hh.length()})
	for hl in d.get("hills", []):
		var a := deg_to_rad(float(hl.get("angle", 0.0)))
		var hr: Array = hl["radii"]
		hills.append({"c": Vector2(float(hl["center"][0]), float(hl["center"][1])), "h": float(hl["height"]), "rx": float(hr[0]), "rz": float(hr[1]), "cs": cos(a), "sn": sin(a)})
		hill_max = maxf(hill_max, float(hl["height"]) * 1.3)
	ground_y = float(d.get("ground_y", 1000.0))
	ground_amp = float(d.get("ground_amp", 2.5))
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
	var lv: Dictionary = d.get("level", {})
	if not lv.is_empty():
		level_y = float(lv.get("y", 0.0))
		for h in lv.get("holes", []):
			level_holes.append(Rect2(float(h[0]), float(h[1]), float(h[2]) - float(h[0]), float(h[3]) - float(h[1])))
	var cg: Dictionary = d.get("crags", {})
	crag_amp = float(cg.get("amp", 0.0))
	crag_step = float(cg.get("step", 2.6))
	crag_above = float(cg.get("above", 1.0))
	for k in cg.get("keep", []):
		crag_keep.append(_v(k))
	_noise_crag.seed = seed_v + 211
	_noise_crag.noise_type = FastNoiseLite.TYPE_CELLULAR
	_noise_crag.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	_noise_crag.frequency = float(cg.get("freq", 0.2))
	if d.has("bounds"):
		bounds_min = _v(d["bounds"]["min"])
		bounds_max = _v(d["bounds"]["max"])
	if not hills.is_empty():
		_bake_hills()


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


const SOLID_K := 0.8
const BLOB_K := 1.0
const MIN_SOLID_R := 0.72
const CALM_R := 2.0
const CALM_MIN := 0.15
const PLATFORM_K := 0.25
const SLAB_K := 0.35     # laatan liitos kallioon: kapea pyöristys, särmät jäävät
const SLAB_R := 0.12
const SLAB_CALM_R := 1.6
const BORE_K := 1.2      # myöhäisen kaiverruksen liitos: pehmeä kuin käytävien, jotta kerroksen ja nousun sauma ei jää särmäksi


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


## Etäisyys ilman kohinaa. Kaukana olevat primitiivit ohitetaan rajauspallon avulla (nopeutus).
func base(p: Vector3) -> float:
	var d := 1000.0
	if ground_y < 999.0:
		var gy := ground_y + _noise_big.get_noise_2d(p.x * 1.7, p.z * 1.7) * ground_amp * flat_factor(p) + hill_height(p.x, p.z) * flat_factor(p)   # kylä ja kohteet pysyvät tasaisina
		d = gy - p.y
	for h in halls:
		var c: Vector3 = h["c"]
		if d < 999.0 and (p - c).length() - float(h["maxr"]) > d + SMOOTH_K:
			continue
		var r: Vector3 = h["r"]
		if p.y < c.y:
			r = Vector3(r.x, h["r_low"], r.z)
		var e := ellipsoid(p, c, r)
		d = smin(d, e, SMOOTH_K) if d < 999.0 else e
	for t in tubes:
		if d < 999.0 and (p - (t["bc"] as Vector3)).length() - float(t["br"]) > d + SMOOTH_K:
			continue
		var pts: Array = t["pts"]
		var radii: Array = t["radii"]
		for i in pts.size() - 1:
			var sd := segment_dist(p, pts[i], pts[i + 1], float(radii[i]), float(radii[i + 1]))
			d = smin(d, sd, SMOOTH_K) if d < 999.0 else sd
	for rm in rooms:
		var rc: Vector3 = rm["c"]
		# pyöristetty laatikko (säde 0,8): lattia pysyy tasaisena, nurkat ja katon reunat pehmeitä
		var q: Vector3 = (p - rc).abs() - ((rm["h"] as Vector3) - Vector3(0.8, 0.8, 0.8))
		var e := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - 0.8
		d = minf(d, e)   # kova liitos: huoneen kaivettu tila ei saa kasvaa (kamera ja kitin katto sovitettu siihen)
	for bs in basins:
		# kuppi: lattia laskee kosinikäyrää pitkin (loivat kävelykelpoiset reunat), ilmaa vain pinnan ja lattian yläpuolen väliltä
		var bc: Vector2 = bs["c"]
		var off := Vector2(p.x - bc.x, p.z - bc.y)
		var rho := off.length() / (float(bs["r"]) * basin_wobble(bc, atan2(off.y, off.x)))
		if rho < 1.2:
			var yb := float(bs["y"]) - float(bs["depth"]) * pow(0.5 * (1.0 + cos(PI * minf(rho, 1.0))), float(bs["bucket"]))   # bucket < 1: tasaisempi pohja ja jyrkempi reuna (uimaallas)
			var top := float(bs["y"]) + 0.3
			var beach: Dictionary = bs["beach"]
			if not beach.is_empty():
				yb = lerpf(yb, maxf(yb, _beach_floor(beach, off)), _beach_weight(beach, off))
			var dv := maxf(yb - p.y, p.y - top)
			d = minf(d, maxf(dv, (rho - 1.0) * float(bs["r"]) * 0.5))
		var bch: Dictionary = bs["beach"]
		if not bch.is_empty():
			# rantaramppi: loiva nousu vedestä ylös käytävään (kaivaa ilman rampin yläpuolelle; myös altaan säteen ulkopuolella)
			var w := _beach_weight(bch, off)
			var dist := off.length()
			if w > 0.0 and dist > float(bch["d0"]) and dist < float(bch["d1"]) + 2.0:
				var fy := _beach_floor(bch, off)
				var e := maxf(maxf(fy - p.y, p.y - (fy + float(bch["headroom"]))), maxf(dist - float(bch["d1"]) - 0.8, (1.0 - w) * 2.0 - 0.2))
				d = minf(d, e)
	for pf in platforms:
		var pc: Vector2 = pf["c"]
		var dr := Vector2(p.x - pc.x, p.z - pc.y).length() - float(pf["r"])
		var dv := maxf(float(pf["y"]) - p.y, p.y - (float(pf["y"]) + float(pf["h"])))
		d = smin(d, maxf(dr, dv), PLATFORM_K)   # pehmeä liitos: alustan pystyreuna ei jää terävään särmään seinää vasten (F8)
	for pit in pits:
		d = smin(d, ellipsoid(p, pit["c"], pit["r"]), 2.5)
	for s in solids:
		var sc: Vector3 = s["c"]
		if float(s["maxr"]) + BLOB_K - (p - sc).length() <= d:
			continue
		var sd: float = segment_dist(p, s["a"], s["b"], float(s["rr"]), float(s["rr"])) if bool(s["pillar"]) else ellipsoid(p, sc, s["r"])
		d = -smin(-d, sd, SOLID_K if bool(s["pillar"]) else BLOB_K)   # kasat ja ulokkeet liitetään leveämmin: pinottujen soikioiden askelmat sulautuvat rinteeksi   # pehmeä vähennys: pilarin ja lattian/katon liitos ei jää terävään särmään eikä ohueksi rakoneulaksi (F8-raportit)
	for sl in slabs:
		var lc: Vector3 = sl["c"]
		if float(sl["maxr"]) + SLAB_K - (p - lc).length() <= d:
			continue
		d = -smin(-d, _slab_dist(p, sl), SLAB_K)
	if level_y > -INF and not _in_hole(p):
		d = -smin(-d, p.y - level_y, 0.8)
	for bo in bores:
		if (p - (bo["bc"] as Vector3)).length() - float(bo["br"]) > d + BORE_K:
			continue
		d = smin(d, _bore_dist(p, bo), BORE_K)
	return d


## Myöhäisen kaiverruksen etäisyys (negatiivinen = kaiverrettua ilmaa).
func _bore_dist(p: Vector3, bo: Dictionary) -> float:
	match str(bo["kind"]):
		"tube":
			var pts: Array = bo["pts"]
			var radii: Array = bo["radii"]
			var e := 1000.0
			for i in pts.size() - 1:
				e = minf(e, segment_dist(p, pts[i], pts[i + 1], float(radii[i]), float(radii[i + 1])))
			return e
		"hall":
			var r: Vector3 = bo["r"]
			if p.y < (bo["c"] as Vector3).y:
				r = Vector3(r.x, float(bo["r_low"]), r.z)
			return ellipsoid(p, bo["c"], r)
		_:
			# tasalattiainen laatikko (kuten rooms): pyöristys 0,8
			var q: Vector3 = (p - (bo["c"] as Vector3)).abs() - ((bo["h"] as Vector3) - Vector3(0.8, 0.8, 0.8))
			return Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - 0.8


## Kallistetun laatan (pyöristetty laatikko) etäisyys.
func _slab_dist(p: Vector3, sl: Dictionary) -> float:
	var q: Vector3 = ((sl["inv"] as Basis) * (p - (sl["c"] as Vector3))).abs() - ((sl["h"] as Vector3) - Vector3(SLAB_R, SLAB_R, SLAB_R))
	return Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - SLAB_R


## Laattojen lähellä kohina vaimenee, jotta lohkon tasaiset pinnat ja terävät särmät säilyvät (matalapolygoninen kallio).
func _slab_calm(p: Vector3) -> float:
	var m := 99.0
	for sl in slabs:
		if (p - (sl["c"] as Vector3)).length() > float(sl["maxr"]) + SLAB_CALM_R:
			continue
		m = minf(m, absf(_slab_dist(p, sl)))
	return lerpf(0.1, 1.0, clampf(m / SLAB_CALM_R, 0.0, 1.0)) if m < SLAB_CALM_R else 1.0


## Altaan reunan epäsäännöllisyys: säteen kerroin kulman mukaan (kolme sinikomponenttia, vaihe altaan keskipisteestä). Vesipinta käyttää samaa.
## Rantarampin paino 0..1 suunnan mukaan (data basins[].beach: angle, half_angle asteina).
static func _beach_weight(beach: Dictionary, off: Vector2) -> float:
	var half := deg_to_rad(float(beach["half_angle"]))
	var k := clampf((1.0 - absf(wrapf(off.angle() - deg_to_rad(float(beach["angle"])), -PI, PI)) / half) * 2.0, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Rantarampin lattian korkeus: (d0, y0) -> (d1, y1) lineaarisesti etäisyyden mukaan; ennen d0:aa jyrkkä pudotus altaaseen.
static func _beach_floor(beach: Dictionary, off: Vector2) -> float:
	var dist := off.length()
	var d0 := float(beach["d0"])
	if dist < d0:
		return float(beach["y0"]) - (d0 - dist) * 2.5
	return lerpf(float(beach["y0"]), float(beach["y1"]), clampf((dist - d0) / (float(beach["d1"]) - d0), 0.0, 1.0))


static func basin_wobble(c: Vector2, ang: float) -> float:
	var ph := c.x * 0.73 + c.y * 1.31
	return 1.0 + 0.16 * sin(2.0 * ang + ph) + 0.11 * sin(3.0 * ang + ph * 1.7) + 0.06 * sin(5.0 * ang + ph * 2.3)


func noise_amp() -> float:
	return amp_big + amp_small + crag_amp * 1.4


func _in_hole(p: Vector3) -> bool:
	for r in level_holes:
		if (r as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false


func _crag(p: Vector3) -> float:
	var m := smoothstep(crag_above, crag_above + 1.2, p.y)
	for k in crag_keep:
		if m <= 0.0:
			break
		m *= smoothstep(k.z, k.z + 3.0, Vector2(p.x - k.x, p.z - k.y).length())
	if m <= 0.0:
		return 0.0
	var ledge := fposmod((p.y + _noise_big.get_noise_2d(p.x * 1.3, p.z * 1.3) * 1.6) / crag_step, 1.0) - 0.5
	var block := _noise_crag.get_noise_3d(p.x, p.y * 1.8, p.z)
	return (ledge * 1.1 + block * 0.8) * crag_amp * m


## Etäisyys kohinan kanssa (varsinainen pinta). Poistettujen irrallisten kallionpalojen (`voids`) laatikoissa on aina ilmaa.
func air(p: Vector3) -> float:
	for v in voids:
		var lo: Vector3 = v["lo"]
		var hi: Vector3 = v["hi"]
		if p.x >= lo.x and p.x <= hi.x and p.y >= lo.y and p.y <= hi.y and p.z >= lo.z and p.z <= hi.z:
			return -1.0
	var f := flat_factor(p) if not flats.is_empty() else 1.0
	if not solids.is_empty():
		f *= _solid_calm(p)
	if not slabs.is_empty():
		f *= _slab_calm(p)
	for cz in calms:
		var cr := float(cz["r"])
		var dd := (p - (cz["c"] as Vector3)).length()
		if dd < cr:
			f *= lerpf(float(cz["min"]), 1.0, smoothstep(cr * 0.55, cr, dd))
	if level_y > -INF and not _in_hole(p):
		f *= clampf(absf(p.y - level_y) / LEVEL_FADE, LEVEL_ROLL, 1.0)
	var rough := _noise_big.get_noise_3dv(p) * amp_big + _noise_small.get_noise_3dv(p) * amp_small
	if crag_amp > 0.0:
		rough += _crag(p)
	return base(p) + rough * f


## Kohina vaimenee pilarin lähellä: muuten se voi kaventaa ohuen pilarin kaulaksi, joka on ruutua ohuempi ja taittuu verkossa (test_cave_mesh).
func _solid_calm(p: Vector3) -> float:
	var m := 99.0
	for s in solids:
		var sc: Vector3 = s["c"]
		if (p - sc).length() > float(s["maxr"]) + CALM_R + 0.5:
			continue
		if not bool(s["pillar"]):
			continue
		m = minf(m, segment_dist(p, s["a"], s["b"], float(s["rr"]), float(s["rr"])))
	return lerpf(CALM_MIN, 1.0, clampf(m / CALM_R, 0.0, 1.0)) if m < CALM_R else 1.0


## 0 tasaisen vyöhykkeen keskellä, 1 sen ulkopuolella (pehmeä reuna).
## Kumpareiden korkeus ruudukosta (bilineaarinen); ruudukon ulkopuolella suora laskenta.
func hill_height(x: float, z: float) -> float:
	if _hill_grid.is_empty():
		return _hill_exact(x, z)
	var fx := (x - _hg_min.x) / HILL_CELL
	var fz := (z - _hg_min.y) / HILL_CELL
	if fx < 0.0 or fz < 0.0 or fx >= _hg_n.x - 1 or fz >= _hg_n.y - 1:
		return _hill_exact(x, z)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i0 := iz * _hg_n.x + ix
	var a := lerpf(_hill_grid[i0], _hill_grid[i0 + 1], tx)
	var b := lerpf(_hill_grid[i0 + _hg_n.x], _hill_grid[i0 + _hg_n.x + 1], tx)
	return lerpf(a, b, tz)


func _bake_hills() -> void:
	_hg_min = Vector2(bounds_min.x, bounds_min.z) - Vector2(2, 2)
	_hg_n = Vector2i(int(ceil((bounds_max.x - bounds_min.x + 4.0) / HILL_CELL)) + 1, int(ceil((bounds_max.z - bounds_min.z + 4.0) / HILL_CELL)) + 1)
	_hill_grid.resize(_hg_n.x * _hg_n.y)
	for iz in _hg_n.y:
		for ix in _hg_n.x:
			_hill_grid[iz * _hg_n.x + ix] = _hill_exact(_hg_min.x + ix * HILL_CELL, _hg_min.y + iz * HILL_CELL)


## Kumpareiden yhteiskorkeus (x, z): gaussinen kohouma kiertyvällä soikiopohjalla, korkeutta vaihtelee kohina (ei kahta samanmuotoista rinnettä).
func _hill_exact(x: float, z: float) -> float:
	var hsum := 0.0
	for hl in hills:
		var c: Vector2 = hl["c"]
		var dx := x - c.x
		var dz := z - c.y
		var u := (dx * float(hl["cs"]) + dz * float(hl["sn"])) / float(hl["rx"])
		var v := (-dx * float(hl["sn"]) + dz * float(hl["cs"])) / float(hl["rz"])
		var q := u * u + v * v
		if q > 9.0:
			continue
		hsum += float(hl["h"]) * exp(-q)
	if hsum > 0.0:
		hsum *= 1.0 + 0.3 * _noise_big.get_noise_2d(x * 2.3 + 71.0, z * 2.3 - 13.0)
	return hsum


func flat_factor(p: Vector3) -> float:
	var f := 1.0
	for z in flats:
		var dd := Vector2(p.x, p.z).distance_to(z["c"])
		f = minf(f, smoothstep(float(z["r"]) * 0.7, float(z["r"]), dd))
	return f


## Lattian korkeus pisteen (x, z) kohdalla ylhäältä alas etsien; karkea askel tarkennetaan puolitushaulla (virhe alle 2 cm). -INF, jos ei löydy.
func floor_y(x: float, z: float, y_from: float, y_to: float, step: float = 0.25) -> float:
	# Kuten floor_y_ref, mutta harppaa kentän etäisyysarvon verran (kenttä on likimain etäisyys, joten 0,1 x |d| on turvallinen);
	# kallion ja ilman sisällä ei kuljeta 0,25 m askelin (r1:llä floor_y oli 14 ms, populate noin 15 s). Hakuikkunan alareuna (y_to) tutkitaan aina.
	var y := y_from
	var prev := y_from
	var was_air := false
	while true:
		var d := air(Vector3(x, y, z))
		if d < 0.0:
			was_air = true
			prev = y
		elif was_air:
			# pinta on välillä [y, prev]: prev on ilmaa, y kalliota
			var lo := y
			var hi := prev
			for _i in 12:
				var mid := (lo + hi) * 0.5
				if air(Vector3(x, mid, z)) < 0.0:
					hi = mid
				else:
					lo = mid
			return (lo + hi) * 0.5
		else:
			prev = y
		if y <= y_to:
			break
		y = maxf(y - maxf(step, absf(d) * 0.1), y_to)
	return -INF


func floor_y_ref(x: float, z: float, y_from: float, y_to: float, step: float = 0.25) -> float:
	var y := y_from
	var was_air := false
	while y >= y_to:
		var d := air(Vector3(x, y, z))
		if d < 0.0:
			was_air = true
		elif was_air:
			# pinta on välillä [y, y + step]: ylempi on ilmaa, alempi kalliota
			var lo := y
			var hi := y + step
			for _i in 9:
				var mid := (lo + hi) * 0.5
				if air(Vector3(x, mid, z)) < 0.0:
					hi = mid
				else:
					lo = mid
			return (lo + hi) * 0.5
		y -= step
	return -INF
