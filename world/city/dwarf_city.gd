class_name DwarfCity
extends Node3D
## The dead dwarf city of area r4 (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md): stonework, water, bridges, the old roads and the
## carvings, placed on the cave that tools/world/gen_city_cave.gd shaped. The plan comes from the area data (`def.city`).
## The city adds no light of its own: it is as dark as the rest of the cave (user 11.12.2026).

const FALL_Y := -3.2   # below this the player is in the water or the chasm and is carried back to solid ground
const HISTORY_XP := 40.0   # for having read every carving
## Floors of the buildings and their porches (x, z, width, depth): the loose road stones and paving stay outside them.
const INDOORS: Array[Rect2] = [Rect2(-29.5, 31.0, 27.0, 23.5), Rect2(-1.7, -76.3, 23.0, 19.0), Rect2(34.5, -28.7, 27.0, 23.0), Rect2(61.5, 7.0, 14.0, 13.0)]
## What the carvings tell, in reading order from the gate inwards: [id, title, what is seen, what a trained eye adds, story mark]
## A carving with a story mark shows its last line to anyone and is remembered, so it can be told to someone later.
const HISTORY := [
	["gate", "Carving at the gate", "Dwarfs lay down their axes before an open gate. Above them: the first hall of the diggers.", "Beneath, one line cut deeper than the rest: no stranger passes armed."],
	["court", "Carving in the courtyard", "Three rulers stand side by side. The first holds a pick, the second a hammer.", "The third has no face. The stone was left smooth on purpose."],
	["throne", "The long relief", "The diggers go down, hall under hall, until the floor of the deepest one breaks open and something long and bright comes up through it. They flee upwards and close the city behind them.", "At the end, three marks over a door: a hammer, a closed eye, a smooth face. Beneath them one small figure comes back alone, and the guardians kneel to it."],
	["workshop", "Carving over the work stands", "Hands shape a figure, set a word in its chest and send it to stand at a door.", "The last mark is a single command: let nothing through. No word to end it was ever cut."],
	["sanctuary", "The list of names", "Row after row of names, each with a small mark for those who left.", "The rows stop partway across the wall, in the middle of a name."],
	["edge", "Scratches by the way out", "Many feet, drawn small, all going one way.", "One figure is drawn alone, facing a guardian that raises its arm against it."],
	["vault", "Carving beside the treasure house", "Chests carried in, a door closed, two guardians turned to face whoever comes.", "One thing was not left here. It is shown apart, and only a dwarf's hand is drawn reaching for it.", "heirloom_hint"],
]
## [history id, x, z, yaw, width]
const PANELS := [
	["gate", -84.0, 0.0, -PI * 0.5, 3.6], ["edge", -15.1, 22.3, -2.09, 3.0], ["throne", 45.0, -7.2, PI, 9.0], ["vault", 72.0, 10.2, 0.0, 3.6],
	["sanctuary", 0.0, -71.0, PI * 0.5, 4.6], ["workshop", -5.4, 43.0, -PI * 0.5, 4.6], ["court", -5.1, 15.5, PI * 0.5, 3.4],
]

