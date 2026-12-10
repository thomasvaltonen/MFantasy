extends SceneTree
## The shape of the dwarf city (area r4): the room plan and the cave carved for it (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md).
## Writes tools/city_cave.json, which tools/gen_regions.js puts into data/regions.json and world/city/dwarf_city.gd dresses with stonework.
## Run after changing the plan: godot --headless --path . -s tools/gen_city_cave.gd && node tools/gen_regions.js && godot ... -s tools/bake_sites.gd

## Ruin sites: [name, centre (x, floor, z), radius x, roof radius, radius z]
const SITES := [
	["gate", Vector3(-99, 0.0, -7.5), 20.0, 14.0, 17.0],
	["courtyard", Vector3(3.8, 0.0, -1.5), 27.9, 17.0, 23.4],
	["workshop", Vector3(-15, 0.0, 45.8), 24.3, 13.0, 18.9],
	["sanctuary", Vector3(9.8, 0.0, -66.8), 21.6, 19.0, 18.9],
	["throne", Vector3(48, 0.0, -17.2), 24.3, 16.0, 20.7],
	["treasure", Vector3(69, 0.0, 13.5), 16.2, 11.0, 14.4],
]
## Plain rooms: [centre (x, floor, z), radius x, roof radius, radius z, rock pillars]
const CAVES := [
	[Vector3(-51.8, 0.0, 0), 9.5, 6.0, 9.0, 2],
	[Vector3(-24, 0.0, 17.2), 9.5, 6.0, 9.0, 3],
	[Vector3(-13.5, 0.0, -45), 9.5, 6.0, 9.0, 4],
	[Vector3(-72.8, 0.0, -13.5), 9.5, 6.0, 9.0, 2],
	[Vector3(21.8, 0.0, -23.2), 9.5, 6.0, 9.0, 3],
	[Vector3(9.8, 0.0, -42.8), 9.5, 6.0, 9.0, 3],
	[Vector3(-45, 0.0, 36), 9.5, 6.0, 9.0, 3],
	[Vector3(32.2, 0.0, -48), 9.5, 6.0, 9.0, 3],
	[Vector3(37.5, 0.0, 45), 9.5, 6.0, 9.0, 4],
	[Vector3(-27.8, 0.0, 64.5), 9.5, 6.0, 9.0, 2],
	[Vector3(-27, 0.0, -63.8), 9.5, 6.0, 9.0, 3],
	[Vector3(4.5, 0.0, 64.5), 9.5, 6.0, 9.0, 2],
]
## What sets each plain room apart, in the order of CAVES.
const FEATURES := ["pool", "ledge", "leaning", "collapse", "pool", "ledge", "leaning", "collapse", "pool", "ledge", "leaning", "collapse"]
## Wide openings between rooms: [radius, two points (x, floor, z)]
const PASSAGES := [
	[4.8, [[-88.5, 0.0, -7.5], [-72.8, 0.0, -13.5]]],
	[4.8, [[-88.5, 0.0, -7.5], [-51.8, 0.0, 0]]],
	[3.8, [[-51.8, 0.0, 0], [-24, 0.0, 17.2]]],
	[3.8, [[-51.8, 0.0, 0], [-13.5, 0.0, -45]]],
	[3.8, [[-24, 0.0, 17.2], [3.8, 0.0, -1.5]]],
	[3.8, [[-24, 0.0, 17.2], [-13.5, 0.0, -45]]],
	[3.8, [[3.8, 0.0, -1.5], [48, 0.0, -17.2]]],
	[3.8, [[3.8, 0.0, -1.5], [-13.5, 0.0, -45]]],
	[3.8, [[48, 0.0, -17.2], [69, 0.0, 13.5]]],
	[3.8, [[-51.8, 0.0, 0], [-72.8, 0.0, -13.5]]],
	[3.8, [[-13.5, 0.0, -45], [-72.8, 0.0, -13.5]]],
	[3.8, [[3.8, 0.0, -1.5], [21.8, 0.0, -23.2]]],
	[3.8, [[48, 0.0, -17.2], [9.8, 0.0, -42.8]]],
	[3.8, [[21.8, 0.0, -23.2], [9.8, 0.0, -42.8]]],
	[3.8, [[-24, 0.0, 17.2], [-15, 0.0, 45.8]]],
	[3.8, [[-51.8, 0.0, 0], [-15, 0.0, 45.8]]],
	[3.8, [[-51.8, 0.0, 0], [-45, 0.0, 36]]],
	[3.8, [[-15, 0.0, 45.8], [-45, 0.0, 36]]],
	[3.8, [[21.8, 0.0, -23.2], [32.2, 0.0, -48]]],
	[3.8, [[9.8, 0.0, -42.8], [32.2, 0.0, -48]]],
	[3.8, [[3.8, 0.0, -1.5], [37.5, 0.0, 45]]],
	[3.8, [[37.5, 0.0, 45], [69, 0.0, 13.5]]],
	[3.8, [[32.2, 0.0, -48], [9.8, 0.0, -66.8]]],
	[3.8, [[9.8, 0.0, -42.8], [9.8, 0.0, -66.8]]],
	[3.8, [[9.8, 0.0, -66.8], [-27, 0.0, -63.8]]],
	[3.8, [[-13.5, 0.0, -45], [-27, 0.0, -63.8]]],
	[3.8, [[-15, 0.0, 45.8], [4.5, 0.0, 64.5]]],
	[3.8, [[-24, 0.0, 17.2], [4.5, 0.0, 64.5]]],
	[3.8, [[-45, 0.0, 36], [-27.8, 0.0, 64.5]]],
	[3.8, [[-15, 0.0, 45.8], [-27.8, 0.0, 64.5]]],
]
## Rock that has grown into a building: [point on the floor (x, floor, z), radius]. Walls near it are broken away.
const BITES := [
	[Vector3(-2.2, 0.0, -76.8), 5.0],
	[Vector3(62, 0.0, -5.2), 5.5],
	[Vector3(-31, 0.0, 54.8), 5.0],
	[Vector3(76, 0.0, 6.5), 4.0],
]
## Rock a building was built into and around: tilted blocks [centre, half size, rotation in degrees] that run into the cave roof or the floor.
## They stay just outside the walls, so only the facing stones give way to them.
const WRAPS := [
	# the workshop front: rock stands around both end piers and comes down from the roof onto the gallery
	[Vector3(-29.0, 5.0, 32.2), Vector3(1.6, 8.0, 1.8), Vector3(5, 25, -9)],
	[Vector3(-30.6, 1.0, 34.0), Vector3(2.0, 3.8, 2.0), Vector3(0, -8, 16)],
	[Vector3(-25.2, 11.0, 33.0), Vector3(1.9, 6.0, 1.6), Vector3(-6, -25, -22)],
	[Vector3(-21.8, 12.5, 33.4), Vector3(2.2, 5.5, 1.4), Vector3(6, 20, 30)],
	[Vector3(-3.6, 6.0, 31.8), Vector3(1.3, 9.0, 1.6), Vector3(-5, -20, 7)],
	[Vector3(-6.4, 11.5, 33.2), Vector3(1.5, 5.4, 1.4), Vector3(8, 10, -32)],
	# its west side and back, and the roof of the cave lying on the great chimney
	[Vector3(-33.8, 6.0, 52.5), Vector3(2.8, 9.0, 4.0), Vector3(0, 15, -8)],
	[Vector3(-23.0, 1.0, 58.4), Vector3(4.0, 5.5, 2.4), Vector3(-14, 8, 12)],
	[Vector3(-17.0, 10.0, 59.0), Vector3(4.5, 5.5, 2.6), Vector3(18, -12, -20)],
	[Vector3(-10.0, 0.5, 58.2), Vector3(2.8, 3.4, 2.2), Vector3(0, 30, -24)],
	[Vector3(-2.5, 17.5, 54.5), Vector3(3.2, 3.6, 3.2), Vector3(10, 35, 14)],
	[Vector3(1.8, 6.0, 56.6), Vector3(1.7, 11.0, 1.8), Vector3(-6, 20, 6)],
]
## Water in a deep cut that winds through the city (x, z). Bridges are built where a way crosses it.
const CHANNEL := [Vector2(-40, -84), Vector2(-35, -52), Vector2(-17, -27), Vector2(-14, -2), Vector2(-6, 18), Vector2(12, 33), Vector2(20, 56), Vector2(25, 82)]
## Old roads of the dwarfs, as chains of room middles (x, z).
const ROADS := [
	[Vector2(-88.5, -7.5), Vector2(-51.8, 0), Vector2(-24, 17.2), Vector2(3.8, -1.5), Vector2(48, -17.2), Vector2(69, 13.5)],
	[Vector2(3.8, -1.5), Vector2(-13.5, -45), Vector2(9.8, -42.8), Vector2(9.8, -66.8)],
	[Vector2(-24, 17.2), Vector2(-15, 45.8)],
]
## The vault's front: the east side of the treasure building. The vault itself is cut into a block of rock behind it.
const VAULT := Vector3(75.0, 0.0, 13.5)


