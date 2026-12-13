extends RoomFeatures
## The magma gecko habitat (13.12.2026, the user's reference sheet docs/plans/world/Magma/Magma_Env_Ref.jpeg and art direction): bold low-poly,
## broad lava rivers and one large pool, wide falls over basalt terraces, a few big cones with chunky smoke, pillars and stalactites, dark faceted
## rock. No thin cracks, veins or scattered pebbles. Data: data/room_features.json. Lava is decoration and does not hurt.

const LAVA_SHADER := preload("res://world/lava_flow.gdshader")

## Rock colours of the two habitats.
const TONES := {"basalt": Color(0.215, 0.175, 0.17), "ash": Color(0.34, 0.35, 0.38)}
## The colour of the light the lava throws: ash caves stay greyer.
const GLOW := {"basalt": Color(1.0, 0.46, 0.12), "ash": Color(1.0, 0.74, 0.58)}

var _rock_mats := {}
var _egg_mat: StandardMaterial3D
var _puff: ArrayMesh
var _channels: Array = []   ## [line, half width] of every river of this room
var _pools: Array = []      ## [centre, radius] of every pool
var _tone := "basalt"       ## the habitat of the room being built


func _build(space: Dictionary, parts: Array, seed_v: int) -> void:
	_reach = 48.0   # rivers run well past the room that owns them
	for p: Dictionary in parts:
		_tone = str(p.get("tone", _tone))
		if str(p["type"]) == "lava_river":
			_channels.append([_curve(p["points"], 0.9), float(p.get("width", 3.0)) * 0.5])
		elif str(p["type"]) == "lava_pool":
			_pools.append([Vector2(float(p["at_xz"][0]), float(p["at_xz"][1])), float(p.get("radius", 5.0))])
	super._build(space, parts, seed_v)


## Whether a point lies in a pool, or in a river (not counting `own`, whose bed only counts well inside, for tight bends).
func _in_lava(q: Vector2, margin: float, own: PackedVector2Array = PackedVector2Array()) -> bool:
	for pool: Array in _pools:
		if q.distance_to(pool[0]) < float(pool[1]) + margin:
			return true
	for ch: Array in _channels:
		var line: PackedVector2Array = ch[0]
		var half: float = float(ch[1]) + (-0.3 if line == own else margin)
		for i in line.size() - 1:
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, line[i], line[i + 1])) < half:
				return true
	return false


# --- shared pieces -----------------------------------------------------------------

## {"type":"magma_ground","at_xz":[x,z],"radius":22,"tone":"basalt"|"ash"}: the cave rock around the point turns into broad dark facets.
func _magma_ground(p: Dictionary) -> void:
	var f := _spot(p, "at")
	var xz: Array = p["at_xz"]
	var m := region.cave.material
	var zones: Array = m.get_meta("magma_zones") if m.has_meta("magma_zones") else []
	var tones: Array = m.get_meta("magma_tones") if m.has_meta("magma_tones") else []
	if zones.size() >= 6:
		return
	var tone: Color = TONES[str(p.get("tone", "basalt"))]
	zones.append(Vector4(float(xz[0]), f.y if f.y != -INF else float(p.get("y", _centre.y)), float(xz[1]), float(p.get("radius", 20.0))))
	tones.append(Vector4(tone.r, tone.g, tone.b, 1.0))
	m.set_meta("magma_zones", zones)
	m.set_meta("magma_tones", tones)
	m.set_shader_parameter("magma_zone", PackedVector4Array(zones))
	m.set_shader_parameter("magma_tone", PackedVector4Array(tones))
	m.set_shader_parameter("magma_n", zones.size())


func _stone_mat(tone: String) -> StandardMaterial3D:
	if not _rock_mats.has(tone):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = (TONES[tone] as Color) * 0.92
		mat.albedo_color.a = 1.0
		mat.roughness = 0.92
		_rock_mats[tone] = mat
	return _rock_mats[tone]


func _solid(mesh: ArrayMesh, xf: Transform3D, tone: String = "basalt") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _stone_mat(tone)
	m.transform = xf
	add_child(m)
	return m


