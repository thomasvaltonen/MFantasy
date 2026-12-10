extends Node3D
## Block-out of the dwarf city that is meant to replace area r4 (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md).
## Real cave geometry from the game's generator, buildings as plain blocks: judge distances, layout and sight lines.
## Not part of the game or the export. West (-X) is the way in.
## Run: godot --path . debug/city_blockout.tscn           (PageUp / PageDown jumps between the sites)
##      godot --headless --path . debug/city_blockout.tscn -- --reach (which rooms can be reached on foot)
##      godot --path . debug/city_blockout.tscn -- --walk            (walks the routes and prints the walking times)
##      godot --path . debug/city_blockout.tscn -- --shots <folder>  (views plus an overhead map)

const STONE := Color(0.34, 0.32, 0.29)
const TRIM := Color(0.44, 0.40, 0.33)
const FLOOR := Color(0.25, 0.235, 0.22)

## The room plan of the old area r4 at about twice the size: many rooms that lead to many rooms. Five of them hold ruins.
## Ruin sites: [name, centre (x, floor, z), radius x, roof radius, radius z]. Floors are flat in the middle and rise at the edges.
const SITES := [
	["Gate and bridge", Vector3(-99, 0.6, -7.5), 20.0, 14.0, 17.0],
	["Courtyard", Vector3(3.8, 0.0, -1.5), 27.9, 17.0, 23.4],
	["Workshop", Vector3(-15, -0.4, 45.8), 24.3, 13.0, 18.9],
	["Sanctuary", Vector3(9.8, 0.6, -66.8), 21.6, 19.0, 18.9],
	["Throne hall", Vector3(48, -0.5, -17.2), 24.3, 16.0, 20.7],
	["Treasure room", Vector3(69, -0.2, 13.5), 16.2, 11.0, 14.4],
]
## Plain rooms: [centre (x, floor, z), radius x, roof radius, radius z, rock pillars]
const CAVES := [
	[Vector3(-51.8, 0.7, 0), 9.5, 6.0, 9.0, 2],
	[Vector3(-24, 0.4, 17.2), 9.5, 6.0, 9.0, 3],
	[Vector3(-13.5, 0.1, -45), 9.5, 6.0, 9.0, 4],
	[Vector3(-72.8, 0.7, -13.5), 9.5, 6.0, 9.0, 2],
	[Vector3(21.8, 0.0, -23.2), 9.5, 6.0, 9.0, 3],
	[Vector3(9.8, -0.4, -42.8), 9.5, 6.0, 9.0, 3],
	[Vector3(-45, 0.8, 36), 9.5, 6.0, 9.0, 3],
	[Vector3(32.2, -0.6, -48), 9.5, 6.0, 9.0, 3],
	[Vector3(37.5, -0.1, 45), 9.5, 6.0, 9.0, 4],
	[Vector3(-27.8, 0.8, 64.5), 9.5, 6.0, 9.0, 2],
	[Vector3(-27, 0.0, -63.8), 9.5, 6.0, 9.0, 3],
	[Vector3(4.5, 0.5, 64.5), 9.5, 6.0, 9.0, 2],
]
## Wide openings between rooms: [radius, two points (x, floor, z)]
const PASSAGES := [
	[4.8, [[-88.5, 0.6, -7.5], [-72.8, 0.7, -13.5]]],
	[4.8, [[-88.5, 0.6, -7.5], [-51.8, 0.7, 0]]],
	[3.8, [[-51.8, 0.7, 0], [-24, 0.4, 17.2]]],
	[3.8, [[-51.8, 0.7, 0], [-13.5, 0.1, -45]]],
	[3.8, [[-24, 0.4, 17.2], [3.8, 0.0, -1.5]]],
	[3.8, [[-24, 0.4, 17.2], [-13.5, 0.1, -45]]],
	[3.8, [[3.8, 0.0, -1.5], [48, -0.5, -17.2]]],
	[3.8, [[3.8, 0.0, -1.5], [-13.5, 0.1, -45]]],
	[3.8, [[48, -0.5, -17.2], [69, -0.2, 13.5]]],
	[3.8, [[-51.8, 0.7, 0], [-72.8, 0.7, -13.5]]],
	[3.8, [[-13.5, 0.1, -45], [-72.8, 0.7, -13.5]]],
	[3.8, [[3.8, 0.0, -1.5], [21.8, 0.0, -23.2]]],
	[3.8, [[48, -0.5, -17.2], [9.8, -0.4, -42.8]]],
	[3.8, [[21.8, 0.0, -23.2], [9.8, -0.4, -42.8]]],
	[3.8, [[-24, 0.4, 17.2], [-15, -0.4, 45.8]]],
	[3.8, [[-51.8, 0.7, 0], [-15, -0.4, 45.8]]],
	[3.8, [[-51.8, 0.7, 0], [-45, 0.8, 36]]],
	[3.8, [[-15, -0.4, 45.8], [-45, 0.8, 36]]],
	[3.8, [[21.8, 0.0, -23.2], [32.2, -0.6, -48]]],
	[3.8, [[9.8, -0.4, -42.8], [32.2, -0.6, -48]]],
	[3.8, [[3.8, 0.0, -1.5], [37.5, -0.1, 45]]],
	[3.8, [[37.5, -0.1, 45], [69, -0.2, 13.5]]],
	[3.8, [[32.2, -0.6, -48], [9.8, 0.6, -66.8]]],
	[3.8, [[9.8, -0.4, -42.8], [9.8, 0.6, -66.8]]],
	[3.8, [[9.8, 0.6, -66.8], [-27, 0.0, -63.8]]],
	[3.8, [[-13.5, 0.1, -45], [-27, 0.0, -63.8]]],
	[3.8, [[-15, -0.4, 45.8], [4.5, 0.5, 64.5]]],
	[3.8, [[-24, 0.4, 17.2], [4.5, 0.5, 64.5]]],
	[3.8, [[-45, 0.8, 36], [-27.8, 0.8, 64.5]]],
	[3.8, [[-15, -0.4, 45.8], [-27.8, 0.8, 64.5]]],
]
## Rock that has grown into a building: [point on the floor (x, floor, z), radius]. Walls near it are broken away.
const BITES := [
	[Vector3(-2.2, 0.6, -76.8), 5.0],
	[Vector3(62, -0.5, -5.2), 5.5],
	[Vector3(-31, -0.4, 54.8), 5.0],
	[Vector3(76, -0.2, 6.5), 4.0],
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
	["Way in", Vector3(-109.5, 1.8, -7.5), Vector3(-87, 6, -7.5)],
	["Rooms past the gate", Vector3(-72.8, 1.8, -13.5), Vector3(-45, 3, 3)],
	["Courtyard", Vector3(-16.5, 0.5, 7.5), Vector3(10.5, 5, -3)],
	["Workshop", Vector3(-18, -0.5, 28.5), Vector3(-15, 2, 46.5)],
	["Sanctuary", Vector3(1.5, 2, -49.5), Vector3(12, 10, -67.5)],
	["Throne hall", Vector3(27, -0.8, -17.2), Vector3(48, 4, -17.2)],
	["Treasure room", Vector3(57, -0.4, 16.5), Vector3(70.5, 2, 13.5)],
	["North rooms", Vector3(-13.5, 0, -45), Vector3(15, 3, -43.5)],
	["South rooms", Vector3(37.5, 0, 45), Vector3(7.5, 3, 15)],
	["The water", Vector3(-25, 1.0, 17), Vector3(-6, -1, 6)],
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
var _hint: BandLabel
var _spots := []     # PARTS plus one spot beside each kind of floor shape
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
	# each builder is written around its own middle; _at moves it to its place in the cave
	for site in [[_gate, SITES[0][1] - Vector3(-56, 0.3, 0)], [_courtyard, SITES[1][1]], [_workshop, SITES[2][1] - Vector3(0, 0, 52)],
			[_sanctuary, SITES[3][1] - Vector3(0, 0, -52)], [_throne_hall, SITES[4][1] - Vector3(56, 0, 0)], [_treasure_room, SITES[5][1] - Vector3(94, 0, 0)]]:
		_at = site[1]
		(site[0] as Callable).call()
	_at = Vector3.ZERO
	_water()
	_bridges()
	_roads()
	_supports()
	_carvings()
	_rubble()
	_remains()
	_history(Vector3(-18.0, 0, -52.0), true, 3.0)
	_floor_spots()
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
		halls.append({"center": [c.x, c.y + 4.0, c.z], "radii": [s[2], s[3], s[4]], "radius_low": 16.0 if s[0] == "Gate and bridge" else 5.0})
		if s[0] != "Gate and bridge":
			slabs.append({"center": [c.x, c.y - 4.0, c.z], "half": [s[2] * 0.8, 4.0, s[4] * 0.8]})
	var gate: Vector3 = SITES[0][1]
	for x in [-19.0, 13.0]:   # the two sides of the chasm
		slabs.append({"center": [gate.x + x, gate.y - 9.0, gate.z], "half": [10.0, 9.0, 17.0]})
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var bores := []
	_pools = []
	for cv in CAVES:
		var c: Vector3 = cv[0]
		halls.append({"center": [c.x, c.y + 2.5, c.z], "radii": [cv[1], cv[2], cv[3]], "radius_low": 2.7})
		var feature: String = FEATURES[CAVES.find(cv)]
		var side := _free_side(c)
		var out := Vector3(cos(side), 0, sin(side))
		var across := Vector3(-out.z, 0, out.x)
		var turn := rad_to_deg(-atan2(out.z, out.x))
		if feature == "pool":
			_pools.append(c + out * 2.5)
			slabs.append({"center": [c.x + out.x * 2.5, c.y - 2.2, c.z + out.z * 2.5], "half": [5.2, 2.0, 5.2]})   # a flat bed for the water
			bores.append({"kind": "hall", "center": [c.x + out.x * 2.5, c.y - 0.2, c.z + out.z * 2.5], "radii": [3.8, 0.6, 3.8], "radius_low": 0.6})
		elif feature == "ledge":
			var at := c + out * 7.5
			slabs.append({"center": [at.x, c.y - 0.2, at.z], "half": [3.2, 1.9, 6.5], "rot": [0, turn, 0]})
			var ramp := c + out * 2.6 + across * 3.0
			slabs.append({"center": [ramp.x, c.y + 0.35, ramp.z], "half": [2.9, 0.45, 1.5], "rot": [0, turn, 17]})
		elif feature == "leaning":
			for k in 3:
				var at := c + out * (6.0 + k * 0.4) + across * (k - 1) * 3.2
				slabs.append({"center": [at.x, c.y + 2.0, at.z], "half": [0.7, 3.6 - k * 0.5, 1.3], "rot": [rng.randf_range(-14, 14), turn + rng.randf_range(-20, 20), rng.randf_range(18, 34)]})
		else:
			for k in 4:
				var at := c + out * rng.randf_range(5.0, 8.0) + across * rng.randf_range(-3.5, 3.5)
				var r := rng.randf_range(1.4, 2.6)
				solids.append({"center": [at.x, c.y + 0.2, at.z], "radii": [r, r * 0.75, r]})
				slabs.append({"center": [at.x + 0.8, c.y + r * 0.6, at.z], "half": [r * 0.5, r * 0.35, r * 0.4], "rot": [rng.randf_range(-30, 30), rng.randf_range(0, 180), rng.randf_range(-30, 30)]})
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
		elif kind == "fallen":
			for k in 3:
				var at: Vector3 = (pts[1] as Vector3).lerp(pts[2], k * 0.5) + lat * 3.1
				solids.append({"center": [at.x, at.y + 0.3, at.z], "radii": [2.1, 1.7 + k * 0.3, 2.1]})
	for i in CHANNEL.size() - 1:
		var a: Vector2 = CHANNEL[i]
		var b: Vector2 = CHANNEL[i + 1]
		bores.append({"kind": "tube", "points": [[a.x, -3.2, a.y], [b.x, -3.2, b.y]], "radius": [4.9, 4.9]})
	_decks = _crossings()
	var calm := []
	for q in _pools:
		calm.append({"center": [q.x, q.y, q.z], "radius": 11.0, "min": 0.1})
	for d in _decks:
		calm.append({"center": [d[0].x, d[0].y, d[0].z], "radius": d[2] * 0.5 + 7.0, "min": 0.12})
		for end in [-0.5, 0.5]:   # solid ground under both ends of the deck
			var at: Vector3 = d[0] + d[1] * (d[2] * end)
			slabs.append({"center": [at.x, at.y - 1.6, at.z], "half": [1.6, 1.55, 2.6], "rot": [0, rad_to_deg(atan2(-d[1].z, d[1].x)), 0]})
	var keep := []   # rock stays smooth where buildings stand
	for s in [[SITES[0], 17.0], [SITES[2], 17.0], [SITES[3], 16.0], [SITES[4], 18.0], [SITES[5], 10.0]]:
		keep.append([s[0][1].x, s[0][1].z, s[1]])
	var data := {"halls": halls, "tubes": tubes, "slabs": slabs, "solids": solids, "bores": bores, "calm": calm, "seed": 5521, "cell": 0.8, "chunk": 32, "rev": 4,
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


## A block standing on the floor, given by its footprint.
func _block(x0: float, x1: float, z0: float, z1: float, height: float, tone := STONE, base := 0.0) -> void:
	var at := Vector3((x0 + x1) * 0.5, base + height * 0.5, (z0 + z1) * 0.5)
	var size := Vector3(x1 - x0, height, z1 - z0)
	var near := false
	for b in BITES:
		var d: Vector3 = (at + _at - b[0]).abs() - size * 0.5
		near = near or maxf(d.x, maxf(d.y - b[1], d.z)) < b[1] * 1.3
	if not near:
		_box(at, size, tone)
		return
	var over := Vector3(size.x / 1.6, size.y / 1.2, size.z / 1.6)
	var axis := over.max_axis_index()
	if over[axis] > 1.0:   # split into stones and let the rock take some
		var a := [x0, base, z0]
		var z := [x1, base + height, z1]
		var cut: float = a[axis] + (z[axis] - a[axis]) * _rng.randf_range(0.4, 0.6)
		var low := z.duplicate()
		low[axis] = cut
		var high := a.duplicate()
		high[axis] = cut
		_block(a[0], low[0], a[2], low[2], low[1] - a[1], tone, a[1])
		_block(high[0], z[0], high[2], z[2], z[1] - high[1], tone, high[1])
		return
	var deep := 99.0
	for b in BITES:
		var q: Vector3 = at + _at - b[0]
		q.y *= 0.65
		deep = minf(deep, q.length() / b[1])
	deep += _rng.randf_range(-0.22, 0.22)
	if deep > 1.35:
		_box(at, size, tone)
	elif deep > 1.0:
		_box(at + Vector3(_rng.randf_range(-0.2, 0.2), 0, _rng.randf_range(-0.2, 0.2)), size * 0.9, tone.darkened(0.3))


## Four walls with doorways: {side: "w"|"e"|"n"|"s": [offset from the middle, width]}. Roof optional.
func _house(x0: float, x1: float, z0: float, z1: float, height: float, doors: Dictionary, roofed := true) -> void:
	for side in ["w", "e", "n", "s"]:
		var along_z: bool = side == "w" or side == "e"
		var a := z0 if along_z else x0
		var b := z1 if along_z else x1
		var line: float = {"w": x0, "e": x1, "n": z0, "s": z1}[side]
		var spans := [[a, b]]
		if doors.has(side):
			var mid: float = (a + b) * 0.5 + doors[side][0]
			var half: float = doors[side][1] * 0.5
			spans = [[a, mid - half], [mid + half, b]]
			var head := minf(height * 0.6, 5.0)
			if along_z:
				_block(line - 0.5, line + 0.5, mid - half, mid + half, height - head, TRIM, head)
			else:
				_block(mid - half, mid + half, line - 0.5, line + 0.5, height - head, TRIM, head)
		for s in spans:
			if along_z:
				_block(line - 0.5, line + 0.5, s[0], s[1], height)
			else:
				_block(s[0], s[1], line - 0.5, line + 0.5, height)
	if roofed:
		_block(x0 - 0.5, x1 + 0.5, z0 - 0.5, z1 + 0.5, 0.6, TRIM, height)


func _sign(text: String, at: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64 if text == "history" else 96
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.85, 0.82, 0.7)
	l.position = at + _at
	add_child(l)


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
						_box(Vector3(q.x + side.x, y + high * 0.5 - 0.3, q.z + side.z), Vector3(1.1, high, 1.1), STONE)


func _paving(x: float, z: float, near_y: float) -> void:
	var y := _ground(x, z, near_y)
	if y == -INF or absf(y - near_y) > 0.9:
		return
	var tile := _box(Vector3(x, y, z), Vector3(_rng.randf_range(1.3, 2.1), 0.14, _rng.randf_range(1.3, 2.1)), FLOOR.darkened(_rng.randf_range(-0.1, 0.25)), false)
	tile.rotation = Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.05, 0.05))
	_lay(tile, x, z, y)