## Decorative friezes, each where a dressed wall belongs: [x, z, yaw, scene]. The width is FRIEZE_W.
const FRIEZE_W := 3.8
const FRIEZES := [
	[-54.1, -8.5, 0.26, "frieze_diggers"],    # First Square: the walls were dressed to shoulder height
	[11.8, -23.2, 1.57, "frieze_diggers"],    # Carvers' Yard: the one finished face
	[1.3, -42.8, 1.57, "frieze_knots"],       # Procession Way, beside the way and facing it
	[37.5, 53.0, PI, "frieze_knots"],         # behind the Still Pool
	[-31.0, -70.7, 0.52, "frieze_knots"],     # North Reach: the builders' boundary mark
]
## Waymarker pillars where the roads leave a junction: [from, towards (room middles on a road), metres along, side, height]
const MARKERS := [
	[Vector2(-51.8, 0.0), Vector2(-24.0, 17.2), 8.0, -1.0, 3.2],
	[Vector2(-24.0, 17.2), Vector2(3.8, -1.5), 7.0, 1.0, 3.2],
	[Vector2(-24.0, 17.2), Vector2(-15.0, 45.8), 7.0, -1.0, 2.6],
	# the procession way: pairs closing on the sanctuary door
	[Vector2(9.8, -42.8), Vector2(9.8, -66.8), 2.0, -1.0, 2.4], [Vector2(9.8, -42.8), Vector2(9.8, -66.8), 2.0, 1.0, 2.4],
	[Vector2(9.8, -42.8), Vector2(9.8, -66.8), 7.5, -1.0, 2.4], [Vector2(9.8, -42.8), Vector2(9.8, -66.8), 7.5, 1.0, 2.4],
]
## Paved forecourts before the main doors (x, z, width, depth).
const APRONS: Array[Rect2] = [Rect2(28.5, -20.8, 6.0, 7.2), Rect2(-16.6, 30.0, 7.2, 6.0), Rect2(6.2, -57.2, 7.2, 5.0), Rect2(56.5, 11.2, 5.0, 4.6)]
const COURT_PAVED := 10.5   # the courtyard is paved this far round its middle

var region: Region
var plan: Dictionary
var _rng := RandomNumberGenerator.new()
var _loose: DwarfMasonry   # stonework placed in world coordinates (paving, kerbs, rubble)
var _safe := Vector3.ZERO
var _water_mat: StandardMaterial3D
var sites := {}            ## the great buildings' places (from the area data)
var _keep_out: Array[Vector3] = []


static func spawn(r: Region) -> void:
	if not r.def.has("city"):
		return
	var city := DwarfCity.new()
	city.name = "DwarfCity"
	city.region = r
	city.plan = r.def["city"]
	r.add_child(city)


