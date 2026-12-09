class_name OpenLayout
extends RefCounted
## Open world geography (data/openworld.json): a pure function from world (x, z) to ground height, plus the queries that
## placement needs (roads, water, forest). Everything is precomputed in setup(), so worker threads may call it freely.

const VALLEY_BLEND := 45.0
const STRIP_BLEND := 45.0
const RIM := 130.0
const ROAD_HALF := 3.0
const ROAD_BLEND := 11.0
const BIN := 32.0
const EDGE_STEP := 4.0

var data: Dictionary
var bounds: Rect2
var base := 14.0
var water_y := 11.0
var strip: ForestRoute
var strip_pos := Vector3.ZERO   ## strip.position copied: node properties are main thread only
var valley := Rect2(-70, -70, 156.8, 156.8)
var roads: Array = []        ## [{id, kind, points: PackedVector3Array}] (resolved world points)
var rivers: Array = []       ## [{width, bank, points: PackedVector2Array}]
var bridges: Array = []      ## [{center: Vector3, dir: Vector2, length: float}]

var _edge := {}              ## "n"/"s"/"w"/"e" -> PackedFloat32Array of valley border heights
var _segments: Array = []    ## [a: Vector3, b: Vector3]
var _road_bins := {}         ## Vector2i -> PackedInt32Array of segment indices
var _coast := PackedVector2Array()   ## (z, x) in rising z
var _mountains: Array = []   ## [c: Vector2, r, h]
var _flats: Array = []       ## [c: Vector2, r, blend, y]
var _noise := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _patch := FastNoiseLite.new()


func setup(p_data: Dictionary, seed_v: int, p_strip: ForestRoute, p_valley: Rect2, edge_floor: Callable) -> void:
	data = p_data
	strip = p_strip
	strip_pos = strip.position if strip != null else Vector3.ZERO
	valley = p_valley
	var b: Array = data["bounds"]
	bounds = Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	base = strip_pos.y if strip != null else 14.0
	water_y = base + float(data["water_y"])
	_noise.seed = seed_v
	_noise.frequency = 0.011
	_ridge.seed = seed_v + 11
	_ridge.frequency = 0.018
	_ridge.fractal_octaves = 3
	_patch.seed = seed_v + 23
	_patch.frequency = 0.03
	for c in data["coast"]:
		_coast.append(Vector2(float(c[0]), float(c[1])))
	for m in data["mountains"]:
		_mountains.append([_v2(m["c"]), float(m["r"]), float(m["h"])])
	for f in data["flats"]:
		_flats.append([_v2(f["c"]), float(f["r"]), float(f["blend"]), float(f["y"])])
	for r in data["rivers"]:
		var pts := PackedVector2Array()
		for p in r["points"]:
			pts.append(_v2(p))
		rivers.append({"width": float(r["width"]), "bank": float(r["bank"]), "points": pts})
	_sample_valley(edge_floor)
	_resolve_roads()
	_resolve_bridges()


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Valley border heights: the surface starts exactly where the cave field ground ends.
func _sample_valley(edge_floor: Callable) -> void:
	var n := int(ceil(valley.size.x / EDGE_STEP)) + 1
	for side in ["n", "s", "w", "e"]:
		var hs := PackedFloat32Array()
		var prev := base
		for i in n:
			var t := minf(float(i) * EDGE_STEP, valley.size.x)
			var p := Vector2.ZERO
			match side:
				"n": p = Vector2(valley.position.x + t, valley.position.y + 0.4)
				"s": p = Vector2(valley.position.x + t, valley.end.y - 0.4)
				"w": p = Vector2(valley.position.x + 0.4, valley.position.y + t)
				"e": p = Vector2(valley.end.x - 0.4, valley.position.y + t)
			var y: float = edge_floor.call(p.x, p.y) if edge_floor.is_valid() else base
			if y == -INF:
				y = prev
			prev = y
			hs.append(y)
		_edge[side] = hs