func _gate() -> void:
	_block(-67.0, -51.0, -3.0, 3.0, 0.8, FLOOR, -0.8)   # the bridge
	for x in [-62.0, -56.0]:
		_block(x - 0.8, x + 0.8, -2.5, 2.5, 13.0, STONE, -13.8)
	for z in [-2.8, 2.8]:
		_block(-66.0, -52.0, z - 0.2, z + 0.2, 1.0)
	_block(-47.0, -45.0, -11.0, -3.5, 8.0)   # gate wall with its opening
	_block(-47.0, -45.0, 3.5, 11.0, 8.0)
	_block(-47.0, -45.0, -3.5, 3.5, 2.5, TRIM, 5.5)
	_block(-47.0, -41.0, -16.0, -11.0, 13.0)   # a high tower and a broken stump
	_block(-48.0, -44.0, 7.0, 11.5, 5.0)
	_sign("GATE", Vector3(-46, 10.5, 0))
	_history(Vector3(-44.4, 0, 7.5), true)


func _courtyard() -> void:
	_block(-3.0, 3.0, 3.0, 9.0, 0.9, TRIM)   # dry basin, off the middle
	_block(-0.8, 0.8, 5.2, 6.8, 3.6)
	for p in [[-15, -9, 6.0], [-12, -2, 2.0], [-13, 11, 4.5], [4, -13, 6.0], [11, -11, 3.5], [9, 13, 6.0], [-3, 15, 1.4]]:
		_block(p[0] - 0.8, p[0] + 0.8, p[1] - 0.8, p[1] + 0.8, p[2])
	_block(-11.0, -9.0, 14.0, 20.0, 4.0)   # remains of side buildings
	_block(-18.0, -11.0, 18.0, 20.0, 2.5)
	_block(-2.0, 8.0, -19.0, -17.0, 5.0)
	_sign("COURTYARD", Vector3(0, 7, 0))
	for z in [-3.5, 5.5, 12.0]:   # statues on plinths, not quite in a line
		var x: float = 16.0 + absf(z - 5.5) * 0.25
		_block(x - 0.8, x + 0.8, z - 0.8, z + 0.8, 1.2, TRIM)
		_block(x - 0.5, x + 0.5, z - 0.5, z + 0.5, 3.0, STONE, 1.2)
	_sign("history", Vector3(17, 5.4, 5.5))


