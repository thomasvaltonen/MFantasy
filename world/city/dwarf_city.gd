class_name DwarfCity
extends Node3D
## The dead dwarf city of area r4 (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md): stonework, water, bridges, the old roads and the
## carvings, placed on the cave that tools/gen_city_cave.gd shaped. The plan comes from the area data (`def.city`).

const AMBIENT := 0.55   # the stone is open to the light that falls from the cracks: never as black as the tunnels elsewhere
const FALL_Y := -3.2   # below this the player is in the water or the chasm and is carried back to solid ground
const HISTORY_XP := 40.0   # for having read every carving
## Floors of the buildings and their porches (x, z, width, depth): the loose road stones and paving stay outside them.
const INDOORS: Array[Rect2] = [Rect2(-29.5, 31.0, 27.0, 23.5), Rect2(-1.7, -76.3, 23.0, 19.0), Rect2(34.5, -28.7, 27.0, 23.0), Rect2(61.5, 7.0, 14.0, 13.0)]
## What the carvings tell, in reading order from the gate inwards: [id, title, what is seen, what a trained eye adds, story mark]
## A carving with a story mark shows its last line to anyone and is remembered, so it can be told to someone later.
const HISTORY := [
	["gate", "Carving at the gate", "Dwarfs lay down their axes before an open gate. Above them: the first hall of the diggers.", "Beneath, one line cut deeper than the rest: no stranger passes armed."],
	["court", "Carving in the courtyard", "Three rulers stand side by side. The first holds a pick, the second a hammer.", "The third has no face. The stone was left smooth on purpose."],
	["throne", "The long relief", "The diggers go down, hall under hall, until something below them opens its eyes.", "The one on the high seat points at the stone itself, and figures rise from it."],
	["workshop", "Carving over the work stands", "Hands shape a figure, set a word in its chest and send it to stand at a door.", "The last mark is a single command: let nothing through. No word to end it was ever cut."],
	["sanctuary", "The list of names", "Row after row of names, each with a small mark for those who left.", "The rows stop partway across the wall, in the middle of a name."],
	["edge", "Scratches by the way out", "Many feet, drawn small, all going one way.", "One figure is drawn alone, facing a guardian that raises its arm against it."],
	["vault", "Carving beside the treasure house", "Chests carried in, a door closed, two guardians turned to face whoever comes.", "One thing was not left here. It is shown apart, and only a dwarf's hand is drawn reaching for it.", "heirloom_hint"],
]
## [history id, x, z, yaw, width]
const PANELS := [
	["gate", -84.0, 0.0, -PI * 0.5, 3.6], ["edge", -18.0, -52.0, PI * 0.5, 3.0], ["throne", 45.0, -7.2, PI, 9.0], ["vault", 72.0, 10.2, 0.0, 3.6],
	["sanctuary", 0.0, -71.0, PI * 0.5, 4.6], ["workshop", -5.4, 43.0, -PI * 0.5, 4.6], ["court", -5.1, 15.5, PI * 0.5, 3.4],
]

var region: Region
var plan: Dictionary
var _rng := RandomNumberGenerator.new()
var _loose: DwarfMasonry   # stonework placed in world coordinates (paving, kerbs, rubble)
var _safe := Vector3.ZERO
var _water_mat: StandardMaterial3D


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
	region.ambient_floor = maxf(region.ambient_floor, AMBIENT)
	if region.env != null:
		region.env.ambient_light_energy = maxf(region.env.ambient_light_energy, AMBIENT)
	_loose = _kit(Vector3.ZERO, 0.0)
	var sites := {}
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
	_kit(sites["throne"] + Vector3(10.0, 0, -5.8), -PI * 0.5).build_throne()
	_panels()
	_water()
	_bridges()
	_roads()
	_supports(sites)
	_carved_faces()
	_rubble()
	_remains(sites)
	_lights(sites)
	for kit in get_children():
		if kit is DwarfMasonry:
			(kit as DwarfMasonry).combine(32.0 if kit == _loose else 0.0)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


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