func _valley_edge(q: Vector2) -> float:
	var d := [q.y - valley.position.y, valley.end.y - q.y, q.x - valley.position.x, valley.end.x - q.x]
	var best := 0
	for i in 4:
		if d[i] < d[best]:
			best = i
	var side: String = ["n", "s", "w", "e"][best]
	var t := (q.x - valley.position.x) if best < 2 else (q.y - valley.position.y)
	var hs: PackedFloat32Array = _edge[side]
	var f := clampf(t / EDGE_STEP, 0.0, float(hs.size() - 1))
	var i0 := int(f)
	return lerpf(hs[i0], hs[mini(i0 + 1, hs.size() - 1)], f - float(i0))


func _point(p: Variant) -> Vector3:
	if p is Dictionary:
		var sp: Array = p["strip"]
		var x := float(sp[0])
		var z := strip.path_z(x) + float(sp[1])
		var off: float = float(p.get("y", INF))
		var y := base + off if off != INF else base + strip.height_at(x, z)
		return Vector3(x + strip_pos.x, y, z + strip_pos.z)
	var a: Array = p
	var q := Vector2(float(a[0]), float(a[1]))
	var h := base + float(a[2]) if a.size() > 2 else _land(q.x, q.y)
	return Vector3(q.x, maxf(h, water_y + 1.2), q.y)


func _resolve_roads() -> void:
	for r in data["roads"]:
		var pts := PackedVector3Array()
		for p in r["points"]:
			if p is Dictionary and strip == null:
				continue
			pts.append(_point(p))
		roads.append({"id": str(r["id"]), "kind": str(r["kind"]), "points": pts})
		for i in pts.size() - 1:
			var si := _segments.size()
			_segments.append([pts[i], pts[i + 1]])
			var lo := Vector2(minf(pts[i].x, pts[i + 1].x), minf(pts[i].z, pts[i + 1].z)) - Vector2.ONE * ROAD_BLEND
			var hi := Vector2(maxf(pts[i].x, pts[i + 1].x), maxf(pts[i].z, pts[i + 1].z)) + Vector2.ONE * ROAD_BLEND
			for bx in range(floori(lo.x / BIN), floori(hi.x / BIN) + 1):
				for bz in range(floori(lo.y / BIN), floori(hi.y / BIN) + 1):
					var k := Vector2i(bx, bz)
					var list: PackedInt32Array = _road_bins.get(k, PackedInt32Array())
					list.append(si)
					_road_bins[k] = list


func road(id: String) -> Dictionary:
	for r in roads:
		if r["id"] == id:
			return r
	return {}


## Bridges stand where a road crosses a river. The deck height is the road height on the two banks.
func _resolve_bridges() -> void:
	for b in data["bridges"]:
		var rd := road(str(b["road"]))
		var river: Dictionary = rivers[int(b["river"])]
		if rd.is_empty():
			continue
		var pts: PackedVector3Array = rd["points"]
		var rp: PackedVector2Array = river["points"]
		var found := false
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z)
			var c := Vector2(pts[i + 1].x, pts[i + 1].z)
			for k in rp.size() - 1:
				var hit: Variant = Geometry2D.segment_intersects_segment(a, c, rp[k], rp[k + 1])
				if hit == null:
					continue
				var at: Vector2 = hit
				var dir := (c - a).normalized()
				# a road may cross at a slant: each end reaches until it is clear of the carved bank
				var half := float(river["width"]) + float(river["bank"]) + 1.5
				var clear := float(river["width"]) + float(river["bank"]) + 0.5
				for step in 30:
					var low := false
					for sgn: float in [-1.0, 1.0]:
						var q: Vector2 = at + dir * half * sgn
						var nearest := INF
						for j in rp.size() - 1:
							nearest = minf(nearest, q.distance_to(Geometry2D.get_closest_point_to_segment(q, rp[j], rp[j + 1])))
						low = low or nearest < clear
					if not low:
						break
					half += 1.0
				var t := a.distance_to(at) / maxf(a.distance_to(c), 0.001)
				var y := lerpf(pts[i].y, pts[i + 1].y, t)
				bridges.append({"center": Vector3(at.x, y, at.y), "dir": dir, "length": half * 2.0})
				found = true
				break
			if found:
				break