func _throne_hall() -> void:
	_house(43.0, 69.0, -11.0, 11.0, 11.0, {"w": [0.0, 7.0], "e": [0.0, 3.5], "n": [-6.0, 3.0], "s": [6.0, 3.0]})
	for x in [49.0, 56.0, 63.0]:
		for z in [-6.0, 6.0]:
			_block(x - 0.7, x + 0.7, z - 0.7, z + 0.7, 11.0)
	_block(63.5, 68.5, -9.0, -2.5, 0.4, TRIM)   # dais, beside the way through
	_block(64.5, 68.5, -8.0, -3.5, 0.4, TRIM, 0.4)
	_block(67.0, 68.3, -6.8, -4.7, 3.6, TRIM, 0.8)
	_sign("THRONE HALL", Vector3(41, 13.5, 0))
	_history(Vector3(53.0, 0, 10.2), false, 10.0)


func _treasure_room() -> void:
	_house(87.0, 100.0, -6.0, 6.0, 6.0, {"w": [0.0, 3.0], "n": [0.5, 3.0]})
	for z in [-3.5, 0.0, 3.5]:
		_block(97.0, 99.0, z - 0.8, z + 0.8, 1.2, TRIM)
	_sign("TREASURE ROOM", Vector3(85, 8, 0))
	_history(Vector3(83.0, 0, -9.0), false, 4.0)