## Circles (x, z, radius) where nothing random may land: the water.
static func keep_out(def: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var city: Dictionary = def.get("city", {})
	var ch: Array = city.get("channel", [])
	for i in ch.size() - 1:
		var a := Vector2(ch[i][0], ch[i][1])
		var b := Vector2(ch[i + 1][0], ch[i + 1][1])
		var n := maxi(int(a.distance_to(b) / 3.0), 1)
		for k in n + 1:
			var q := a.lerp(b, float(k) / n)
			out.append(Vector3(q.x, q.y, 5.5))
	for p in city.get("pools", []):
		out.append(Vector3(p[0], p[2], 4.2))
	return out


func _ready() -> void:
	_rng.seed = 7
	_loose = _kit(Vector3.ZERO, 0.0)
	for s in plan["sites"]:
		sites[s[0]] = _v(s[1])
	_kit(sites["gate"] + Vector3(17.0, 0, 0), -PI * 0.5).build_gate()   # its front faces the way in
	_kit(sites["courtyard"], 0.0).build_courtyard()
	# the builders keep the coordinates of the approved grey layout
	var forge := _kit(sites["workshop"] - Vector3(0, 0, 52), 0.0)
	forge.build_workshop()
	_kit(sites["sanctuary"] - Vector3(0, 0, -52), 0.0).build_sanctuary()
	_kit(sites["throne"] - Vector3(56, 0, 0), 0.0).build_throne_hall()
	_kit(sites["treasure"] - Vector3(94, 0, 0), 0.0).build_treasure_room()
	_kit(sites["throne"] + Vector3(10.0, 0, 0), -PI * 0.5).build_throne()   # at the end of the hall's long axis
	_panels()
	_water()
	_bridges()
	_roads()
	_supports(sites)
	_friezes()
	_markers()
	_rubble()
	_remains(sites)
	for kit in get_children():
		if kit is DwarfMasonry:
			(kit as DwarfMasonry).combine(32.0 if kit == _loose else 0.0)
	_keep_out = keep_out(region.def)
	if not Wyrm.slain() and not DeepSeal.sealed() and not region.decor_only:
		Wyrm.spawn(self, region, Vector3(-27.8, 0.0, 64.5))   # the Delver, under the city (actors/enemies/wyrm.gd)
	_trials()
	_caches()


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## Open ground the Delver can come up through (actors/enemies/wyrm.gd): not the dwarves' dressed stone (inside the buildings, the paved
## courtyard and forecourts), not the water and its banks, not a raised deck or bridge; only the old floor of the cave at the city's level.
func diggable(p: Vector3) -> bool:
	if is_nan(p.y) or p.y < -0.8 or p.y > 1.2:
		return false
	if _indoors(p.x, p.z) or _at_pool(p.x, p.z):
		return false
	var court: Vector3 = sites.get("courtyard", Vector3.INF)
	if court != Vector3.INF and Vector2(p.x - court.x, p.z - court.z).length() < COURT_PAVED + 1.0:
		return false
	if APRONS.any(func(r: Rect2) -> bool: return r.grow(0.5).has_point(Vector2(p.x, p.z))):
		return false
	for k in _keep_out:
		if Vector2(p.x - k.x, p.z - k.y).length() < k.z:
			return false
	return true


## The three Trials of the Heir (world/city/heir_trials.gd), one in each of the great buildings.
func _trials() -> void:
	var hammer := TrialStrength.new()
	hammer.name = "TrialStrength"
	hammer.spots = [Vector3(-17.0, 0, 41.0), Vector3(-12.0, 0, 40.5), Vector3(-14.5, 0, 45.5)]
	add_child(hammer)
	var runes := TrialLore.new()
	runes.name = "TrialLore"
	runes.spots = [Vector3(51.5, 0, -20.4), Vector3(51.5, 0, -17.2), Vector3(51.5, 0, -14.0)]
	runes.yaw = -PI * 0.5
	add_child(runes)
	var quiet := TrialShadow.new()
	quiet.name = "TrialShadow"
	var keep_clear := [Vector3(4.3, -62.8, 1.2), Vector3(15.3, -62.8, 1.2), Vector3(4.3, -68.8, 1.2), Vector3(15.3, -68.8, 1.2),
		Vector3(12.4, -61.8, 2.2), Vector3(1.4, -61.8, 1.8), Vector3(18.2, -61.8, 1.8), Vector3(1.4, -70.4, 1.8), Vector3(18.2, -70.4, 1.8),
		Vector3(0.7, -59.8, 1.0), Vector3(18.9, -59.8, 1.0), Vector3(0.7, -72.3, 1.0), Vector3(18.9, -72.3, 1.0)]
	for row in 7:
		for col in 10:
			var p := Vector3(1.6 + col * 1.8, 0.0, -59.6 - row * 1.8)
			if keep_clear.any(func(k: Vector3) -> bool: return Vector2(p.x - k.x, p.z - k.y).length() < k.z):
				continue
			quiet.slabs.append(p)
	quiet.doors = [Vector3(9.8, 0, -57.8), Vector3(-1.2, 0, -66.8), Vector3(20.8, 0, -66.8)]
	quiet.altar = Vector3(9.8, 1.2, -71.0)
	quiet.altar_top = Vector3(9.8, 0.5 / DwarfMasonry.HEIGHT + 1.42, -72.8)   # on the dais (_t(0.5)), on top of the altar
	add_child(quiet)


## The city's hiding places (world/city/city_cache.gd), each built into the stonework: a loose stone in the plinth under the carving by the
## way out, the stone with the leavers' mark under the list of names (answers only someone who has read the list), a drain flag in the
## courtyard. The imps' plunder is placed by their hearth (world/dens/den_fissures.gd).
func _caches() -> void:
	for p in PANELS:   # a plinth course under the carved panels that carry a hiding place
		if p[0] in ["edge", "sanctuary"]:
			HeirTrials.block(self, Vector3(p[1], 0.34, p[2]), Vector3(float(p[4]), 0.68, 0.4), DwarfMasonry.TRIM, p[3])
	if region.decor_only:
		return
	await HeirTrials.physics_ready(self)
	for p in PANELS:
		var turn := Basis(Vector3.UP, p[3])
		var side := 0.22 if p[0] == "edge" else -0.44   # in the sanctuary, the free end between the sarcophagus and the pillar
		var at: Vector3 = Vector3(p[1], 0, p[2]) + turn * Vector3(float(p[4]) * side, 0, 0.2)   # set in the plinth's face, at its foot
		if p[0] == "edge":
			CityCache.place(region, region.id, "loose_block", "loose_block", at, p[3], "",
				"[Someone who went out this way meant to come back for these.]")
		elif p[0] == "sanctuary":
			CityCache.place(region, region.id, "names_hollow", "names_hollow", at, p[3], "obj_carving_sanctuary",
				"[Gifts for those who stayed. Nobody stayed to take them.]")
	var drain := Vector3(10.3, 0, -7.0)
	drain.y = HeirTrials.floor_at(self, drain.x, drain.z, 1.5, 0.0) + 0.06   # its flag a finger proud of the worn floor, the ring on top
	CityCache.place(region, region.id, "drain", "drain", drain, 0.4, "", "")


## A node that builds stonework at `at`, turned by `yaw`.
func _kit(at: Vector3, yaw: float) -> DwarfMasonry:
	var kit := DwarfMasonry.new()
	kit.cave = region.cave
	kit.position = at
	kit.rotation.y = yaw
	add_child(kit)
	return kit


## Carved panels that tell the city's history (appraise to read; each is its own discovery).
func _panels() -> void:
	for p in PANELS:
		var at := Vector3(p[1], 0, p[2])
		_kit(at, p[3]).build_panel(p[4], p[0])
		for h in HISTORY:
			if h[0] == p[0]:
				var carving := CityCarving.new()
				carving.entry = h
				carving.position = at + Basis(Vector3.UP, p[3]) * Vector3(0, 1.9, 0.5)
				add_child(carving)


## Floor height of the cave at (x, z), searched around the expected level.
func _ground(x: float, z: float, near_y: float) -> float:
	return region.cave.sdf.floor_y(x, z, near_y + 4.0, near_y - 6.0)


## Paving shows where people went: the courtyard, the forecourts, and the first few steps of each side way off a road.
func _remains(sites: Dictionary) -> void:
	var court: Vector3 = sites["courtyard"]
	var x := -COURT_PAVED
	while x <= COURT_PAVED:
		var z := -COURT_PAVED
		while z <= COURT_PAVED:
			if Vector2(x, z).length() <= COURT_PAVED and _road_distance(Vector2(court.x + x, court.z + z)) > 2.0:
				_flagstone(court.x + x, court.z + z, court.y)
			z += 2.15
		x += 2.15
	for apron in APRONS:
		x = apron.position.x + 1.0
		while x < apron.end.x:
			var z := apron.position.y + 1.0
			while z < apron.end.y:
				if _road_distance(Vector2(x, z)) > 2.0:
					_flagstone(x, z, 0.0)
				z += 2.15
			x += 2.15
	for p in plan["passages"]:
		var a := _v(p[1][0])
		var b := _v(p[1][1])
		for ends in [[a, b], [b, a]]:
			var from: Vector3 = ends[0]
			var dir: Vector3 = ((ends[1] as Vector3) - from).normalized()
			if _road_distance(Vector2(from.x, from.z)) > 1.0:
				continue
			for d in [3.5, 5.8, 9.0]:   # thinning out, then bare rock
				var q: Vector3 = from + dir * float(d)
				if _road_distance(Vector2(q.x, q.z)) > 2.2:
					_paving(q.x, q.z, q.y)


## Distance from a point to the nearest road.
func _road_distance(at: Vector2) -> float:
	var best := 999.0
	for pts in _road_lines():
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z)
			var b := Vector2(pts[i + 1].x, pts[i + 1].z)
			best = minf(best, Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at))
	return best