## Land without roads and water: noise, mountains, rim, hollows, fen, coast and authored flats.
func _land(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := base + _noise.get_noise_2d(x, z) * float(data["noise_amp"]) + 0.4
	for m in _mountains:
		var d := p.distance_to(m[0])
		if d < m[1]:
			var k: float = 1.0 - d / float(m[1])
			var crag := 1.0 - absf(_ridge.get_noise_2d(x, z))
			h += float(m[2]) * pow(k, 1.55) * (0.62 + 0.62 * crag * crag)
	for r in data["rough"]:
		var d := p.distance_to(_v2(r["c"]))
		if d < float(r["r"]):
			var k := smoothstep(0.0, 0.45, 1.0 - d / float(r["r"]))
			var ridge := 1.0 - absf(_ridge.get_noise_2d(x * 1.7 + 300.0, z * 1.7))
			h += float(r["amp"]) * k * (ridge * ridge * ridge - 0.3)
	# the rim of the map rises into mountains, except toward the sea
	var edge := minf(minf(x - bounds.position.x, z - bounds.position.y), bounds.end.y - z)
	if edge < RIM:
		var k := 1.0 - clampf(edge / RIM, 0.0, 1.0)
		var land_side := 1.0 - smoothstep(_coast_x(z) - 220.0, _coast_x(z) - 40.0, x)
		h += k * k * (55.0 + 40.0 * (1.0 - absf(_ridge.get_noise_2d(x, z)))) * land_side
	for ho in data["hollows"]:
		var d := p.distance_to(_v2(ho["c"]))
		if d < float(ho["r"]):
			h -= float(ho["depth"]) * smoothstep(0.0, 0.6, 1.0 - d / float(ho["r"]))
	var fen: Dictionary = data["fen"]
	var fd := p.distance_to(_v2(fen["c"]))
	if fd < float(fen["r"]):
		var wet := water_y - 0.12 + _patch.get_noise_2d(x * 1.6, z * 1.6) * 1.1
		h = lerpf(h, wet, smoothstep(0.0, 0.35, 1.0 - fd / float(fen["r"])))
	var cx := _coast_x(z)
	if x > cx - 45.0:
		h = lerpf(h, water_y + 0.7, smoothstep(cx - 45.0, cx - 6.0, x))
		if x > cx - 6.0:
			h = lerpf(water_y + 0.7, water_y - 7.0, smoothstep(cx - 6.0, cx + 28.0, x))
	for f in _flats:
		var d := p.distance_to(f[0])
		if d < f[1] + f[2]:
			h = lerpf(base + f[3], h, smoothstep(f[1], f[1] + f[2], d))
	return h


func _coast_x(z: float) -> float:
	if z <= _coast[0].x:
		return _coast[0].y
	for i in _coast.size() - 1:
		if z <= _coast[i + 1].x:
			return lerpf(_coast[i].y, _coast[i + 1].y, (z - _coast[i].x) / (_coast[i + 1].x - _coast[i].x))
	return _coast[_coast.size() - 1].y


func coast_x(z: float) -> float:
	return _coast_x(z)


## Nearest road: [distance, road height there]. Distance is 1000 when nothing is close.
func road_at(x: float, z: float) -> Vector2:
	var list: Variant = _road_bins.get(Vector2i(floori(x / BIN), floori(z / BIN)))
	var best := 1000.0
	var y := 0.0
	if list != null:
		var p := Vector2(x, z)
		for si in (list as PackedInt32Array):
			var a: Vector3 = _segments[si][0]
			var b: Vector3 = _segments[si][1]
			var a2 := Vector2(a.x, a.z)
			var ab := Vector2(b.x, b.z) - a2
			var t := clampf((p - a2).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			var d := p.distance_to(a2 + ab * t)
			if d < best:
				best = d
				y = lerpf(a.y, b.y, t)
	return Vector2(best, y)


## Distance to the nearest river bed edge or lake shore (negative inside the water).
func water_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := INF
	for r in rivers:
		var pts: PackedVector2Array = r["points"]
		for i in pts.size() - 1:
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])) - float(r["width"])
			best = minf(best, d)
	for l in data["lakes"]:
		best = minf(best, p.distance_to(_v2(l["c"])) - float(l["r"]))
	return best