func _initialize() -> void:
	var halls := []
	var slabs := []
	var solids := []
	var bores := []
	var pools := []
	for s in SITES:
		var c: Vector3 = s[1]
		halls.append({"center": [c.x, c.y + 4.0, c.z], "radii": [s[2], s[3], s[4]], "radius_low": 16.0 if s[0] == "gate" else 10.0})
	var gate: Vector3 = SITES[0][1]
	for x in [-19.0, 13.0]:   # the two sides of the chasm
		slabs.append({"center": [gate.x + x, gate.y - 9.0, gate.z], "half": [10.0, 9.0, 17.0]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in CAVES.size():
		var cv: Array = CAVES[i]
		var c: Vector3 = cv[0]
		halls.append({"center": [c.x, c.y + 2.5, c.z], "radii": [cv[1], cv[2], cv[3]], "radius_low": 7.0})
		var side := _free_side(c)
		var out := Vector3(cos(side), 0, sin(side))
		var across := Vector3(-out.z, 0, out.x)
		var turn := rad_to_deg(-atan2(out.z, out.x))
		if FEATURES[i] == "pool":
			pools.append(c + out * 2.5)
			bores.append({"kind": "hall", "center": [c.x + out.x * 2.5, c.y, c.z + out.z * 2.5], "radii": [3.8, 0.6, 3.8], "radius_low": 0.6})
		elif FEATURES[i] == "leaning":
			for k in 3:
				var at := c + out * (6.0 + k * 0.4) + across * (k - 1) * 3.2
				slabs.append({"center": [at.x, c.y + 2.0, at.z], "half": [0.7, 3.6 - k * 0.5, 1.3], "rot": [rng.randf_range(-14, 14), turn + rng.randf_range(-20, 20), rng.randf_range(18, 34)]})
		for j in (mini(int(cv[4]), 2) if FEATURES[i] == "collapse" else 0):
			var a: float = TAU * j / cv[4] + rng.randf()
			var r := rng.randf_range(0.8, 1.3)
			var spot := Vector2(c.x + cos(a) * cv[1] * 0.55, c.z + sin(a) * cv[3] * 0.55)
			var clear := true
			for p in PASSAGES:
				var near := Geometry2D.get_closest_point_to_segment(spot, Vector2(p[1][0][0], p[1][0][2]), Vector2(p[1][1][0], p[1][1][2]))
				clear = clear and near.distance_to(spot) > r + 1.8
			if clear:
				solids.append({"center": [spot.x, c.y + 3.0, spot.y], "radii": [r, 8.0, r]})
	for b in BITES:
		var c: Vector3 = b[0]
		solids.append({"center": [c.x, c.y + 1.0, c.z], "radii": [b[1] * 0.8, b[1] * 1.1, b[1] * 0.8]})
		solids.append({"center": [c.x + 1.5, c.y + b[1] * 1.3, c.z], "radii": [b[1] * 0.6, b[1], b[1] * 0.6]})
	for w in WRAPS:
		slabs.append({"center": _a(w[0]), "half": _a(w[1]), "rot": _a(w[2])})
	var tubes := []
	var ways := []
	for n in PASSAGES.size():
		var p: Array = PASSAGES[n]
		var a := Vector3(p[1][0][0], p[1][0][1], p[1][0][2])
		var b := Vector3(p[1][1][0], p[1][1][1], p[1][1][2])
		var lat: Vector3 = (b - a).cross(Vector3.UP).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var r: float = p[0]
		var kind: String = "wide" if r > 4.0 else ["bend", "crack", "low", "fallen"][n % 4]
		var pts := [a, a.lerp(b, 0.34), a.lerp(b, 0.66), b]
		var radii := [r, r, r, r]
		match kind:
			"bend":
				pts[1] += lat * 4.0
				pts[2] += lat * 2.0
			"crack":
				pts[1] += lat * 1.5
				pts[2] -= lat * 1.5
				radii = [3.8, 2.6, 2.6, 3.8]
			"low":
				radii = [3.0, 2.8, 2.8, 3.0]
			"fallen":
				radii = [3.8, 4.5, 4.5, 3.8]
		ways.append([r, kind, pts])
		tubes.append(_tube(pts, radii, Vector3.ZERO))
		if kind == "crack":   # a tall slit above the narrow middle
			tubes.append(_tube([pts[1], pts[2]], [1.9, 1.9], Vector3.UP * 3.4))
		elif kind == "low":   # a second low tube beside the first
			tubes.append(_tube([pts[0], pts[1] + lat * 3.4, pts[2] + lat * 3.4, pts[3]], radii, Vector3.ZERO))
	for i in CHANNEL.size() - 1:
		bores.append({"kind": "tube", "points": [[CHANNEL[i].x, -3.2, CHANNEL[i].y], [CHANNEL[i + 1].x, -3.2, CHANNEL[i + 1].y]], "radius": [4.9, 4.9]})
	var decks := _crossings(ways)
	for d in decks:
		for end in [-0.5, 0.5]:   # solid ground under both ends of the deck
			var at: Vector3 = d[0] + d[1] * (d[2] * end)
			slabs.append({"center": [at.x, at.y - 1.6, at.z], "half": [1.6, 1.55, 2.6], "rot": [0, rad_to_deg(atan2(-d[1].z, d[1].x)), 0]})
	# the rock behind the treasure building, and the vault cut into it (boxes as world/ruin_vault.gd expects them, its +z turned to +x)
	slabs.append({"center": [VAULT.x + 15.5, 3.0, VAULT.z], "half": [14.8, 6.5, 9.0]})
	for box in [[3.3, 1.9, 3.3, 1.6], [9.8, 2.2, 4.2, 4.2], [15.05, 1.9, 2.0, 1.6], [21.3, 2.5, 5.2, 4.2]]:   # [along, half height, half length, half width]
		bores.append({"kind": "box", "center": [VAULT.x + box[0], box[1] + 0.2, VAULT.z], "half": [box[2], box[1], box[3]]})
	var keep := []   # rock stays smooth where buildings stand
	for s in [[0, 17.0], [3, 16.0], [4, 18.0], [5, 10.0]]:   # not the workshop: it is built into jagged rock
		keep.append([SITES[s[0]][1].x, SITES[s[0]][1].z, s[1]])
	keep.append([VAULT.x + 15.0, VAULT.z, 18.0])
	var areas := []   # loose things appear only in the plain rooms, never in a building, the water or the chasm
	for h in halls.slice(SITES.size()):
		areas.append(h.duplicate(true))
	var cave := {"seed": 5521, "cell": 0.8, "chunk": 32, "halls": halls, "tubes": tubes, "slabs": slabs, "solids": solids, "bores": bores, "pits": [], "areas": areas,
		"calm": [{"center": [VAULT.x + 15.0, 2.0, VAULT.z], "radius": 17.0, "min": 0.03}],
		"level": {"y": 0.0, "holes": [[gate.x - 9.0, gate.z - 19.0, gate.x + 3.0, gate.z + 19.0]]},
		"crags": {"amp": 1.0, "step": 2.8, "above": 0.9, "freq": 0.2, "keep": keep},
		"noise": {"amp_big": 1.4, "amp_small": 0.3, "freq_big": 0.055, "freq_small": 0.2},
		"bounds": {"min": [-130.0, -14.0, -92.0], "max": [112.0, 28.0, 82.0]},
		"look": {"floor": [0.25, 0.235, 0.22], "wall": [0.2, 0.2, 0.205], "ceil": [0.13, 0.135, 0.15], "accent": [0.55, 0.56, 0.6],
			"contrast": 0.8, "crack_amount": 0.08, "strata": 0.35, "pattern_scale": 0.16, "facet": 0.85}}
	var city := {
		"sites": SITES.map(func(s: Array) -> Array: return [s[0], _a(s[1]), s[2], s[3], s[4]]),
		"caves": range(CAVES.size()).map(func(i: int) -> Array: return [_a(CAVES[i][0]), FEATURES[i], _free_side(CAVES[i][0])]),
		"passages": PASSAGES.map(func(p: Array) -> Array: return [p[0], p[1]]),
		"roads": ROADS.map(func(r: Array) -> Array: return r.map(func(v: Vector2) -> Array: return [v.x, v.y])),
		"channel": CHANNEL.map(func(v: Vector2) -> Array: return [v.x, v.y]),
		"ways": ways.map(func(w: Array) -> Array: return [w[0], w[1], w[2].map(func(v: Vector3) -> Array: return _a(v))]),
		"decks": decks.map(func(d: Array) -> Array: return [_a(d[0]), _a(d[1]), d[2]]),
		"pools": pools.map(func(v: Vector3) -> Array: return _a(v)),
		"vault": _a(VAULT),
	}
	var f := FileAccess.open("res://tools/city_cave.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"cave": cave, "city": city}))
	f.close()
	print("tools/city_cave.json written: %d bridges, %d pools" % [decks.size(), pools.size()])
	quit()


func _a(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


func _tube(pts: Array, radii: Array, lift: Vector3) -> Dictionary:
	var points := []
	for i in pts.size():
		var q: Vector3 = pts[i] + lift
		points.append([q.x, q.y + radii[i] - 1.6, q.z])
	return {"points": points, "radius": radii}


## The direction from a room's middle that is furthest from every passage leaving it.
func _free_side(c: Vector3) -> float:
	var taken := []
	for p in PASSAGES:
		for k in 2:
			if Vector2(p[1][k][0] - c.x, p[1][k][2] - c.z).length() < 0.5:
				taken.append(atan2(p[1][1 - k][2] - c.z, p[1][1 - k][0] - c.x))
	var best := 0.0
	var room := -1.0
	for i in 36:
		var a := TAU * i / 36.0
		var near := 9.0
		for t in taken:
			near = minf(near, absf(wrapf(a - t, -PI, PI)))
		if near > room:
			room = near
			best = a
	return best


## Where the ways cross the water: [middle of the deck, direction of the way, deck length].
func _crossings(ways: Array) -> Array:
	var found := []
	for w in ways:
		var pts: Array = w[2]
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			for k in CHANNEL.size() - 1:
				var hit: Variant = Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), CHANNEL[k], CHANNEL[k + 1])
				if hit == null or found.any(func(f: Array) -> bool: return Vector2(f[0].x, f[0].z).distance_to(hit) < 7.0):
					continue
				var h: Vector2 = hit
				var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
				var flow: Vector2 = (CHANNEL[k + 1] - CHANNEL[k]).normalized()
				var slant := maxf(absf(Vector2(dir.x, dir.z).cross(flow)), 0.45)
				var y := a.y + (b.y - a.y) * Vector2(a.x, a.z).distance_to(h) / Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
				found.append([Vector3(h.x, y, h.y), dir, 9.0 / slant + 3.5])
	return found