var _lines := []


func _road_lines() -> Array:
	if _lines.is_empty():
		for road in plan["roads"]:
			for n in road.size() - 1:
				var pts := _way_between(Vector2(road[n][0], road[n][1]), Vector2(road[n + 1][0], road[n + 1][1]))
				if not pts.is_empty():
					_lines.append(pts)
	return _lines


func _paving(x: float, z: float, near_y: float) -> void:
	var size := Vector2(_rng.randf_range(1.3, 2.1), _rng.randf_range(1.3, 2.1))
	var yaw := _rng.randf_range(-0.35, 0.35)
	var y := _flat_ground(x, z, near_y, size, yaw)
	if y == -INF or absf(y - near_y) > 0.5 or _indoors(x, z):
		return
	_loose.pave(Vector3(x, y, z), size, yaw)


## A flag laid square, for the places that were properly paved.
func _flagstone(x: float, z: float, near_y: float) -> void:
	var size := Vector2(2.1, 2.1)
	var yaw := _rng.randf_range(-0.03, 0.03)
	var y := _flat_ground(x, z, near_y, size, yaw)
	if y == -INF or absf(y - near_y) > 0.5 or _indoors(x, z):
		return
	_loose.pave(Vector3(x, y, z), size, yaw)


func _at_pool(x: float, z: float) -> bool:
	return plan["pools"].any(func(p: Array) -> bool: return Vector2(x - p[0], z - p[2]).length() < 5.2)