func height(x: float, z: float) -> float:
	var h := _land(x, z)
	var rd := road_at(x, z)
	if rd.x < ROAD_BLEND:
		h = lerpf(rd.y, h, smoothstep(ROAD_HALF, ROAD_BLEND, rd.x))
	var p := Vector2(x, z)
	for r in rivers:
		var pts: PackedVector2Array = r["points"]
		var w := float(r["width"])
		var bank := float(r["bank"])
		var d := INF
		for i in pts.size() - 1:
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])))
		if d < w + bank:
			var bed := water_y - 1.7 + smoothstep(w * 0.55, w, d) * 0.9
			h = minf(h, lerpf(bed, h, smoothstep(w - 0.5, w + bank, d)))
	for l in data["lakes"]:
		var r := float(l["r"])
		var d := p.distance_to(_v2(l["c"]))
		if d < r + 16.0:
			var bed := water_y - 2.8 + smoothstep(r * 0.5, r, d) * 2.0
			h = minf(h, lerpf(bed, h, smoothstep(r - 2.0, r + 16.0, d)))
	var dv := p.distance_to(p.clamp(valley.position, valley.end))
	if dv < VALLEY_BLEND:
		h = lerpf(_valley_edge(p.clamp(valley.position, valley.end)), h, smoothstep(0.0, VALLEY_BLEND, dv))
	if strip != null:
		var s := strip_sample(x, z)
		if s.x < STRIP_BLEND:
			h = lerpf(s.y, h, smoothstep(0.0, STRIP_BLEND, s.x))
	return h


## [distance outside the forest road strip (0 inside), strip ground height at the nearest strip point]
func strip_sample(x: float, z: float) -> Vector2:
	var lx := x - strip_pos.x
	var lz := z - strip_pos.z
	var cx := clampf(lx, 0.0, strip.length)
	var pz := strip.path_z(cx)
	var off := lz - pz
	var coff := clampf(off, -strip.half_w, strip.half_w)
	var d := Vector2(lx - cx, off - coff).length()
	if d >= STRIP_BLEND:
		return Vector2(d, 0.0)
	return Vector2(d, strip_pos.y + strip.height_at(cx, pz + coff))


## True where the valley cave field or the forest road strip already own the ground (shrunk by `inset` metres).
func owned_elsewhere(x: float, z: float, inset: float) -> bool:
	if x > valley.position.x + inset and x < valley.end.x - inset and z > valley.position.y + inset and z < valley.end.y - inset:
		return true
	if strip == null:
		return false
	var lx := x - strip_pos.x
	if lx < inset - strip.start_overlap or lx > strip.length - inset:
		return false
	return absf(z - strip_pos.z - strip.path_z(maxf(lx, 0.0))) < strip.half_w - inset


## 0..1 forest cover.
func forest(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 0.0
	for f in data["forests"]:
		var d := p.distance_to(_v2(f["c"]))
		var r := float(f["r"])
		if d < r * 1.15:
			best = maxf(best, 1.0 - smoothstep(r * 0.7, r * 1.15, d + _patch.get_noise_2d(x, z) * 40.0))
	return best


## 0..1 broken rocky ground (crags).
func rocky(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 0.0
	for r in data["rough"]:
		var d := p.distance_to(_v2(r["c"]))
		best = maxf(best, 1.0 - smoothstep(float(r["r"]) * 0.6, float(r["r"]), d))
	return best


func in_fen(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(_v2(data["fen"]["c"])) < float(data["fen"]["r"])


## Inside a walled or trodden place: no wild grass.
func trodden(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	for s in data["structures"]:
		if str(s["kind"]) in ["capital", "stronghold"] and p.distance_to(_v2(s["at"])) < float(s["radius"]):
			return true
	return false


## Placement guard: keep trees and rocks off roads, water, settlements and authored spots.
func clear_spot(x: float, z: float, road_margin: float, water_margin: float) -> bool:
	if road_at(x, z).x < road_margin or water_dist(x, z) < water_margin or x > _coast_x(z) - 12.0:
		return false
	var p := Vector2(x, z)
	for f in _flats:
		if p.distance_to(f[0]) < f[1] + 2.0:
			return false
	for list in [data["sites"], data["encounters"]]:
		for id in list:
			if p.distance_to(_v2(list[id]["position"])) < float(list[id]["clearance"]):
				return false
	for s in data["structures"]:
		if p.distance_to(_v2(s["at"])) < float(s.get("radius", 8.0)) + 7.0:
			return false
	return true
