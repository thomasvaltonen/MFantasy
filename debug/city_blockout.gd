extends Node3D
## Block-out of the dwarf city that is meant to replace area r4 (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md).
## Real cave geometry from the game's generator, with dwarf stonework (city_masonry.gd) on every site.
## Not part of the game or the export. West (-X) is the way in.
## Run: godot --path . debug/city_blockout.tscn           (PageUp / PageDown jumps between the sites)
##      godot --headless --path . debug/city_blockout.tscn -- --reach (which rooms can be reached on foot)
##      godot --headless --path . debug/city_blockout.tscn -- --heights <png>  (floor height map; green = level, blue = low, red = high)
##      godot --path . debug/city_blockout.tscn -- --walk            (walks the routes and prints the walking times)
##      godot --path . debug/city_blockout.tscn -- --shots <folder>  (views plus an overhead map)

const STONE := Color(0.34, 0.32, 0.29)
const TRIM := Color(0.44, 0.40, 0.33)
const FLOOR := Color(0.25, 0.235, 0.22)

## The room plan of the old area r4 at about twice the size: many rooms that lead to many rooms. Five of them hold ruins.
## Ruin sites: [name, centre (x, floor, z), radius x, roof radius, radius z]. Floors are flat in the middle and rise at the edges.
const SITES := [
	["Gate and bridge", Vector3(-99, 0.0, -7.5), 20.0, 14.0, 17.0],
	["Courtyard", Vector3(3.8, 0.0, -1.5), 27.9, 17.0, 23.4],
	["Workshop", Vector3(-15, 0.0, 45.8), 24.3, 13.0, 18.9],
	["Sanctuary", Vector3(9.8, 0.0, -66.8), 21.6, 19.0, 18.9],
	["Throne hall", Vector3(48, 0.0, -17.2), 24.3, 16.0, 20.7],
	["Treasure room", Vector3(69, 0.0, 13.5), 16.2, 11.0, 14.4],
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
## Water in a deep cut that winds through the city (x, z). Bridges are built where a way crosses it.
const CHANNEL := [Vector2(-40, -84), Vector2(-35, -52), Vector2(-17, -27), Vector2(-14, -2), Vector2(-6, 18), Vector2(12, 33), Vector2(20, 56), Vector2(25, 82)]
## What sets each plain room apart, in the order of CAVES.
const FEATURES := ["pool", "ledge", "leaning", "collapse", "pool", "ledge", "leaning", "collapse", "pool", "ledge", "leaning", "collapse"]
## Old roads of the dwarfs, as chains of room middles (x, z).
const ROADS := [
	[Vector2(-88.5, -7.5), Vector2(-51.8, 0), Vector2(-24, 17.2), Vector2(3.8, -1.5), Vector2(48, -17.2), Vector2(69, 13.5)],
	[Vector2(3.8, -1.5), Vector2(-13.5, -45), Vector2(9.8, -42.8), Vector2(9.8, -66.8)],
	[Vector2(-24, 17.2), Vector2(-15, 45.8)],
]
## [name, stand, look at]
const PARTS := [
	["Way in", Vector3(-109.5, 0.2, -7.5), Vector3(-87, 6, -7.5)],
	["Rooms past the gate", Vector3(-72.8, 0.2, -13.5), Vector3(-45, 3, 3)],
	["Courtyard", Vector3(-16.5, 0.2, 7.5), Vector3(10.5, 5, -3)],
	["Workshop", Vector3(-18, 0.2, 28.5), Vector3(-15, 2, 46.5)],
	["Sanctuary", Vector3(1.5, 0.2, -49.5), Vector3(12, 10, -67.5)],
	["Throne hall", Vector3(27, 0.2, -17.2), Vector3(48, 4, -17.2)],
	["Treasure room", Vector3(57, 0.2, 16.5), Vector3(70.5, 2, 13.5)],
	["North rooms", Vector3(-13.5, 0.2, -45), Vector3(15, 3, -43.5)],
	["South rooms", Vector3(37.5, 0.2, 45), Vector3(7.5, 3, 15)],
	["The water", Vector3(-25, 0.2, 17), Vector3(-6, -1, 6)],
]

var player: Player
var cave: CaveWorld
var _part := 0
var _mats := {}
var _at := Vector3.ZERO   # added to everything a site builder places
var _rng := RandomNumberGenerator.new()
var _ways := []      # [radius, kind, points (x, floor, z)] of every passage as built
var _pools := []     # Vector3 of each room pool
var _safe := Vector3.ZERO
var _decks := []     # [middle, along, length] of each bridge
var _ways_kit: Node3D   # stonework placed in world coordinates (roads, rubble)
var _hint: BandLabel
var _views := []     # extra screenshot views [stand, look at] on the new details


func _ready() -> void:
	GameState.world = null
	GameState.new_run(1)
	GameState.run.discovered[Instinct.DONE_KEY] = true
	GameState.run.add_xp(GameState.run.progression.xp_needed())
	GameState.run.evolve("goblin_weak")
	_environment()
	_build_cave()
	_rng.seed = 7
	_ways_kit = _kit(Vector3.ZERO, 0.0)
	_gate()
	# the builders work in the same coordinates as the approved grey layout
	for site in [["build_courtyard", SITES[1][1]], ["build_workshop", SITES[2][1] - Vector3(0, 0, 52)], ["build_sanctuary", SITES[3][1] - Vector3(0, 0, -52)],
			["build_throne_hall", SITES[4][1] - Vector3(56, 0, 0)], ["build_treasure_room", SITES[5][1] - Vector3(94, 0, 0)]]:
		_kit(site[1], 0.0).call(site[0])
	_kit(SITES[4][1] + Vector3(10.0, 0, -5.8), -PI * 0.5).call("build_throne")
	_panels()
	_water()
	_bridges()
	_roads()
	_supports()
	_carvings()
	_rubble()
	_remains()
	player = Player.new()
	player.immortal = true
	add_child(player)
	_jump(0)
	var layer := CanvasLayer.new()
	add_child(layer)
	var hint := BandLabel.new()
	_hint = hint
	layer.add_child(hint)
	hint.position = Vector2(24, 24)
	_jump(0)
	var args := OS.get_cmdline_user_args()
	if args.has("--walk"):
		_walk()
	var h := args.find("--heights")
	if h >= 0:
		_heights(args[h + 1])
	if args.has("--reach"):
		_reach()
	var i := args.find("--shots")
	if i >= 0:
		hint.visible = false
		_shots(args[i + 1] if args.size() > i + 1 else "res://debug/_tmpshots")


func _build_cave() -> void:
	var halls := []
	var slabs := []
	var solids := []
	for s in SITES:
		var c: Vector3 = s[1]
		halls.append({"center": [c.x, c.y + 4.0, c.z], "radii": [s[2], s[3], s[4]], "radius_low": 16.0 if s[0] == "Gate and bridge" else 10.0})
	var gate: Vector3 = SITES[0][1]
	for x in [-19.0, 13.0]:   # the two sides of the chasm
		slabs.append({"center": [gate.x + x, gate.y - 9.0, gate.z], "half": [10.0, 9.0, 17.0]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var bores := []
	_pools = []
	for cv in CAVES:
		var c: Vector3 = cv[0]
		halls.append({"center": [c.x, c.y + 2.5, c.z], "radii": [cv[1], cv[2], cv[3]], "radius_low": 7.0})
		var feature: String = FEATURES[CAVES.find(cv)]
		var side := _free_side(c)
		var out := Vector3(cos(side), 0, sin(side))
		var across := Vector3(-out.z, 0, out.x)
		var turn := rad_to_deg(-atan2(out.z, out.x))
		if feature == "pool":
			_pools.append(c + out * 2.5)
			bores.append({"kind": "hall", "center": [c.x + out.x * 2.5, c.y, c.z + out.z * 2.5], "radii": [3.8, 0.6, 3.8], "radius_low": 0.6})
		elif feature == "leaning":
			for k in 3:
				var at := c + out * (6.0 + k * 0.4) + across * (k - 1) * 3.2
				slabs.append({"center": [at.x, c.y + 2.0, at.z], "half": [0.7, 3.6 - k * 0.5, 1.3], "rot": [rng.randf_range(-14, 14), turn + rng.randf_range(-20, 20), rng.randf_range(18, 34)]})
		for i in (mini(int(cv[4]), 2) if feature == "collapse" else 0):
			var a: float = TAU * i / cv[4] + rng.randf()
			var r := rng.randf_range(0.8, 1.3)
			var spot := Vector2(c.x + cos(a) * cv[1] * 0.55, c.z + sin(a) * cv[3] * 0.55)
			var clear := true
			for p in PASSAGES:
				for k in p[1].size() - 1:
					var near := Geometry2D.get_closest_point_to_segment(spot, Vector2(p[1][k][0], p[1][k][2]), Vector2(p[1][k + 1][0], p[1][k + 1][2]))
					clear = clear and near.distance_to(spot) > r + 1.8
			if clear:
				solids.append({"center": [spot.x, c.y + 3.0, spot.y], "radii": [r, 8.0, r]})
	for b in BITES:
		var c: Vector3 = b[0]
		solids.append({"center": [c.x, c.y + 1.0, c.z], "radii": [b[1] * 0.8, b[1] * 1.1, b[1] * 0.8]})
		solids.append({"center": [c.x + 1.5, c.y + b[1] * 1.3, c.z], "radii": [b[1] * 0.6, b[1], b[1] * 0.6]})
	var tubes := []
	_ways = []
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
		_ways.append([r, kind, pts])
		tubes.append(_tube(pts, radii, Vector3.ZERO))
		if kind == "crack":   # a tall slit above the narrow middle
			tubes.append(_tube([pts[1], pts[2]], [1.9, 1.9], Vector3.UP * 3.4))
		elif kind == "low":   # a second low tube beside the first
			tubes.append(_tube([pts[0], pts[1] + lat * 3.4, pts[2] + lat * 3.4, pts[3]], radii, Vector3.ZERO))
	for i in CHANNEL.size() - 1:
		var a: Vector2 = CHANNEL[i]
		var b: Vector2 = CHANNEL[i + 1]
		bores.append({"kind": "tube", "points": [[a.x, -3.2, a.y], [b.x, -3.2, b.y]], "radius": [4.9, 4.9]})
	_decks = _crossings()
	for d in _decks:
		for end in [-0.5, 0.5]:   # solid ground under both ends of the deck
			var at: Vector3 = d[0] + d[1] * (d[2] * end)
			slabs.append({"center": [at.x, at.y - 1.6, at.z], "half": [1.6, 1.55, 2.6], "rot": [0, rad_to_deg(atan2(-d[1].z, d[1].x)), 0]})
	var keep := []   # rock stays smooth where buildings stand
	for s in [[SITES[0], 17.0], [SITES[2], 17.0], [SITES[3], 16.0], [SITES[4], 18.0], [SITES[5], 10.0]]:
		keep.append([s[0][1].x, s[0][1].z, s[1]])
	var data := {"halls": halls, "tubes": tubes, "slabs": slabs, "solids": solids, "bores": bores,
		"level": {"y": 0.0, "holes": [[SITES[0][1].x - 9.0, SITES[0][1].z - 19.0, SITES[0][1].x + 3.0, SITES[0][1].z + 19.0]]}, "seed": 5521, "cell": 0.8, "chunk": 32, "rev": 5,
		"crags": {"amp": 1.0, "step": 2.8, "above": 0.9, "freq": 0.2, "keep": keep},
		"noise": {"amp_big": 1.4, "amp_small": 0.3, "freq_big": 0.055, "freq_small": 0.2},
		"bounds": {"min": [-130.0, -14.0, -92.0], "max": [92.0, 28.0, 82.0]},
		"look": {"floor": [0.25, 0.235, 0.22], "wall": [0.2, 0.2, 0.205], "ceil": [0.13, 0.135, 0.15], "accent": [0.55, 0.56, 0.6],
			"contrast": 0.8, "crack_amount": 0.08, "strata": 0.35, "pattern_scale": 0.16}}
	cave = CaveWorld.new()
	add_child(cave)
	var t := Time.get_ticks_msec()
	cave.build(data, "city_blockout")
	cave.material.set_shader_parameter("facet", 0.85)
	print("CAVE built in %d ms, %d triangles, cached %s" % [Time.get_ticks_msec() - t, cave.tri_count, cave.from_cache])


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.005, 0.008)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.52, 0.68)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.04, 0.055)
	env.fog_density = 0.007
	var fill := DirectionalLight3D.new()   # block-out only: a faint slanting light so that the shapes of the rock can be judged
	fill.rotation_degrees = Vector3(-38, 55, 0)
	fill.light_color = Color(0.55, 0.65, 0.85)
	fill.light_energy = 0.28
	add_child(fill)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for s in SITES:   # cold light from cracks high above each site; the caves between stay dim
		var l := OmniLight3D.new()
		l.position = s[1] + Vector3(3, 4.0 + s[3] * 0.65, -2)
		l.light_color = Color(0.6, 0.72, 0.95)
		l.light_energy = 2.4
		l.omni_range = s[2] * 1.7
		l.omni_attenuation = 0.8
		l.shadow_enabled = true
		add_child(l)


