extends Node3D
## Block-out of the dwarf city that is meant to replace area r4 (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md).
## Real cave geometry from the game's generator, buildings as plain blocks: judge distances, layout and sight lines.
## Not part of the game or the export. West (-X) is the way in.
## Run: godot --path . debug/city_blockout.tscn           (PageUp / PageDown jumps between the sites)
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
]

var player: Player
var cave: CaveWorld
var _part := 0
var _mats := {}
var _at := Vector3.ZERO   # added to everything a site builder places
var _rng := RandomNumberGenerator.new()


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
	_remains()
	_history(Vector3(-18.0, 0, -52.0), true, 3.0)
	player = Player.new()
	player.immortal = true
	add_child(player)
	_jump(0)
	var layer := CanvasLayer.new()
	add_child(layer)
	var hint := BandLabel.new()
	hint.text = "Block-out. PageUp / PageDown: next site. Close the window to quit."
	layer.add_child(hint)
	hint.position = Vector2(24, 24)
	var args := OS.get_cmdline_user_args()
	if args.has("--walk"):
		_walk()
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
	for cv in CAVES:
		var c: Vector3 = cv[0]
		halls.append({"center": [c.x, c.y + 2.5, c.z], "radii": [cv[1], cv[2], cv[3]], "radius_low": 2.7})
		for i in mini(int(cv[4]), 2):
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
	for p in PASSAGES:
		var points := []
		var radii := []
		for q in p[1]:
			points.append([q[0], q[1] + p[0] - 0.3, q[2]])
			radii.append(p[0])
		tubes.append({"points": points, "radius": radii})
	var data := {"halls": halls, "tubes": tubes, "slabs": slabs, "solids": solids, "seed": 5521, "cell": 1.0, "chunk": 32,
		"noise": {"amp_big": 1.6, "amp_small": 0.3, "freq_big": 0.055, "freq_small": 0.2},
		"bounds": {"min": [-130.0, -14.0, -92.0], "max": [92.0, 28.0, 82.0]},
		"look": {"floor": [0.25, 0.235, 0.22], "wall": [0.2, 0.2, 0.205], "ceil": [0.13, 0.135, 0.15], "accent": [0.55, 0.56, 0.6],
			"contrast": 0.8, "crack_amount": 0.18, "strata": 0.2, "pattern_scale": 0.16}}
	cave = CaveWorld.new()
	add_child(cave)
	var t := Time.get_ticks_msec()
	cave.build(data, "city_blockout")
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


func _jump(i: int) -> void:
	_part = wrapi(i, 0, PARTS.size())
	var at: Vector3 = PARTS[_part][1]
	var look: Vector3 = PARTS[_part][2]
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
	if player.global_position.y < -8.0:
		_jump(_part)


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