func _sanctuary() -> void:
	_house(-11.0, 11.0, -61.0, -43.0, 12.0, {"s": [0.0, 5.0], "w": [0.0, 3.0], "e": [0.0, 3.0]})
	_block(-13.0, -9.0, -45.0, -41.0, 17.0)   # one spire, seen from far off
	for x in [-5.5, 5.5]:
		for z in [-48.0, -54.0]:
			_block(x - 0.5, x + 0.5, z - 0.5, z + 0.5, 12.0)
	_block(-2.5, 2.5, -59.5, -56.5, 0.5, TRIM)
	_block(-1.3, 1.3, -58.8, -57.2, 1.1, TRIM, 0.5)
	_sign("SANCTUARY", Vector3(0, 14, -42))
	_history(Vector3(-10.2, 0, -57.0), true, 5.0)


func _workshop() -> void:
	_house(-14.0, 12.0, 43.0, 60.0, 7.5, {"n": [3.0, 6.0], "w": [0.0, 3.0], "e": [0.0, 3.0]})
	_block(4.0, 9.0, 52.0, 57.0, 1.4, TRIM)   # forge
	_block(5.5, 7.5, 53.5, 55.5, 6.1, STONE, 1.4)
	for x in [-11.0, -7.0, -3.0]:   # half-made golems on their stands
		_block(x - 1.1, x + 1.1, 55.5, 58.0, 0.5, TRIM)
		_block(x - 0.6, x + 0.6, 56.2, 57.4, 2.2 if x > -10.0 else 1.1, STONE, 0.5)
	_sign("WORKSHOP", Vector3(3, 9.5, 41))
	_history(Vector3(11.2, 0, 56.5), true, 5.0)