func _box(at: Vector3, size: Vector3, tone := STONE, solid := true) -> MeshInstance3D:
	if not _mats.has(tone):
		var m := StandardMaterial3D.new()
		m.albedo_color = tone
		m.roughness = 1.0
		_mats[tone] = m
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[tone]
	mi.position = at + _at
	add_child(mi)
	if solid:
		mi.create_trimesh_collision()
	return mi


## A node that builds stonework at `at`, turned by `yaw`.
func _kit(at: Vector3, yaw: float) -> Node3D:
	var kit := Node3D.new()
	kit.set_script(load("res://debug/city_masonry.gd"))
	kit.position = at
	kit.rotation.y = yaw
	add_child(kit)
	kit.cave = cave
	return kit


func _gate() -> void:
	_kit(Vector3(SITES[0][1].x + 17.0, 0.0, SITES[0][1].z), -PI * 0.5).call("build_gate")   # its front faces the way in


## Carved panels where the dwarfs' history will be told: [x, z, yaw, width].
func _panels() -> void:
	for p in [[-84.0, 0.0, -PI * 0.5, 3.6], [-18.0, -52.0, PI * 0.5, 3.0], [45.0, -7.2, PI, 9.0], [72.0, 4.2, 0.0, 3.6], [0.0, -71.0, PI * 0.5, 4.6], [-4.4, 50.0, -PI * 0.5, 4.6]]:
		_kit(Vector3(p[0], 0, p[1]), p[2]).call("build_panel", p[3])