func _indoors(x: float, z: float) -> bool:
	return INDOORS.any(func(r: Rect2) -> bool: return r.has_point(Vector2(x, z)))


## The floor height under a whole paving stone, or -INF where it would stick out over a dip, a pool or an edge.
func _flat_ground(x: float, z: float, near_y: float, size: Vector2, yaw: float) -> float:
	var mid: float = region.cave.sdf.floor_y(x, z, near_y + 0.8, near_y - 0.8)
	if mid == -INF:
		return -INF
	var turn := Basis(Vector3.UP, yaw)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			# no need to search for the ground under a corner: it is level if there is rock just below and air just above
			var corner := Vector3(x, mid, z) + turn * Vector3(size.x * sx, 0, size.y * sz)
			if region.cave.sdf.air(corner + Vector3(0, -0.09, 0)) <= 0.0 or region.cave.sdf.air(corner + Vector3(0, 0.09, 0)) > 0.0:
				return -INF
	return mid


func _water() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.09, 0.12)
	m.roughness = 0.08
	m.metallic = 0.35
	m.emission_enabled = true
	m.emission = Color(0.015, 0.055, 0.08)
	# slow ripples that catch the light: flat black water reads as a hole in the floor
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var ripples := NoiseTexture2D.new()
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 4.0
	ripples.noise = noise
	m.normal_enabled = true
	m.normal_texture = ripples
	m.normal_scale = 0.5
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.12, 0.12, 0.12)
	_water_mat = m
	var ch: Array = plan["channel"]
	for i in ch.size() - 1:
		var a := Vector3(ch[i][0], -2.9, ch[i][1])
		var b := Vector3(ch[i + 1][0], -2.9 - 0.01 * i, ch[i + 1][1])
		var mesh := BoxMesh.new()
		mesh.size = Vector3(a.distance_to(b) + 3.0, 0.05, 9.0)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m
		mi.position = (a + b) * 0.5
		mi.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
		add_child(mi)
	for p in plan["pools"]:
		var disc := CylinderMesh.new()
		disc.top_radius = 3.6
		disc.bottom_radius = 3.6
		disc.height = 0.05
		var mi := MeshInstance3D.new()
		mi.mesh = disc
		mi.material_override = m
		mi.position = _v(p) + Vector3(0, -0.2, 0)
		add_child(mi)
		_rim(_v(p), 3.75)