## The ruins fade into the cave: broken paving thinning out from each site, and lone remains along the ways.
func _remains(sites: Dictionary) -> void:
	for s in plan["sites"]:
		if s[0] == "gate":
			continue
		var c := _v(s[1])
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
	for p in plan["passages"]:
		var a := _v(p[1][0])
		var b := _v(p[1][1])
		var steps := int(a.distance_to(b) / 2.3)
		for k in steps:
			var q := a.lerp(b, float(k) / steps)
			var nearest := 999.0
			for name in sites:
				if name != "gate":
					nearest = minf(nearest, Vector2(q.x - sites[name].x, q.z - sites[name].z).length())
			if _rng.randf() < clampf(1.4 - nearest / 28.0, 0.07, 0.8):
				_paving(q.x + _rng.randf_range(-1.5, 1.5), q.z + _rng.randf_range(-1.5, 1.5), q.y)
			if _rng.randf() < 0.07 and nearest > 14.0:
				var side: Vector3 = (b - a).cross(Vector3.UP).normalized() * (float(p[0]) * 0.65) * (1.0 if _rng.randf() < 0.5 else -1.0)
				var foot := _ground(q.x + side.x, q.z + side.z, q.y)
				if foot > -INF:
					_loose._pillar(Vector3(q.x + side.x, foot - 0.2, q.z + side.z), _rng.randf_range(0.7, 3.2), 1.1)


func _paving(x: float, z: float, near_y: float) -> void:
	var size := Vector2(_rng.randf_range(1.3, 2.1), _rng.randf_range(1.3, 2.1))
	var yaw := _rng.randf_range(-0.35, 0.35)
	var y := _flat_ground(x, z, near_y, size, yaw)
	if y == -INF or absf(y - near_y) > 0.5 or _indoors(x, z):
		return
	_loose.pave(Vector3(x, y, z), size, yaw)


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


## Broken paving with kerb stones, the same road from the gate onwards.
func _roads() -> void:
	for road in plan["roads"]:
		for n in road.size() - 1:
			var pts := _way_between(Vector2(road[n][0], road[n][1]), Vector2(road[n + 1][0], road[n + 1][1]))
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
							var turned := yaw + _rng.randf_range(-0.05, 0.05)
							var under := _flat_ground(at.x, at.z, q.y, Vector2(2.0, 2.0), turned)
							if absf(under - q.y) < 0.3 and not _indoors(at.x, at.z):
								_loose.pave(Vector3(at.x, under, at.z), Vector2(2.0, 2.0), turned)
					for s in [-2.35, 2.35]:
						var at: Vector3 = q + lat * s
						var y := _ground(at.x, at.z, q.y)
						if _rng.randf() < 0.5 and absf(y - q.y) < 0.3 and not _indoors(at.x, at.z):
							_loose.block(Vector3(at.x, y - 0.05, at.z), Vector3(1.2, _rng.randf_range(0.3, 0.55), 0.4), yaw + PI * 0.5)
					d += 2.0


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
func _carved_faces() -> void:
	var n := 0
	for i in [0, 2, 5, 6, 8, 10]:
		var c := _v(plan["caves"][i][0])
		var a: float = float(plan["caves"][i][2]) + 1.9
		var dir := Vector3(cos(a), 0, sin(a))
		var d := 3.0
		while d < 16.0 and region.cave.sdf.air(c + dir * d + Vector3(0, 2.0, 0)) < 0.0:
			d += 0.25
		var face := c + dir * (d - 0.8)
		_kit(Vector3(face.x, 0, face.z), atan2(-dir.x, -dir.z)).build_panel(3.8, "frieze_diggers" if n % 2 == 0 else "frieze_knots")
		n += 1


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


## Cold light from cracks high above each site; the caves between stay dim.
func _lights(sites: Dictionary) -> void:
	var fill := DirectionalLight3D.new()   # a faint slanting light, as in the approved block-out: the shapes of rock and stone stay readable
	fill.rotation_degrees = Vector3(-38, 55, 0)
	fill.light_color = Color(0.72, 0.74, 0.8)
	fill.light_energy = 0.4
	add_child(fill)
	var bounce := DirectionalLight3D.new()   # from the other side, fainter and warmer: without it half of every building is one flat shape
	bounce.rotation_degrees = Vector3(-24, -130, 0)
	bounce.light_color = Color(0.85, 0.74, 0.62)
	bounce.light_energy = 0.2
	add_child(bounce)
	for s in plan["sites"]:
		var l := OmniLight3D.new()
		l.position = sites[s[0]] + Vector3(3, 4.0 + float(s[3]) * 0.65, -2)
		l.light_color = Color(0.6, 0.72, 0.95)
		l.light_energy = 2.4
		l.omni_range = float(s[2]) * 1.7
		l.omni_attenuation = 0.8
		l.shadow_enabled = true
		# each shadowed light draws its building again: only the nearby ones do, a far one keeps its light without shadows
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90.0
		l.distance_fade_length = 20.0
		l.distance_fade_shadow = 38.0
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.add_to_group("light_sources")
		add_child(l)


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
	run.add_xp(HISTORY_XP, "The whole history of the city read")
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