## Floor height of the cave at (x, z), searched around the expected level.
func _ground(x: float, z: float, near_y: float) -> float:
	return cave.sdf.floor_y(x, z, near_y + 4.0, near_y - 6.0)


## The ruins fade into the cave: broken paving thinning out from each site, and lone remains along the ways.
func _remains() -> void:
	for s in SITES.slice(1):
		var c: Vector3 = s[1]
		var reach: float = maxf(s[2], s[4])
		var x := c.x - reach
		while x < c.x + reach:
			var z := c.z - reach
			while z < c.z + reach:
				var far := Vector2(x - c.x, z - c.z).length() / reach
				if _rng.randf() > far * 1.5 - 0.2:
					_paving(x, z, c.y)
				z += 2.3
			x += 2.3
	for p in PASSAGES:
		var pts: Array = p[1]
		for i in pts.size() - 1:
			var a := Vector3(pts[i][0], pts[i][1], pts[i][2])
			var b := Vector3(pts[i + 1][0], pts[i + 1][1], pts[i + 1][2])
			var steps := int(a.distance_to(b) / 2.3)
			for k in steps:
				var q := a.lerp(b, float(k) / steps)
				var nearest := 999.0
				for s in SITES.slice(1):
					nearest = minf(nearest, Vector2(q.x - s[1].x, q.z - s[1].z).length())
				if _rng.randf() < clampf(1.4 - nearest / 28.0, 0.07, 0.8):
					_paving(q.x + _rng.randf_range(-1.5, 1.5), q.z + _rng.randf_range(-1.5, 1.5), q.y)
				if _rng.randf() < 0.07 and nearest > 14.0:
					var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * (p[0] * 0.65) * (1.0 if _rng.randf() < 0.5 else -1.0)
					var y := _ground(q.x + side.x, q.z + side.z, q.y)
					if y > -INF:
						var high := _rng.randf_range(0.7, 3.2)
						_ways_kit.call("_pillar", Vector3(q.x + side.x, -0.2, q.z + side.z), high, 1.1)