## The dwarfs walled their pools: a ring of kerb stones, some gone, and one or two tumbled in.
func _rim(centre: Vector3, radius: float) -> void:
	var count := int(TAU * radius / 1.05)
	for i in count:
		var a := TAU * i / count
		var at := centre + Vector3(cos(a), 0, sin(a)) * (radius + _rng.randf_range(-0.05, 0.12))
		var y := _ground(at.x, at.z, centre.y)
		if y == -INF or absf(y - centre.y) > 0.5 or _rng.randf() < 0.1:
			continue
		var fallen := _rng.randf() < 0.07
		_loose.kerb(Vector3(at.x, y - (0.12 if fallen else 0.04), at.z), Vector3(1.04, _rng.randf_range(0.24, 0.34), 0.55), -a + PI * 0.5, 0.45 if fallen else _rng.randf_range(-0.04, 0.04))


## A stone bridge wherever a way crosses the water.
func _bridges() -> void:
	for d in plan["decks"]:
		var dir := _v(d[1])
		_kit(_v(d[0]), atan2(dir.x, dir.z)).build_bridge(float(d[2]))


## The passage polyline between two room middles (reversed if needed).
func _way_between(a: Vector2, b: Vector2) -> Array:
	for w in plan["ways"]:
		var pts: Array = (w[2] as Array).map(func(q: Array) -> Vector3: return _v(q))
		var s := Vector2(pts[0].x, pts[0].z)
		var e := Vector2(pts[-1].x, pts[-1].z)
		if s.distance_to(a) < 0.5 and e.distance_to(b) < 0.5:
			return pts
		if s.distance_to(b) < 0.5 and e.distance_to(a) < 0.5:
			pts.reverse()
			return pts
	return []


## The three roads: close paving between two kerb lines. They are broken in whole stretches, so they still read as lines.
func _roads() -> void:
	var gaps := FastNoiseLite.new()
	gaps.seed = 5
	gaps.frequency = 0.09
	for pts in _road_lines():
		var run := 0.0
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := (b - a).normalized()
			var lat := dir.cross(Vector3.UP).normalized()
			var yaw := atan2(dir.x, dir.z)
			var d := 0.0
			while d < a.distance_to(b):
				var q := a + dir * d
				for s in [-1.0, 1.0]:
					var at: Vector3 = q + lat * s * 1.0
					var turned := yaw + _rng.randf_range(-0.04, 0.04)
					var under := _flat_ground(at.x, at.z, q.y, Vector2(2.0, 2.0), turned)
					if absf(under - q.y) < 0.3 and not _indoors(at.x, at.z):
						_loose.pave(Vector3(at.x, under, at.z), Vector2(2.0, 2.0), turned)
				for half in [0.5, 1.5]:
					for s in [-2.3, 2.3]:
						var at: Vector3 = q + dir * (half - 0.5) + lat * s
						var y := _ground(at.x, at.z, q.y)
						if gaps.get_noise_2d(run + d + half, s * 40.0) > 0.28 or absf(y - q.y) > 0.3:
							continue
						if _indoors(at.x, at.z) or _at_pool(at.x, at.z) or _road_distance(Vector2(at.x, at.z)) < 2.0:   # never across another road
							continue
						_loose.kerb(Vector3(at.x, y - 0.05, at.z), Vector3(0.96, _rng.randf_range(0.3, 0.4), 0.42), yaw + PI * 0.5)
				d += 2.0
			run += a.distance_to(b)