func _glow(st: SurfaceTool, mat: Material) -> void:
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _lava_mat(along_uv: bool, speed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LAVA_SHADER
	m.set_shader_parameter("along_uv", along_uv)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("drift", Vector2(_rng.randf_range(-0.04, 0.04), _rng.randf_range(-0.04, 0.04)))
	return m


func _body(shape: Shape3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	body.add_child(cs)
	add_child(body)


## A light from the lava: broad and warm, so the facets around it catch it from one side.
func _glow_light(at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = GLOW[_tone]
	light.light_energy = energy * (1.0 if _tone == "basalt" else 0.75)
	light.omni_range = reach
	light.omni_attenuation = 1.3
	light.position = at
	light.add_to_group("light_sources")
	add_child(light)
	var flicker := create_tween().set_loops()
	flicker.tween_property(light, "light_energy", energy * (1.15 if _tone == "basalt" else 0.86), _rng.randf_range(0.9, 1.4)).set_trans(Tween.TRANS_SINE)
	flicker.tween_property(light, "light_energy", energy * (0.88 if _tone == "basalt" else 0.66), _rng.randf_range(0.9, 1.4)).set_trans(Tween.TRANS_SINE)


## A chunky faceted lump of unit radius: a coarse sphere with every corner pushed in or out, flat faces.
func _lump(rough: float, sides: int = 7, rings: int = 3) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = sides
	ball.rings = rings
	var arrays := ball.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pushed := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in idx:
		var v := verts[i]
		var key := Vector3i((v * 100.0).round())
		if not pushed.has(key):
			pushed[key] = v * (1.0 + _rng.randf_range(-rough, rough))
		st.add_vertex(pushed[key])
	st.generate_normals()
	return st.commit()


func _boulder_at(at: Vector3, size: float, tone: String, squash: float = 0.7) -> void:
	var s := Vector3(size * _rng.randf_range(0.85, 1.2), size * squash * _rng.randf_range(0.85, 1.15), size * _rng.randf_range(0.85, 1.2))
	_solid(_lump(0.22), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(s), at + Vector3(0, s.y * 0.35, 0)), tone)


## A slow plume of grey-white low-poly puffs.
func _plume(at: Vector3, size: float) -> void:
	if _puff == null:
		_puff = _lump(0.18, 7, 3)
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = 11
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = 0.55
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.05, 0.03, 0.02)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.3 * size
	p.scale_amount_max = 0.45 * size
	var curve := Curve.new()
	curve.max_value = 3.0
	curve.add_point(Vector2(0.0, 0.9))
	curve.add_point(Vector2(0.5, 1.7))
	curve.add_point(Vector2(1.0, 2.3))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.6, 0.6, 0.62, 0.7))
	grad.add_point(0.35, Color(0.6, 0.58, 0.57, 0.5))
	grad.set_color(grad.get_point_count() - 1, Color(0.42, 0.42, 0.44, 0.0))
	p.color_ramp = grad
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = Color(0.13, 0.135, 0.15)
	var mesh: ArrayMesh = _puff.duplicate()
	mesh.surface_set_material(0, mat)
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# --- rivers and pools --------------------------------------------------------------

## A smooth curve through the given points, sampled about every `step` metres.
func _curve(points: Array, step: float) -> PackedVector2Array:
	var pts: Array[Vector2] = []
	for q: Array in points:
		pts.append(Vector2(float(q[0]), float(q[1])))
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(2, int(ceil(p1.distance_to(p2) / step)))
		for k in n:
			var t := float(k) / float(n)
			out.append(p1.cubic_interpolate(p2, p0, p3, t))
	out.append(pts[pts.size() - 1])
	return out


## The floor under a point, held to the neighbour's height where a lookup jumps (a ledge or a hole).
func _ground_near(q: Vector2, last: float, level: float, jump: float = 0.9) -> float:
	var g := _drawn_floor(q.x, q.y, level)
	if g.y == -INF or absf(g.y - last) > jump:
		return last
	return g.y