func _paving(x: float, z: float, near_y: float) -> void:
	var y := _ground(x, z, near_y)
	if y == -INF or absf(y - near_y) > 0.5:
		return
	_ways_kit.call("pave", Vector3(x, 0, z), Vector2(_rng.randf_range(1.3, 2.1), _rng.randf_range(1.3, 2.1)), _rng.randf_range(-0.35, 0.35))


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


## A box turned to run along `dir`; size.x is along it.
func _beam(at: Vector3, size: Vector3, dir: Vector3, tone := STONE, solid := true) -> MeshInstance3D:
	var mi := _box(at, size, tone, solid)
	mi.rotation.y = atan2(-dir.z, dir.x)
	return mi


func _water() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.09, 0.12)
	m.roughness = 0.08
	m.metallic = 0.35
	m.emission_enabled = true
	m.emission = Color(0.015, 0.055, 0.08)
	for i in CHANNEL.size() - 1:
		var a := Vector3(CHANNEL[i].x, -2.9, CHANNEL[i].y)
		var b := Vector3(CHANNEL[i + 1].x, -2.9 - 0.01 * i, CHANNEL[i + 1].y)
		var mi := _beam((a + b) * 0.5, Vector3(a.distance_to(b) + 3.0, 0.05, 9.0), (b - a).normalized(), FLOOR, false)
		mi.material_override = m
	for p in _pools:
		var disc := _box(p + Vector3(0, -0.2, 0), Vector3(7.6, 0.05, 7.6), FLOOR, false)
		var cm := CylinderMesh.new()
		cm.top_radius = 3.6
		cm.bottom_radius = 3.6
		cm.height = 0.05
		disc.mesh = cm
		disc.material_override = m