## A carved panel; `along_z` says which way it runs.
func _history(at: Vector3, along_z: bool, width := 4.0) -> void:
	var size := Vector3(0.35, 3.0, width) if along_z else Vector3(width, 3.0, 0.35)
	_box(at + Vector3(0, 2.1, 0), size, TRIM)
	_box(at + Vector3(0, 2.1, 0), size + Vector3(0.1, -2.2, 0.1), FLOOR, false)
	_sign("history", at + Vector3(0, 4.4, 0))


func _tube(pts: Array, radii: Array, lift: Vector3) -> Dictionary:
	var points := []
	for i in pts.size():
		var q: Vector3 = pts[i] + lift
		points.append([q.x, q.y + radii[i] - 0.3, q.z])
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
		var disc := _box(p + Vector3(0, -0.42, 0), Vector3(7.6, 0.05, 7.6), FLOOR, false)
		var cm := CylinderMesh.new()
		cm.top_radius = 3.4
		cm.bottom_radius = 3.4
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
		var lat := dir.cross(Vector3.UP)
		if n < 3:
			_views.append([mid - dir * (length * 0.5 - 0.5), mid + dir * 4.0, -0.55])
		_beam(mid + Vector3(0, -0.2, 0), Vector3(length, 0.5, 4.2), dir, TRIM)
		_beam(mid + Vector3(0, -2.6, 0), Vector3(1.6, 4.4, 3.4), dir)
		for s in [-1.9, 1.9]:
			var x := -length * 0.5 + 0.8
			while x < length * 0.5 - 0.5:
				if _rng.randf() < 0.75:
					_beam(mid + dir * x + lat * s + Vector3(0, 0.4, 0), Vector3(1.2, _rng.randf_range(0.4, 0.8), 0.35), dir)
				x += 1.5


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