## {"type":"lava_river","points":[[x,z],...],"width":3.0}: a broad channel of lava along the floor, banked on both sides by a continuous ridge of
## faceted basalt.
func _lava_river(p: Dictionary) -> void:
	var line := _curve(p["points"], 0.9)
	var level := float(p.get("y", _centre.y))
	var width := float(p.get("width", 3.0))
	var tone := str(p.get("tone", "basalt"))
	var first := _drawn_floor(line[0].x, line[0].y, level)
	var last_y := first.y if first.y != -INF else level - 4.0
	var lanes := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank := SurfaceTool.new()
	bank.begin(Mesh.PRIMITIVE_TRIANGLES)
	bank.set_smooth_group(-1)
	var prev: Array = []
	var prev_banks: Array = []
	var run := 0.0
	var ph := _rng.randf() * TAU
	var since_light := 3.0
	for i in line.size():
		var c := line[i]
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-dir.y, dir.x)
		var centre_floor := _drawn_floor(c.x, c.y, level)
		if centre_floor.y == -INF:
			prev = []
			prev_banks = []
			continue
		last_y = centre_floor.y
		var step := 0.0 if i == 0 else c.distance_to(line[i - 1])
		run += step
		since_light += step
		var w := width * (1.0 + 0.16 * sin(run * 0.33 + ph))
		var row: Array = []
		var hy := last_y
		for k in lanes + 1:
			var u := float(k) / float(lanes)
			var q := c + side * (u - 0.5) * w
			hy = _ground_near(q, last_y, level, 0.7)
			row.append(Vector3(q.x, hy + 0.12, q.y))
		# banks: on each side a ridge of three corners (inner foot, crest, outer foot), lumpy from section to section
		var banks: Array = []
		for s: float in [-1.0, 1.0]:
			var crest := _rng.randf_range(0.35, 0.8)
			var inner := c + side * s * (w * 0.5 - 0.05)
			var mid := c + side * s * (w * 0.5 + _rng.randf_range(0.45, 0.8))
			var outer := c + side * s * (w * 0.5 + _rng.randf_range(1.2, 1.9))
			var yi := _ground_near(inner, last_y, level)
			var ym := _ground_near(mid, yi, level)
			var yo := _ground_near(outer, ym, level)
			banks.append([Vector3(inner.x, yi + 0.02, inner.y), Vector3(mid.x, ym + crest, mid.y), Vector3(outer.x, yo - 0.25, outer.y)])
		if not prev.is_empty():
			for k in lanes:
				var u0 := float(k) / float(lanes)
				var u1 := float(k + 1) / float(lanes)
				var e0 := 1.0 - pow(absf(u0 - 0.5) * 2.0, 2.0)
				var e1 := 1.0 - pow(absf(u1 - 0.5) * 2.0, 2.0)
				for v in [[prev[k], u0, run - step, e0], [row[k], u0, run, e0], [row[k + 1], u1, run, e1], [prev[k], u0, run - step, e0], [row[k + 1], u1, run, e1], [prev[k + 1], u1, run - step, e1]]:
					st.set_color(Color(v[3], 0, 0))
					st.set_uv(Vector2(v[1], v[2]))
					st.add_vertex(v[0])
		if not prev_banks.is_empty() and i % 2 == 0:
			for s in 2:
				var a: Array = prev_banks[s]
				var b: Array = banks[s]
				var out := Vector3(side.x, 0.0, side.y) * (-1.0 if s == 0 else 1.0)
				var crest_at: Vector3 = b[1]
				var foot_at: Vector3 = b[0]
				if _in_lava(Vector2(crest_at.x, crest_at.z), 0.3, line) or _in_lava(Vector2(foot_at.x, foot_at.z), 0.0, line):
					continue   # no ridge across a pool, another river or the inside of a tight bend
				_face(bank, a[0], a[1], b[1], Vector3.UP - out)
				_face(bank, a[0], b[1], b[0], Vector3.UP - out)
				_face(bank, a[1], a[2], b[2], Vector3.UP + out)
				_face(bank, a[1], b[2], b[1], Vector3.UP + out)
		if i % 2 == 0:
			prev_banks = banks
		prev = row
		if since_light >= 6.0:
			since_light = 0.0
			_glow_light(Vector3(c.x, last_y + 1.1, c.y), 2.1, 9.0)
			_motes(Vector3(c.x, last_y + 0.9, c.y), Vector3(w * 0.4, 0.5, w * 0.4), Color(1.0, 0.55, 0.15), Vector3(0, 0.45, 0), 7, 0.035)
	_glow(st, _lava_mat(true, 0.6))
	bank.generate_normals()
	var ridge := bank.commit()
	if ridge != null and ridge.get_surface_count() > 0:
		_solid(ridge, Transform3D.IDENTITY, tone)