## Where the ways cross the water: [middle of the deck, direction of the way, deck length].
func _crossings() -> Array:
	var found := []
	for w in _ways:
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


## A stone bridge wherever a way crosses the water.
func _bridges() -> void:
	for n in _decks.size():
		var mid: Vector3 = _decks[n][0]
		var dir: Vector3 = _decks[n][1]
		var length: float = _decks[n][2]
		if n < 3:
			_views.append([mid - dir * (length * 0.5 - 0.5), mid + dir * 4.0, -0.55])
		_kit(mid, atan2(dir.x, dir.z)).call("build_bridge", length)


## The passage polyline between two room middles (reversed if needed).
func _way_between(a: Vector2, b: Vector2) -> Array:
	for w in _ways:
		var pts: Array = w[2]
		var s := Vector2(pts[0].x, pts[0].z)
		var e := Vector2(pts[-1].x, pts[-1].z)
		if s.distance_to(a) < 0.5 and e.distance_to(b) < 0.5:
			return pts
		if s.distance_to(b) < 0.5 and e.distance_to(a) < 0.5:
			var back := pts.duplicate()
			back.reverse()
			return back
	return []


## Broken paving with kerb stones, the same road from the gate onwards.
func _roads() -> void:
	for road in ROADS:
		for n in road.size() - 1:
			var pts := _way_between(road[n], road[n + 1])
			for i in maxi(pts.size() - 1, 0):
				var a: Vector3 = pts[i]
				var b: Vector3 = pts[i + 1]
				var dir := (b - a).normalized()
				var lat := dir.cross(Vector3.UP).normalized()
				var yaw := atan2(dir.x, dir.z)
				var d := 0.0
				while d < a.distance_to(b):
					var q := a + dir * d
					for s in [-1.0, 1.0]:
						if _rng.randf() < 0.9:
							var at: Vector3 = q + lat * s * 1.0
							if absf(_ground(at.x, at.z, q.y) - q.y) < 0.3:
								_ways_kit.call("pave", at, Vector2(2.0, 2.0), yaw + _rng.randf_range(-0.05, 0.05))
					for s in [-2.35, 2.35]:
						var at: Vector3 = q + lat * s
						var y := _ground(at.x, at.z, q.y)
						if _rng.randf() < 0.5 and absf(y - q.y) < 0.3:
							_ways_kit.call("block", Vector3(at.x, y - 0.05, at.z), Vector3(1.2, _rng.randf_range(0.3, 0.55), 0.4), yaw + PI * 0.5)
					d += 2.0