## Tilts a flat stone to lie along the floor under it.
func _lay(stone: Node3D, x: float, z: float, y: float) -> void:
	var xa := _ground(x - 0.6, z, y)
	var xb := _ground(x + 0.6, z, y)
	var za := _ground(x, z - 0.6, y)
	var zb := _ground(x, z + 0.6, y)
	if minf(xa, minf(xb, minf(za, zb))) == -INF:
		return
	var up := Vector3((xa - xb) / 1.2, 1.0, (za - zb) / 1.2).normalized()
	stone.basis = Basis(Quaternion(Vector3.UP, up)) * stone.basis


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
				var d := 0.0
				while d < a.distance_to(b):
					var q := a + dir * d
					for s in [-1.0, 0.0, 1.0]:
						if _rng.randf() < 0.82:
							var at: Vector3 = q + lat * s * 1.25
							var y := _ground(at.x, at.z, q.y)
							if y > -INF and absf(y - q.y) < 0.9:
								var tile := _beam(Vector3(at.x, y + 0.02, at.z), Vector3(1.35, 0.12, 1.15), dir, TRIM.darkened(_rng.randf_range(0.15, 0.4)), false)
								tile.rotation.y += _rng.randf_range(-0.12, 0.12)
								_lay(tile, at.x, at.z, y)
					for s in [-2.2, 2.2]:
						var at: Vector3 = q + lat * s
						var y := _ground(at.x, at.z, q.y)
						if _rng.randf() < 0.55 and y > -INF and absf(y - q.y) < 0.9:
							_beam(Vector3(at.x, y + 0.12, at.z), Vector3(1.1, _rng.randf_range(0.3, 0.55), 0.35), dir)
					d += 1.45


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
			var lat := dir.cross(Vector3.UP).normalized()
			if SITES.any(func(s: Array) -> bool: return s[0] != "Courtyard" and Vector2(mid.x - s[1].x, mid.z - s[1].z).length() < 20.0):
				continue
			var broken := n % 3 == 1
			for s in [-2.9, 2.9]:
				var at: Vector3 = mid + lat * s
				var y := _ground(at.x, at.z, mid.y)
				if y == -INF:
					y = mid.y
				var top: float = y + 1.8 if broken and s > 0.0 else mid.y + 4.4
				_beam(Vector3(at.x, (y - 0.8 + top) * 0.5, at.z), Vector3(1.0, top - y + 0.8, 1.0), dir)
				_beam(Vector3(at.x, y + 0.1, at.z), Vector3(1.4, 0.5, 1.4), dir, TRIM)
			if broken:   # the lintel lies beside the road
				var fell := _beam(mid + lat * 2.4 + dir * 2.0 + Vector3(0, 0.35, 0), Vector3(4.2, 0.7, 0.9), (dir + lat * 0.35).normalized(), TRIM)
				fell.rotation.z = 0.12
			else:
				_beam(mid + Vector3(0, 4.5, 0), Vector3(1.1, 0.8, 7.2), dir, TRIM)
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
		var face := c + dir * (d - 0.5)
		var lat := dir.cross(Vector3.UP).normalized()
		if i < 3:
			_views.append([face - dir * 8.0, face + Vector3(0, 2.0, 0)])
		for s in [-2.3, 2.3]:
			_beam(face + lat * s + Vector3(0, 1.9, 0), Vector3(0.8, 4.2, 0.9), lat)
		_beam(face + Vector3(0, 4.3, 0), Vector3(5.8, 0.8, 1.1), lat, TRIM)
		_beam(face + dir * 0.3 + Vector3(0, 2.0, 0), Vector3(3.8, 3.4, 0.4), lat, FLOOR)
		for k in 5:
			_beam(face - dir * 0.05 + lat * (k - 2) * 0.75 + Vector3(0, 2.2 + (k % 2) * 0.35, 0), Vector3(0.28, _rng.randf_range(0.9, 1.8), 0.15), lat, TRIM.darkened(0.2), false)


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
			var size := Vector3(_rng.randf_range(0.3, 1.1), _rng.randf_range(0.2, 0.55), _rng.randf_range(0.3, 0.9))
			var stone := _box(Vector3(at.x, y + size.y * 0.3, at.z), size, STONE.darkened(_rng.randf_range(0.1, 0.4)), false)
			stone.rotation = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0, TAU), _rng.randf_range(-0.4, 0.4))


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


## Jump spots in front of one example of each shape that stands on the floor.
func _floor_spots() -> void:
	_spots = PARTS.duplicate()
	for e in [[0, "SHAPE: room pool"], [1, "SHAPE: raised ledge"], [3, "SHAPE: rock humps"], [2, "SHAPE: tilted plates"]]:
		var c: Vector3 = CAVES[e[0]][0]
		var a := _free_side(c)
		var out := Vector3(cos(a), 0, sin(a))
		var at := c - out * 5.0
		var y := _ground(at.x, at.z, c.y)
		at.y = (y if y > -INF else c.y) + 0.2
		_spots.append([e[1], at, c + out * 5.0])
	var q: Vector3 = SITES[1][1]
	_spots.append(["SHAPE: courtyard basin (stand-in for a dry fountain)", q + Vector3(-8, 0.5, 6), q + Vector3(0, 1.5, 6)])


func _jump(i: int) -> void:
	_part = wrapi(i, 0, _spots.size())
	var at: Vector3 = _spots[_part][1]
	var look: Vector3 = _spots[_part][2]
	if _hint != null:
		_hint.text = "%s   (%d / %d, PageUp / PageDown)" % [_spots[_part][0], _part + 1, _spots.size()]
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