## {"type":"lava_pool","at_xz":[x,z],"radius":5}: one large pool ringed by big faceted boulders; the rim stays open where
## rivers run in and out.
func _lava_pool(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var radius := float(p.get("radius", 5.0))
	var level := float(p.get("y", _centre.y))
	var tone := str(p.get("tone", "basalt"))
	var sides := 30
	var rings := maxi(3, int(ceil(radius / 0.8)))
	var ph := _rng.randf() * TAU
	var shape: Array[Vector2] = []
	for i in sides:
		var a := TAU * float(i) / float(sides)
		shape.append(Vector2.from_angle(a) * radius * (0.9 + 0.1 * sin(a * 2.0 + ph) + 0.05 * sin(a * 3.0 - ph)))
	var pts: Array = []
	for r in rings + 1:
		var row: Array = []
		var y := f.y
		for i in sides:
			var q := Vector2(f.x, f.z) + shape[i] * (float(r) / float(rings))
			y = _ground_near(q, y if r == 0 else (pts[r - 1][i] as Vector3).y - 0.16, level, 0.7)
			row.append(Vector3(q.x, y + 0.16, q.y))
		pts.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		var h0 := 1.0 - pow(float(r) / float(rings), 3.0)
		var h1 := 1.0 - pow(float(r + 1) / float(rings), 3.0)
		for i in sides:
			var j := (i + 1) % sides
			for v in [[pts[r][i], h0], [pts[r + 1][i], h1], [pts[r + 1][j], h1], [pts[r][i], h0], [pts[r + 1][j], h1], [pts[r][j], h0]]:
				st.set_color(Color(v[1], 0, 0))
				st.add_vertex(v[0])
	_glow(st, _lava_mat(false, 0.0))
	for i in range(0, sides, 2):
		var out: Vector2 = Vector2(f.x, f.z) + shape[i] * 1.12
		var in_river := false
		for ch: Array in _channels:
			var line: PackedVector2Array = ch[0]
			for k in line.size() - 1:
				if out.distance_to(Geometry2D.get_closest_point_to_segment(out, line[k], line[k + 1])) < float(ch[1]) + 0.7:
					in_river = true
		if in_river:
			continue
		var g := _drawn_floor(out.x, out.y, level)
		if g.y == -INF or absf(g.y - f.y) > 2.2:
			continue
		_boulder_at(g + Vector3(0, -0.2, 0), _rng.randf_range(0.6, 1.15), tone, 0.75)
	for k in 3:
		var at := Vector2.from_angle(TAU * float(k) / 3.0 + ph) * radius * 0.45
		_glow_light(Vector3(f.x + at.x, f.y + 1.6, f.z + at.y), 2.0, radius * 2.2)
	_motes(f + Vector3(0, 1.4, 0), Vector3(radius * 0.7, 0.8, radius * 0.7), Color(1.0, 0.55, 0.15), Vector3(0, 0.55, 0), 36, 0.04)


## {"type":"lava_fall","at_xz":[x,z],"wall_xz":[x,z],"width":2.4,"height":11}: a tall fall of lava down the wall found beyond "at", from high up
## into a boulder-ringed foot.
func _lava_fall(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var w: Array = p["wall_xz"]
	var dir := Vector3(float(w[0]) - f.x, 0.0, float(w[1]) - f.z).normalized()
	var side := dir.cross(Vector3.UP)
	var width := float(p.get("width", 2.4))
	var tone := str(p.get("tone", "basalt"))
	var top := f.y + float(p.get("height", 11.0))
	var near := 16.0   # the closest the wall comes anywhere up the fall
	var y := f.y + 1.2
	while y < top:
		var d := 0.0
		while d < 16.0 and region.cave.sdf.air(Vector3(f.x, y, f.z) + dir * (d + 0.3)) < 0.0:
			d += 0.3
		if d > 1.0:
			near = minf(near, d)
		y += 0.8
	if near >= 16.0:
		return
	var at_wall := f + dir * (near - 0.2)
	var ground := _drawn_floor(at_wall.x - dir.x * 0.8, at_wall.z - dir.z * 0.8, f.y + 2.0)
	var foot_y := (ground.y if ground.y != -INF else f.y) + 0.1
	top = minf(top, f.y + maxf(4.0, _headroom(Vector3(at_wall.x - dir.x, foot_y, at_wall.z - dir.z), 16.0) + 0.5))
	# the rock face it runs down
	for s: float in [-0.55, 0.55]:
		_solid(_shaft(width * 0.75, width * 0.6, top - foot_y + 1.0), Transform3D(Basis.IDENTITY, Vector3(at_wall.x, foot_y - 0.8, at_wall.z) + side * s * width + dir * width * 1.15), tone)
	_solid(_shaft(width * 0.8, width * 0.7, top - foot_y + 0.6), Transform3D(Basis.IDENTITY, Vector3(at_wall.x, foot_y - 0.8, at_wall.z) + dir * width * 1.35), tone)
	var profile: Array[Vector3] = []   # the fall's centre line from the top down
	var steps := 8
	for k in steps + 1:
		var t := float(k) / float(steps)
		profile.append(Vector3(at_wall.x, lerpf(top, foot_y + 0.5, t), at_wall.z) - dir * (0.15 + 0.5 * t * t))
	profile.append(Vector3(at_wall.x, foot_y, at_wall.z) - dir * 1.3)
	var lanes := 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	for k in profile.size() - 1:
		var a := profile[k]
		var b := profile[k + 1]
		var seg := a.distance_to(b)
		var wa := width * (0.8 + 0.4 * float(k) / float(profile.size()))
		var wb := width * (0.8 + 0.4 * float(k + 1) / float(profile.size()))
		for l in lanes:
			var u0 := float(l) / float(lanes)
			var u1 := float(l + 1) / float(lanes)
			var e0 := 1.0 - pow(absf(u0 - 0.5) * 2.0, 2.0)
			var e1 := 1.0 - pow(absf(u1 - 0.5) * 2.0, 2.0)
			for v in [[a + side * (u0 - 0.5) * wa, u0, run, e0], [b + side * (u0 - 0.5) * wb, u0, run + seg, e0], [b + side * (u1 - 0.5) * wb, u1, run + seg, e1],
					[a + side * (u0 - 0.5) * wa, u0, run, e0], [b + side * (u1 - 0.5) * wb, u1, run + seg, e1], [a + side * (u1 - 0.5) * wa, u1, run, e1]]:
				st.set_color(Color(v[3], 0, 0))
				st.set_uv(Vector2(v[1], v[2]))
				st.add_vertex(v[0])
		run += seg
	_glow(st, _lava_mat(true, 2.2))
	# the rock mouth at the top and the rocks the fall strikes
	var mouth: Vector3 = profile[0]
	for s: float in [-1.0, 1.0]:
		_boulder_at(mouth + side * s * width * 0.75 + Vector3(0, -0.4, 0), 1.1, tone, 1.1)
	_boulder_at(mouth + Vector3(0, 0.3, 0) + dir * 0.4, width * 0.75, tone, 0.7)
	var base: Vector3 = profile[profile.size() - 1]
	for s: float in [-1.0, 1.0]:
		var at := base + side * s * (width * 0.75)
		_boulder_at(Vector3(at.x, foot_y - 0.3, at.z), 0.9, tone)
	_plume(base + Vector3(0, 0.2, 0), 0.9)
	_glow_light(base - dir * 1.2 + Vector3(0, 1.4, 0), 2.4, 10.0)
	_glow_light(mouth.lerp(base, 0.35) - dir * 1.4, 2.0, 10.0)
	_motes(base + Vector3(0, 0.8, 0), Vector3(1.2, 0.6, 1.2), Color(1.0, 0.55, 0.15), Vector3(0, 0.7, 0), 20, 0.04)


# --- terraces, cones and eggs ------------------------------------------------------

## One triangle turned to face `outward` (Godot's front face winds the other way from the right-hand normal).
func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	if (b - a).cross(c - a).dot(outward) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## A basalt slab: an outline (local xz around `centre`) pushed up from `bottom` to `top`, its sides broad column faces, the top edge chamfered.
## Returns the mesh's points for the collision hull.
func _basalt_slab(st: SurfaceTool, outline: Array, centre: Vector3, bottom: float, top: float) -> Array:
	var n := outline.size()
	var hull: Array = []
	var lo: Array = []
	var hi: Array = []
	var inner: Array = []
	for i in n:
		var q: Vector2 = outline[i]
		var col := 1.0 + (0.08 if i % 2 == 0 else -0.05)   # columns: every other face stands proud
		var w := Vector3(centre.x + q.x * col, 0.0, centre.z + q.y * col)
		var step := _rng.randf_range(-0.08, 0.08)
		lo.append(Vector3(w.x, bottom, w.z))
		hi.append(Vector3(w.x, top - 0.18 + step, w.z))
		inner.append(Vector3(centre.x + q.x * 0.86, top + step * 0.5, centre.z + q.y * 0.86))
	var mid := Vector3(centre.x, top, centre.z)
	var c0 := Vector3(centre.x, 0.0, centre.z)
	for i in n:
		var j := (i + 1) % n
		var out := ((lo[i] as Vector3) + (lo[j] as Vector3) - c0 * 2.0)
		out.y = 0.0
		_face(st, lo[i], hi[i], hi[j], out)
		_face(st, lo[i], hi[j], lo[j], out)
		_face(st, hi[i], inner[i], inner[j], out + Vector3.UP)
		_face(st, hi[i], inner[j], hi[j], out + Vector3.UP)
		_face(st, inner[i], mid, inner[j], Vector3.UP)
	hull.append_array(lo)
	hull.append_array(inner)
	return hull


## {"type":"terrace","at_xz":[x,z],"toward_xz":[x,z],"steps":3,"width":8,"depth":7,"rise":0.7,"fall":true,"fall_width":2.2,"eggs":2}: broad basalt
## ledges climbing away from `toward` (the lava below). With "fall", a wide sheet of lava wells up on the top step and pours over every lip down to
## the floor; "eggs" glowing clutches sit on the steps. Solid: one convex body, a slope the player can climb.
func _terrace(p: Dictionary) -> void:
	var base := _spot(p, "at")
	var to := _spot(p, "toward")
	if base.y == -INF:
		return
	var fwd := Vector3(to.x - base.x, 0.0, to.z - base.z).normalized() if to.y != -INF else _fwd
	var side := fwd.cross(Vector3.UP)
	var tone := str(p.get("tone", "basalt"))
	var n := int(p.get("steps", 3))
	var width := float(p.get("width", 8.0))
	var depth := float(p.get("depth", 7.0))
	var rise := float(p.get("rise", 0.7))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var hull: Array = []
	var tops: Array[float] = []
	var fronts: Array[float] = []
	var lo_all := INF
	var prev_top := -INF
	var g_ref := 0.0
	for i in n:
		var f_front := -depth * 0.5 + depth * float(n - i) / float(n)
		var f_back := -depth * 0.5
		var w := width * (1.0 - 0.14 * float(i))
		# the top clears the floor along this step's own strip (the part not covered by the next step)
		var g_lo := INF
		var g_sum := 0.0
		var g_n := 0
		var strip0 := f_front - depth / float(n)
		for a in 4:
			for b in 3:
				var q := base + fwd * lerpf(strip0, f_front, float(a) / 3.0) + side * (w * (float(b) / 2.0 - 0.5) * 0.9)
				var g := _drawn_floor(q.x, q.z, base.y + 4.0)
				if g.y != -INF:
					g_lo = minf(g_lo, g.y)
					g_sum += g.y
					g_n += 1
					lo_all = minf(lo_all, g.y)
		if g_n == 0:
			g_lo = base.y
			g_sum = base.y
			g_n = 1
		if i == 0:
			g_ref = g_lo   # the steps rise from the floor at the foot; further back they stand out of the slope
		var top := maxf(maxf(g_ref + rise * float(i + 1), g_sum / float(g_n) + 0.2), prev_top + rise * 0.6)
		prev_top = top
		var outline: Array = []
		var centre_f := (f_front + f_back) * 0.5
		var half_d := (f_front - f_back) * 0.5
		var pts := 10
		for k in pts:
			var a2 := TAU * float(k) / float(pts)
			var cx := cos(a2)
			var cz := sin(a2)
			var sq := Vector2(signf(cx) * pow(absf(cx), 0.55), signf(cz) * pow(absf(cz), 0.55))
			var rough := _rng.randf_range(0.88, 1.1)
			var wv := fwd * (centre_f + sq.x * half_d * rough) + side * (sq.y * w * 0.5 * rough)
			outline.append(Vector2(wv.x, wv.z))
		tops.append(top)
		fronts.append(f_front)
		hull.append_array(_basalt_slab(st, outline, Vector3(base.x, 0.0, base.z), 0.0, top))
	if lo_all == INF:
		lo_all = base.y
	# the slabs were built down to y = 0: lift that bottom ring to just below the lowest floor
	st.generate_normals()
	var arrays := st.commit().surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in verts.size():
		if verts[k].y == 0.0:
			verts[k].y = lo_all - 0.5
	arrays[Mesh.ARRAY_VERTEX] = verts
	var fixed := ArrayMesh.new()
	fixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_solid(fixed, Transform3D.IDENTITY, tone)
	var shape_pts := PackedVector3Array()
	for v: Vector3 in hull:
		shape_pts.append(Vector3(v.x, lo_all - 0.5 if v.y == 0.0 else v.y, v.z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = shape_pts
	_body(shape, Vector3.ZERO)
	if bool(p.get("fall", true)):
		var lat := side * _rng.randf_range(-0.08, 0.08) * width
		var fw := float(p.get("fall_width", 2.2))
		var path: Array = []
		path.append(base + fwd * (fronts[n - 1] - depth / float(n) * 0.7) + lat + Vector3(0, tops[n - 1] - base.y + 0.06, 0))
		for i in range(n - 1, -1, -1):
			var lip := base + fwd * (float(fronts[i]) + 0.12) + lat
			path.append(Vector3(lip.x, tops[i] + 0.06, lip.z))
			var below := lip + fwd * 0.3
			var land: float = (tops[i - 1] + 0.06) if i > 0 else -INF
			if i == 0:
				var g := _drawn_floor(below.x, below.z, tops[0])
				land = (g.y + 0.1) if g.y != -INF else lo_all + 0.1
			path.append(Vector3(below.x, land, below.z))
			if i == 0:
				_plume(Vector3(below.x, land + 0.1, below.z), 0.7)
				_motes(Vector3(below.x, land + 0.4, below.z), Vector3(fw * 0.5, 0.3, 0.4), Color(1.0, 0.55, 0.15), Vector3(0, 0.5, 0), 14, 0.035)
		var fs := SurfaceTool.new()
		fs.begin(Mesh.PRIMITIVE_TRIANGLES)
		var run := 0.0
		for k in path.size() - 1:
			var a3: Vector3 = path[k]
			var b3: Vector3 = path[k + 1]
			var half := side * fw * (0.5 + 0.12 * float(k) / float(path.size()))
			var seg := a3.distance_to(b3)
			for l in 4:
				var u0 := float(l) / 4.0
				var u1 := float(l + 1) / 4.0
				var e0 := 1.0 - pow(absf(u0 - 0.5) * 2.0, 2.0)
				var e1 := 1.0 - pow(absf(u1 - 0.5) * 2.0, 2.0)
				var l0 := half * (u0 - 0.5) * 2.0
				var l1 := half * (u1 - 0.5) * 2.0
				for v in [[a3 + l0, u0, run, e0], [b3 + l0, u0, run + seg, e0], [b3 + l1, u1, run + seg, e1], [a3 + l0, u0, run, e0], [b3 + l1, u1, run + seg, e1], [a3 + l1, u1, run, e1]]:
					fs.set_color(Color(v[3], 0, 0))
					fs.set_uv(Vector2(v[1], v[2]))
					fs.add_vertex(v[0])
			run += seg
		_glow(fs, _lava_mat(true, 1.3))
		var mid: Vector3 = path[path.size() / 2]
		_glow_light(mid + fwd * 1.4 + Vector3(0, 1.0, 0), 2.6, 11.0)
	for e in int(p.get("eggs", 0)):
		var i := mini(e, n - 1)
		var f_at := float(fronts[i]) - depth / float(n) * 0.5
		var s_at := (0.39 if e % 2 == 0 else -0.39) * width * (1.0 - 0.14 * i)
		var q := base + fwd * f_at + side * s_at
		_clutch_at(Vector3(q.x, tops[i], q.z), _rng.randi_range(4, 6), tone, false)


## {"type":"cone","at_xz":[x,z],"radius":3,"height":2.6,"smoke":1.4}: a volcanic cone of broad facets with a pool of lava in its crater and a
## plume. A low, wide one reads as a steaming crater. Solid.
func _cone(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var r := float(p.get("radius", 3.0))
	var h := float(p.get("height", 2.6))
	var tone := str(p.get("tone", "basalt"))
	var sides := 9
	var profile := [[1.0, -0.35], [0.9, 0.08], [0.66, 0.5], [0.46, 1.0], [0.37, 0.96], [0.27, 0.72]]   # [radius share, height share]
	var rings: Array = []
	for pr: Array in profile:
		var ring: Array = []
		for i in sides:
			var a := TAU * (float(i) + _rng.randf_range(-0.2, 0.2)) / float(sides)
			var k := _rng.randf_range(0.86, 1.14)
			ring.append(Vector3(cos(a) * r * float(pr[0]) * k, h * float(pr[1]) * _rng.randf_range(0.92, 1.08), sin(a) * r * float(pr[0]) * k))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in rings.size() - 1:
		var inside := float(profile[j + 1][1]) < float(profile[j][1])   # past the rim: the crater wall faces in
		for i in sides:
			var n := (i + 1) % sides
			var radial: Vector3 = rings[j][i]
			radial.y = 0.0
			var out := (-radial + Vector3.UP * 0.5) if inside else radial
			_face(st, rings[j][i], rings[j + 1][i], rings[j + 1][n], out)
			_face(st, rings[j][i], rings[j + 1][n], rings[j][n], out)
	st.generate_normals()
	_solid(st.commit(), Transform3D(Basis.IDENTITY, f), tone)
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crater: Array = rings[rings.size() - 1]
	var mid := f + Vector3(0, h * 0.74, 0)
	for i in sides:
		var n2 := (i + 1) % sides
		for v in [[mid, 1.0], [f + (crater[i] as Vector3), 0.55], [f + (crater[n2] as Vector3), 0.55]]:
			ls.set_color(Color(v[1], 0, 0))
			ls.add_vertex(v[0])
	_glow(ls, _lava_mat(false, 0.0))
	_plume(mid + Vector3(0, 0.3, 0), float(p.get("smoke", 1.3)))
	_motes(mid + Vector3(0, 1.0, 0), Vector3(r * 0.25, 0.8, r * 0.25), Color(1.0, 0.55, 0.15), Vector3(0, 0.7, 0), 14, 0.04)
	_glow_light(f + Vector3(0, h + 0.9, 0), 2.2, maxf(8.0, r * 3.2))
	var hull := PackedVector3Array()
	for j in 4:
		for v: Vector3 in rings[j]:
			hull.append(f + v * Vector3(0.92, 1.0, 0.92))
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	_body(shape, Vector3.ZERO)


## {"type":"clutch","at_xz":[x,z],"count":5}: magma gecko eggs, big glowing nodes in a ring of stone.
func _clutch(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	_clutch_at(f, int(p.get("count", 5)), str(p.get("tone", "basalt")), true)


func _clutch_at(f: Vector3, count: int, tone: String, lit: bool) -> void:
	if _egg_mat == null:
		_egg_mat = StandardMaterial3D.new()
		_egg_mat.albedo_color = Color(0.85, 0.34, 0.08)
		_egg_mat.roughness = 0.5
		_egg_mat.emission_enabled = true
		_egg_mat.emission = Color(1.0, 0.4, 0.06)
		_egg_mat.emission_energy_multiplier = 0.8
		var pulse := create_tween().set_loops()
		pulse.tween_property(_egg_mat, "emission_energy_multiplier", 1.1, 1.7).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(_egg_mat, "emission_energy_multiplier", 0.6, 1.9).set_trans(Tween.TRANS_SINE)
	var egg := _lump(0.04, 7, 4)
	for e in count:
		var a := TAU * float(e) / float(count) + _rng.randf_range(-0.25, 0.25)
		var d := 0.0 if e == 0 else _rng.randf_range(0.34, 0.46)
		var s := _rng.randf_range(0.2, 0.27)
		var m := MeshInstance3D.new()
		m.mesh = egg
		m.material_override = _egg_mat
		m.transform = Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))).scaled_local(Vector3(s, s * 1.3, s)),
				f + Vector3(cos(a) * d, s * 1.05 + (0.18 if e == 0 else 0.0), sin(a) * d))
		add_child(m)
	for i in 5:
		var a2 := TAU * float(i) / 5.0 + _rng.randf_range(-0.15, 0.15)
		var at := f + Vector3(cos(a2) * 0.95, -0.15, sin(a2) * 0.95)
		if not _in_lava(Vector2(at.x, at.z), 0.3):
			_boulder_at(at, 0.36, tone, 0.75)
	if lit:
		_glow_light(f + Vector3(0, 0.9, 0), 1.0, 4.5)


# --- the great shapes ----------------------------------------------------------------

## A column or a hanging tooth: a few broad rings of facets from radius r0 to r1 over `height` (negative: downwards).
func _shaft(r0: float, r1: float, height: float, sides: int = 7) -> ArrayMesh:
	var n := maxi(3, int(absf(height) / 2.2) + 1)
	var rings: Array = []
	var lean := Vector2.from_angle(_rng.randf() * TAU) * absf(height) * 0.04
	for j in n + 1:
		var t := float(j) / float(n)
		var rad := lerpf(r0, r1, t) * _rng.randf_range(0.82, 1.18)
		var ring: Array = []
		for i in sides:
			var a := TAU * (float(i) + _rng.randf_range(-0.25, 0.25)) / float(sides)
			var k := _rng.randf_range(0.82, 1.18)
			ring.append(Vector3(cos(a) * rad * k + lean.x * t, height * t + (_rng.randf_range(-0.25, 0.25) if j > 0 and j < n else 0.0), sin(a) * rad * k + lean.y * t))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in n:
		for i in sides:
			var m := (i + 1) % sides
			var out: Vector3 = rings[j][i]
			out = Vector3(out.x - lean.x * float(j) / float(n), 0.0, out.z - lean.y * float(j) / float(n))
			_face(st, rings[j][i], rings[j + 1][i], rings[j + 1][m], out)
			_face(st, rings[j][i], rings[j + 1][m], rings[j][m], out)
	var tip := Vector3(lean.x, height + signf(height) * r1 * 0.8, lean.y)
	for i in sides:
		var m2 := (i + 1) % sides
		_face(st, rings[n][i], tip, rings[n][m2], Vector3(0, signf(height), 0))
	st.generate_normals()
	return st.commit()


## {"type":"spire","at_xz":[x,z],"radius":1.6,"height":8}: a great basalt pillar standing from the floor, with smaller ones at its foot. Solid.
func _spire(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var r := float(p.get("radius", 1.6))
	var h := minf(float(p.get("height", 8.0)), _headroom(f, 16.0) + 1.0)
	var tone := str(p.get("tone", "basalt"))
	_solid(_shaft(r, r * 0.42, h), Transform3D(Basis.IDENTITY, f + Vector3(0, -0.5, 0)), tone)
	for i in 2:
		var a := _rng.randf() * TAU
		var g := _drawn_floor(f.x + cos(a) * r * 1.3, f.z + sin(a) * r * 1.3, f.y + 1.5)
		if g.y != -INF:
			_solid(_shaft(r * 0.55, r * 0.2, h * _rng.randf_range(0.28, 0.45), 6), Transform3D(Basis.IDENTITY, g + Vector3(0, -0.5, 0)), tone)
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.8
	cyl.height = h
	_body(cyl, f + Vector3(0, h * 0.5 - 0.5, 0))


## {"type":"stalactites","at_xz":[x,z],"radius":4,"count":4,"size":1.1}: great teeth of rock hanging from the roof.
func _stalactites(p: Dictionary) -> void:
	var xz: Array = p["at_xz"]
	var level := float(p.get("y", _centre.y))
	var size := float(p.get("size", 1.1))
	var tone := str(p.get("tone", "basalt"))
	for i in int(p.get("count", 4)):
		var a := TAU * float(i) / maxf(float(p.get("count", 4)), 1.0) + _rng.randf_range(-0.4, 0.4)
		var d := float(p.get("radius", 4.0)) * (0.0 if i == 0 else _rng.randf_range(0.45, 1.0))
		var g := _drawn_floor(float(xz[0]) + cos(a) * d, float(xz[1]) + sin(a) * d, level)
		if g.y == -INF:
			continue
		var head := _headroom(g, 18.0)
		if head < 4.5 or head >= 18.0:
			continue
		var length := minf(_rng.randf_range(2.0, 4.6) * size, head - 4.5)
		if length < 1.2:
			continue
		var s := size * _rng.randf_range(0.6, 1.2)
		_solid(_shaft(s, s * 0.18, -length), Transform3D(Basis.IDENTITY, g + Vector3(0, head + 0.7, 0)), tone)


## {"type":"boulders","at_xz":[x,z],"count":3,"size":1.4}: a group of great faceted blocks. Solid.
func _boulders(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var size := float(p.get("size", 1.4))
	var tone := str(p.get("tone", "basalt"))
	for i in int(p.get("count", 3)):
		var a := TAU * float(i) / float(p.get("count", 3)) + _rng.randf_range(-0.5, 0.5)
		var s := size * (1.0 if i == 0 else _rng.randf_range(0.45, 0.7))
		var g := _drawn_floor(f.x + (0.0 if i == 0 else cos(a) * size * 1.3), f.z + (0.0 if i == 0 else sin(a) * size * 1.3), f.y + 1.5)
		if g.y == -INF:
			continue
		_boulder_at(g + Vector3(0, -0.3, 0), s, tone, 0.8)
		var sph := SphereShape3D.new()
		sph.radius = s * 0.8
		_body(sph, g + Vector3(0, s * 0.2, 0))