## Old stone supports in the passages of the roads; some have given way.
func _supports() -> void:
	var n := 0
	for road in ROADS:
		for i in road.size() - 1:
			var pts := _way_between(road[i], road[i + 1])
			if pts.size() < 3:
				continue
			var a: Vector3 = pts[1]
			var b: Vector3 = pts[2]
			var mid := a.lerp(b, 0.5)
			var dir := (b - a).normalized()
			if SITES.any(func(s: Array) -> bool: return s[0] != "Courtyard" and Vector2(mid.x - s[1].x, mid.z - s[1].z).length() < 20.0):
				continue
			var broken := n % 3 == 1
			_kit(mid, atan2(dir.x, dir.z)).call("build_support", 2.9, broken)
			if n < 2:
				_views.append([a - dir * 5.0, mid + Vector3(0, 2.0, 0)])
			n += 1


## Rock faces the dwarfs once dressed: pilasters, a lintel and a worn panel against the wall.
func _carvings() -> void:
	for i in [0, 2, 5, 6, 8, 10]:
		var c: Vector3 = CAVES[i][0]
		var a := _free_side(c) + 1.9
		var dir := Vector3(cos(a), 0, sin(a))
		var d := 3.0
		while d < 16.0 and cave.sdf.air(c + dir * d + Vector3(0, 2.0, 0)) < 0.0:
			d += 0.25
		var face := c + dir * (d - 0.8)
		if i < 3:
			_views.append([face - dir * 8.0, face + Vector3(0, 2.0, 0)])
		_kit(Vector3(face.x, 0, face.z), atan2(-dir.x, -dir.z)).call("build_panel", 3.8)


## Loose blocks at the fallen passages and rooms.
func _rubble() -> void:
	var spots := []
	for w in _ways:
		if w[1] == "fallen":
			spots.append((w[2][1] as Vector3).lerp(w[2][2], 0.5))
	for i in CAVES.size():
		if FEATURES[i] == "collapse":
			var a := _free_side(CAVES[i][0])
			spots.append(CAVES[i][0] + Vector3(cos(a), 0, sin(a)) * 5.0)
	for p in spots:
		for k in 9:
			var at: Vector3 = p + Vector3(_rng.randf_range(-3.5, 3.5), 0, _rng.randf_range(-3.5, 3.5))
			var y := _ground(at.x, at.z, p.y)
			if y == -INF:
				continue
			_ways_kit.call("heap", Vector3(at.x, y - 0.04, at.z), _rng.randf_range(0.5, 1.2), _rng.randf_range(0, TAU))


## Floor heights on a 0.8 m grid as a picture, and how much of the open ground is off level (water, chasm and pools left out).
func _heights(path: String) -> void:
	const STEP := 0.8
	var lo := Vector2(-130, -92)
	var img := Image.create(int(222 / STEP), int(174 / STEP), false, Image.FORMAT_RGB8)
	var open := 0
	var low := 0
	var high := 0
	var gate: Vector3 = SITES[0][1]
	for ix in img.get_width():
		for iz in img.get_height():
			var q := lo + Vector2(ix, iz) * STEP
			if cave.sdf.air(Vector3(q.x, 1.8, q.y)) >= 0.0:
				continue
			var y: float = cave.sdf.floor_y(q.x, q.y, 1.8, -9.0)
			if y == -INF:
				y = -9.0
			img.set_pixel(ix, iz, Color(clampf(y, 0.0, 1.0), clampf(1.0 - absf(y), 0.15, 0.75), clampf(-y / 2.0, 0.0, 1.0)))
			var wet := absf(q.x - (gate.x - 3.0)) < 8.0 and absf(q.y - gate.z) < 20.0
			for i in CHANNEL.size() - 1:
				wet = wet or Geometry2D.get_closest_point_to_segment(q, CHANNEL[i], CHANNEL[i + 1]).distance_to(q) < 5.5
			for pool in _pools:
				wet = wet or Vector2(pool.x, pool.z).distance_to(q) < 5.0
			if not wet:
				open += 1
				if y < -0.4:
					low += 1
				elif y > 0.4:
					high += 1
	img.save_png(path)
	print("HEIGHTS open %d points, more than 0.4 m low: %d, more than 0.4 m high: %d" % [open, low, high])
	get_tree().quit()