## Old stone supports in the passages of the roads; some have given way.
func _supports(sites: Dictionary) -> void:
	var n := 0
	for road in plan["roads"]:
		for i in road.size() - 1:
			var pts := _way_between(Vector2(road[i][0], road[i][1]), Vector2(road[i + 1][0], road[i + 1][1]))
			if pts.size() < 3:
				continue
			var mid: Vector3 = (pts[1] as Vector3).lerp(pts[2], 0.5)
			var dir: Vector3 = ((pts[2] as Vector3) - (pts[1] as Vector3)).normalized()
			if sites.keys().any(func(s: String) -> bool: return s != "courtyard" and Vector2(mid.x - sites[s].x, mid.z - sites[s].z).length() < 20.0):
				continue
			_kit(mid, atan2(dir.x, dir.z)).build_support(2.9, n % 3 == 1)
			n += 1


## Rock faces the dwarfs once dressed: pilasters, a lintel and a worn panel against the wall.
func _friezes() -> void:
	for f in FRIEZES:
		_kit(Vector3(f[0], 0, f[1]), f[2]).build_panel(FRIEZE_W, f[3])


func _markers() -> void:
	for m in MARKERS:
		var pts := _way_between(m[0], m[1])
		var left: float = m[2]
		for i in maxi(pts.size() - 1, 0):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			if left > a.distance_to(b):
				left -= a.distance_to(b)
				continue
			var dir := (b - a).normalized()
			var at: Vector3 = a + dir * left + dir.cross(Vector3.UP).normalized() * float(m[3]) * 3.1
			var y := _ground(at.x, at.z, a.y)
			if y > -INF:
				_loose._pillar(Vector3(at.x, y - 0.15, at.z), m[4], 0.9)
			break


## Loose blocks at the fallen passages and rooms.
func _rubble() -> void:
	var spots := []
	for w in plan["ways"]:
		if w[1] == "fallen":
			spots.append(_v(w[2][1]).lerp(_v(w[2][2]), 0.5))
	for cv in plan["caves"]:
		if cv[1] == "collapse":
			spots.append(_v(cv[0]) + Vector3(cos(float(cv[2])), 0, sin(float(cv[2]))) * 5.0)
	for p in spots:
		for k in 9:
			var at: Vector3 = p + Vector3(_rng.randf_range(-3.5, 3.5), 0, _rng.randf_range(-3.5, 3.5))
			var y := _ground(at.x, at.z, p.y)
			if y > -INF:
				_loose.heap(Vector3(at.x, y - 0.04, at.z), _rng.randf_range(0.5, 1.2), _rng.randf_range(0, TAU))


func _process(delta: float) -> void:
	if _water_mat != null:
		_water_mat.uv1_offset += Vector3(0.013, 0.0, 0.008) * delta


static func remember_hints(run: RunState, world: WorldState) -> void:
	if run == null or world == null:
		return
	for h in HISTORY:
		if h.size() > 4 and run.discovered.has("obj_carving_" + str(h[0])):
			Quests.set_story(world, str(h[4]), 1.0)


## Reading all of it pays once: experience, and knowing how the guardians listen (they wake only from closer; Region._process).
static func check_history(run: RunState) -> bool:
	if run == null or run.discovered.has("city_history"):
		return false
	for h in HISTORY:
		if not run.discovered.has("obj_carving_" + str(h[0])):
			return false
	run.discovered["city_history"] = true
	run.add_xp(HISTORY_XP, "City history")
	Events.message.emit("[You know now what they were told, and how they listen. Tread softly and you may pass a sleeping guardian close.]", "info")
	return true


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or not is_instance_valid(region) or player.get_world_3d() != region.get_world_3d():
		return
	check_history(GameState.run)
	remember_hints(GameState.run, GameState.world)
	var p := player.global_position
	if player.is_on_floor() and p.y > -1.5:
		if _safe == Vector3.ZERO or _safe.distance_to(p) > 1.5:
			_safe = p
	elif p.y < FALL_Y and _safe != Vector3.ZERO:
		Sfx.play("step_water", 0.0, -2.0)
		player.global_position = _safe + Vector3.UP * 0.3
		player.velocity = Vector3.ZERO
		Events.message.emit("[Black water. You claw your way back up.]", "info")