## Flood fill over the real collision from the way in: which rooms can be reached on foot without jumping.
func _reach() -> void:
	for _f in 10:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.1
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = body
	probe.exclude = [player.get_rid()]
	const STEP := 0.7
	var start: Vector3 = PARTS[0][1]
	var seen := {Vector2i(roundi(start.x / STEP), roundi(start.z / STEP)): _ground(start.x, start.z, start.y)}
	var queue := seen.keys()
	var head := 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		var y: float = seen[cell]
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + d
			if seen.has(next):
				continue
			var x := next.x * STEP
			var z := next.y * STEP
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, y + 1.1, z), Vector3(x, y - 1.0, z), 1, [player.get_rid()])
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit["position"].y - y > 0.55 or hit["position"].y < -1.8:
				continue
			probe.transform = Transform3D(Basis(), Vector3(x, hit["position"].y + 1.1, z))
			if not space.intersect_shape(probe, 1).is_empty():
				continue
			seen[next] = hit["position"].y
			queue.append(next)
	var targets := []
	for s in SITES.slice(1):
		targets.append([s[0], s[1]])
	for i in CAVES.size():
		targets.append(["room %d (%s)" % [i, FEATURES[i]], CAVES[i][0]])
	var missed := 0
	for t in targets:
		var at: Vector3 = t[1]
		var best := 999.0
		for cell in seen:
			best = minf(best, Vector2(cell.x * STEP - at.x, cell.y * STEP - at.z).length())
		if best > 5.0:
			missed += 1
			print("REACH missed %s (closest %.1f m)" % [t[0], best])
	for n in _decks.size():   # both ends and the middle of each bridge, at deck height
		for end in [-0.5, 0.0, 0.5]:
			var at: Vector3 = _decks[n][0] + _decks[n][1] * (_decks[n][2] * end + signf(end) * 1.5)
			var ok := false
			for cell in seen:
				if Vector2(cell.x * STEP - at.x, cell.y * STEP - at.z).length() < 1.8 and absf(seen[cell] - at.y) < 0.9:
					ok = true
					break
			if not ok:
				missed += 1
				print("REACH bridge %d broken at %s (%s)" % [n, at.snapped(Vector3.ONE * 0.1), end])
	print("REACH %d bridges" % _decks.size())
	print("REACH %d cells, %d of %d places missed" % [seen.size(), missed, targets.size()])
	get_tree().quit(0 if missed == 0 else 1)


func _jump(i: int) -> void:
	_part = wrapi(i, 0, PARTS.size())
	var at: Vector3 = PARTS[_part][1]
	var look: Vector3 = PARTS[_part][2]
	if _hint != null:
		_hint.text = "%s   (%d / %d, PageUp / PageDown)" % [PARTS[_part][0], _part + 1, PARTS.size()]
	_safe = Vector3.ZERO
	player.global_position = at + Vector3.UP * 0.8
	player.velocity = Vector3.ZERO
	player._yaw = atan2(-(look.x - at.x), -(look.z - at.z))
	player.facing = player._yaw
	player._pitch = 0.12


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_PAGEDOWN:
			_jump(_part + 1)
		elif event.keycode == KEY_PAGEUP:
			_jump(_part - 1)


func _process(_delta: float) -> void:
	if player == null:
		return
	if player.is_on_floor() and player.global_position.y > -1.5:
		if _safe == Vector3.ZERO or _safe.distance_to(player.global_position) > 1.0:
			_safe = player.global_position
	if player.global_position.y < -3.2:
		if _safe == Vector3.ZERO:
			_jump(_part)
		else:
			player.global_position = _safe + Vector3.UP * 0.3
			player.velocity = Vector3.ZERO


## Walking legs with the real controls: [name, waypoints]. Prints how long each takes at walking pace.
const LEGS := [
	["way in -> courtyard", [[-109.5, -7.5], [-88.5, -7.5], [-72.8, -13.5], [-51.8, 0], [-24, 17.2], [-9, 9], [-3, 0]]],
	["courtyard -> throne hall", [[-3, 0], [6, -7.5], [22.5, -13.5], [31.5, -17.2], [41.2, -17.2]]],
	["throne hall -> treasure room", [[52.5, -12.8], [51, -3], [57, 6], [60.8, 13.5], [67.5, 13.5]]],
	["courtyard -> sanctuary", [[-3, -1.5], [-3.8, -19.5], [-13.5, -45], [9.8, -42.8], [9.8, -57], [9.8, -64.5]]],
	["courtyard -> workshop", [[-3, 0], [-9, 9], [-24, 17.2], [-19.5, 33], [-13.5, 36], [-13.5, 43.5]]],
	["round the south: courtyard -> treasure room", [[-3, 0], [0, -4.5], [9.8, 7.5], [22.5, 25.5], [35.2, 42], [54.8, 27.8], [60, 13.5], [67.5, 13.5]]],
	["round the north: way in -> sanctuary", [[-109.5, -7.5], [-88.5, -7.5], [-72.8, -13.5], [-45, -27], [-13.5, -45], [-27, -63.8], [-7.5, -65.2], [9.8, -66.8]]],
]


func _walk() -> void:
	for _f in 40:
		await get_tree().physics_frame
	var ok := true
	for leg in LEGS:
		var first: Array = leg[1][0]
		var level := _ground(first[0], first[1], 2.0)
		player.global_position = Vector3(first[0], (level if level > -INF else 2.0) + 0.8, first[1])
		var frames := 0
		for w in leg[1]:
			var target := Vector2(w[0], w[1])
			var reached := false
			for _f in 1500:
				var d: Vector2 = target - Vector2(player.global_position.x, player.global_position.z)
				if d.length() < 1.6:
					reached = true
					break
				player._yaw = atan2(-d.x, -d.y)
				Input.action_press("move_forward")
				await get_tree().physics_frame
				frames += 1
			if not reached:
				print("WALK %s STOPPED before %s at %s" % [leg[0], target, player.global_position.snapped(Vector3.ONE * 0.1)])
				ok = false
				var y := _ground(w[0], w[1], player.global_position.y)
				player.global_position = Vector3(w[0], (y if y > -INF else player.global_position.y) + 0.6, w[1])
		print("WALK %s: %.0f s" % [leg[0], frames / 60.0])
	Input.action_release("move_forward")
	get_tree().quit(0 if ok else 1)


func _shots(folder: String) -> void:
	var path := ProjectSettings.globalize_path(folder)
	for i in PARTS.size():
		_jump(i)
		for _f in 60:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(path + "/city_%d.png" % i)
	for i in _views.size():
		var at: Vector3 = _views[i][0]
		var look: Vector3 = _views[i][1]
		var y := _ground(at.x, at.z, 1.0)
		player.global_position = Vector3(at.x, (y if y > -INF else 1.0) + 0.8, at.z)
		player.velocity = Vector3.ZERO
		player._yaw = atan2(-(look.x - at.x), -(look.z - at.z))
		player.facing = player._yaw
		player._pitch = _views[i][2] if _views[i].size() > 2 else 0.1
		for _f in 60:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(path + "/view_%d.png" % i)
	# overhead map: an orthographic camera that cuts away everything above head height of the roofs
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 190.0
	cam.position = Vector3(-18, 200, -2)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.near = 200.0 - 7.0
	cam.far = 220.0
	add_child(cam)
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-70, 30, 0)
	sun.light_energy = 0.9
	add_child(sun)
	for _f in 20:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + "/city_map.png")
	get_tree().quit()
