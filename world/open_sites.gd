class_name OpenSites
extends Node3D
## Permanent structures of the open world (data/openworld.json "structures" and bridges). They are built once at region
## load so their silhouettes carry across the map; every piece stands on OpenLayout.height.

const STONE := Color(0.42, 0.4, 0.37)
const STONE_DARK := Color(0.29, 0.28, 0.28)
const WOOD := Color(0.33, 0.22, 0.14)
const WOOD_DARK := Color(0.22, 0.15, 0.1)
const ROOF := Color(0.24, 0.27, 0.33)
const ROOF_RED := Color(0.42, 0.21, 0.16)
const PLASTER := Color(0.55, 0.5, 0.4)
const SOIL := Color(0.27, 0.19, 0.12)
const PAVING := Color(0.36, 0.33, 0.29)
const CROP := Color(0.66, 0.54, 0.24)
const VOID := Color(0.01, 0.01, 0.012)
const BONE := Color(0.7, 0.66, 0.54)
const KINDS := ["stronghold", "watchtower", "ruined_tower", "ruins", "stones", "cave_mouth", "mine_works", "fields", "capital", "citadel", "harbor", "abyss", "windmill"]

var layout: OpenLayout
var count := 0
var night_nodes: Array[Node3D] = []   ## lamp lights and flames: shown after dusk (OpenSurface)
var _glow: StandardMaterial3D
var _glow_mesh: SphereMesh

var _rng := RandomNumberGenerator.new()
var _mats := {}
var _body: StaticBody3D
var _kit: Outdoor
var _batches := {}   ## [color, vis_end] -> transforms of unit boxes in the structure being built
var _unit := BoxMesh.new()


func build(p_layout: OpenLayout, data: Dictionary, seed_v: int) -> void:
	layout = p_layout
	_kit = Outdoor.new()   # model pieces only: never enters the tree
	var i := 0
	for s in data["structures"]:
		_rng.seed = seed_v + i * 977
		i += 1
		_body = StaticBody3D.new()
		_body.collision_layer = 1
		add_child(_body)
		var at := Vector2(float(s["at"][0]), float(s["at"][1]))
		var face := at + Vector2(0, 1)
		if s.has("face"):
			face = Vector2(float(s["face"][0]), float(s["face"][1]))
		match str(s["kind"]):
			"stronghold": _stronghold(at, float(s["radius"]))
			"watchtower": _model("stone_watchtower", at, _rng.randf() * TAU)
			"ruined_tower": _ruined_tower(at)
			"ruins": _ruins(at, float(s["radius"]))
			"stones": _stones(at, float(s["radius"]))
			"cave_mouth": _cave_mouth(at, face)
			"mine_works": _mine_works(at, face)
			"fields": _fields(at)
			"capital": _capital(at, float(s["radius"]))
			"citadel": _citadel(at)
			"harbor": _harbor(at)
			"abyss": _abyss(at, face)
			"windmill": _windmill(at, face)
		_flush()
		count += 1
	_rng.seed = seed_v + 7331
	for b in layout.bridges:
		_body = StaticBody3D.new()
		_body.collision_layer = 1
		add_child(_body)
		_bridge(b)
		_flush()
		count += 1
	_kit.free()


# --- Pieces ------------------------------------------------------------------------------

func _g(p: Vector2) -> Vector3:
	return Vector3(p.x, layout.height(p.x, p.y), p.y)


## Painted surfaces with the same shader as the terrain; only the dark openings stay flat.
func _mat(c: Color) -> Material:
	if _mats.has(c):
		return _mats[c]
	if c == VOID:
		var flat := StandardMaterial3D.new()
		flat.albedo_color = c
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[c] = flat
		return flat
	var m := ShaderMaterial.new()
	m.shader = load("res://world/cave_stylized.gdshader")
	for k in ["floor_col", "wall_col", "ceil_col"]:
		m.set_shader_parameter(k, c)
	m.set_shader_parameter("accent_col", c.lightened(0.25))
	m.set_shader_parameter("pattern_scale", 0.45)
	m.set_shader_parameter("contrast", 0.45)
	m.set_shader_parameter("crack_amount", 0.6)
	m.set_shader_parameter("strata", 0.35 if c == STONE or c == STONE_DARK else 0.08)
	_mats[c] = m
	return m


func _mesh(mesh: Mesh, xf: Transform3D, c: Color, vis_end := 0.0, vis_begin := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.transform = xf
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
	mi.visibility_range_begin = vis_begin
	add_child(mi)
	return mi


## Box with its centre at `at`; `solid` adds the matching collision.
func _box(at: Vector3, size: Vector3, c: Color, basis := Basis(), solid := true, vis_end := 0.0) -> void:
	if solid:
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		cs.shape = s
		cs.transform = Transform3D(basis, at)
		_body.add_child(cs)
	_batch(Transform3D(basis * Basis.from_scale(size), at), c, vis_end)


func _batch(xf: Transform3D, c: Color, vis_end := 0.0) -> void:
	var key := [c, vis_end]
	if not _batches.has(key):
		_batches[key] = []
	(_batches[key] as Array).append(xf)


## One draw call per colour and structure instead of one per block.
func _flush() -> void:
	for key in _batches:
		var batch := ForestRoute.vegetation_batch(_unit, _batches[key], float(key[1]), true)
		batch.material_override = _mat(key[0])
		add_child(batch)
	_batches.clear()


## A standing piece of masonry in courses: one collision box, visibly separate stones.
func _masonry(base: Vector3, width: float, height: float, depth: float, basis: Basis) -> void:
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(width, height, depth)
	cs.shape = s
	cs.transform = Transform3D(basis, base + Vector3(0, height * 0.5, 0))
	_body.add_child(cs)
	var y := 0.0
	var i := 0
	while y < height - 0.2:
		var h := minf(_rng.randf_range(0.6, 0.95), height - y)
		var jitter := Vector3(_rng.randf_range(-0.07, 0.07), 0.0, _rng.randf_range(-0.12, 0.12))
		var twist := basis * Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05))
		var tone := STONE if _rng.randf() < 0.62 else STONE_DARK
		_batch(Transform3D(twist * Basis.from_scale(Vector3(width * _rng.randf_range(0.92, 1.1), h - 0.05, depth)), base + Vector3(0, y + h * 0.5, 0) + basis * jitter), tone, 320.0 if i > 0 else 0.0)
		y += h
		i += 1


func _cyl(at: Vector3, bottom: float, top: float, height: float, c: Color, solid := true, sides := 10) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	_mesh(m, Transform3D(Basis(), at), c)
	if solid:
		var cs := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = maxf(bottom, top) * 0.95
		s.height = height
		cs.shape = s
		cs.position = at
		_body.add_child(cs)


func _model(id: String, xz: Vector2, yaw: float, mult := 1.0, sink := 0.05) -> Node3D:
	var n := _kit._meshy_piece(id, mult)
	n.position = _g(xz) - Vector3(0, sink, 0)
	n.rotation.y = yaw
	add_child(n)
	return n


func _rock(at: Vector3, size: float, solid := true) -> void:
	var mesh := Outdoor._mesh_of(Outdoor.NATURE + ("Rock_Medium_1" if _rng.randf() < 0.5 else "Rock_Medium_2") + ".gltf")
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), at)
	add_child(mi)
	if solid and size > 1.0:
		var cs := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = size * 0.65
		cs.shape = s
		cs.position = at + Vector3(0, size * 0.2, 0)
		_body.add_child(cs)


func _fire(at: Vector3, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.light_energy = energy
	l.omni_range = 14.0
	l.shadow_enabled = false
	l.position = at + Vector3(0, 1.2, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 90.0
	l.distance_fade_length = 20.0
	add_child(l)


## A lamp post: the post is always there, the flame and its light only at night.
func _lamp(xz: Vector2, height := 2.8) -> void:
	var g := _g(xz)
	_box(g + Vector3(0, height * 0.5, 0), Vector3(0.16, height, 0.16), WOOD_DARK, Basis(), false, 160.0)
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.albedo_color = Color(1.0, 0.72, 0.36)
		_glow_mesh = SphereMesh.new()
		_glow_mesh.radius = 0.17
		_glow_mesh.height = 0.38
		_glow_mesh.radial_segments = 6
		_glow_mesh.rings = 3
	var flame := MeshInstance3D.new()
	flame.mesh = _glow_mesh
	flame.material_override = _glow
	flame.position = g + Vector3(0, height + 0.15, 0)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.visibility_range_end = 500.0
	flame.visible = false
	add_child(flame)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.light_energy = 1.7
	l.omni_range = 10.0
	l.shadow_enabled = false
	l.position = g + Vector3(0, height, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	l.visible = false
	l.add_to_group("light_sources")   # a lit street shows a sneaking creature
	add_child(l)
	night_nodes.append(flame)
	night_nodes.append(l)


func _smoke_column(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := SphereMesh.new()
	q.radius = 0.6
	q.height = 1.2
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.43, 0.42, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	p.mesh = q
	p.amount = 22
	p.lifetime = 11.0
	p.preprocess = 11.0
	p.direction = Vector3.UP
	p.spread = 8.0
	p.gravity = Vector3(0.12, 0.05, 0.0)
	p.initial_velocity_min = 1.3
	p.initial_velocity_max = 1.9
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 2.6))
	p.scale_amount_curve = curve
	p.position = at + Vector3(0, 1.5, 0)
	add_child(p)


# --- Places ------------------------------------------------------------------------------

func _angle_to(from: Vector2, to: Vector2) -> float:
	return (to - from).angle()


func _gap(a: float, gaps: Array, half: float) -> bool:
	for g in gaps:
		if absf(wrapf(a - float(g), -PI, PI)) < half:
			return true
	return false


## Which way each road leaves a walled place.
func _gate_angles(c: Vector2, radius: float) -> Array:
	var out: Array = []
	for r in layout.roads:
		var pts: PackedVector3Array = r["points"]
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z)
			var b := Vector2(pts[i + 1].x, pts[i + 1].z)
			var ina := a.distance_to(c) < radius
			var inb := b.distance_to(c) < radius
			var hit := Geometry2D.segment_intersects_circle(a, b, c, radius)
			if hit >= 0.0 and not (ina and inb):
				out.append(_angle_to(c, a.lerp(b, hit)))
			elif ina != inb:
				out.append(_angle_to(c, b if ina else a))
			elif ina and (i == 0 or i == pts.size() - 2):
				out.append(_angle_to(c, a if i == 0 else b))
	return out


## Roads that end at (or just outside) a wall count as gates too.
func _ending_gates(c: Vector2, radius: float) -> Array:
	var out: Array = []
	for r in layout.roads:
		var pts: PackedVector3Array = r["points"]
		for e in [pts[0], pts[pts.size() - 1]]:
			var p := Vector2(e.x, e.z)
			if p.distance_to(c) < radius + 16.0 and p.distance_to(c) > radius * 0.6:
				out.append(_angle_to(c, p))
	return out


func _stronghold(c: Vector2, radius: float) -> void:
	var gates := _gate_angles(c, radius) + _ending_gates(c, radius)
	if gates.is_empty():
		gates = [_angle_to(c, c + Vector2(-1, -1))]
	var half := 3.4 / radius
	var logs: Array = []
	var tips: Array = []
	var n := int(TAU * radius / 0.62)
	for i in n:
		var a := TAU * float(i) / n
		if _gap(a, gates, half):
			continue
		var p := c + Vector2.from_angle(a) * (radius + _rng.randf_range(-0.15, 0.15))
		var h := _rng.randf_range(3.2, 4.1)
		var g := _g(p)
		logs.append(Transform3D(Basis().scaled(Vector3(1.0, h + 0.6, 1.0)), g + Vector3(0, h * 0.5 - 0.3, 0)))
		tips.append(Transform3D(Basis(), g + Vector3(0, h + 0.3, 0)))
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.28
	log_mesh.bottom_radius = 0.33
	log_mesh.height = 1.0
	log_mesh.radial_segments = 6
	log_mesh.rings = 1
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.28
	tip.height = 0.6
	tip.radial_segments = 6
	tip.rings = 1
	for pair in [[log_mesh, logs, WOOD], [tip, tips, WOOD_DARK]]:
		var batch := ForestRoute.vegetation_batch(pair[0], pair[1], 320.0, true)
		batch.material_override = _mat(pair[2])
		add_child(batch)
	var segs := 48
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		if _gap((a0 + a1) * 0.5, gates, half + 0.04):
			continue
		var p0 := _g(c + Vector2.from_angle(a0) * radius)
		var p1 := _g(c + Vector2.from_angle(a1) * radius)
		var mid := (p0 + p1) * 0.5
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(0.6, 4.4, p0.distance_to(p1) + 0.1)
		cs.shape = s
		cs.position = mid + Vector3(0, 1.8, 0)
		cs.rotation.y = atan2(p1.x - p0.x, p1.z - p0.z)
		_body.add_child(cs)
	for g in gates:
		for side: float in [-1.0, 1.0]:
			var p := c + Vector2.from_angle(float(g) + side * (half + 0.05)) * radius
			_cyl(_g(p) + Vector3(0, 2.6, 0), 0.4, 0.34, 5.4, WOOD_DARK)
			var skull := PropKit.make("skull", _rng, 0.55)
			skull.position = _g(p) + Vector3(0, 5.3, 0)
			add_child(skull)
	var tents := ["common_dwelling_tent_a", "common_dwelling_tent_b", "common_dwelling_tent_a", "small_chieftains_tent", "common_dwelling_tent_b", "common_dwelling_tent_a"]
	var placed := 0
	for i in 24:
		if placed >= tents.size():
			break
		var a := TAU * float(i) / 24.0 + 0.11
		if _gap(a, gates, 0.42) or i % 2 == 1:
			continue
		var p := c + Vector2.from_angle(a) * radius * 0.68
		_model(tents[placed], p, atan2(c.x - p.x, c.y - p.y))
		placed += 1
	_model("orc_campfire", c, 0.0)
	_fire(_g(c), 3.0)
	_smoke_column(_g(c))
	for k in 3:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * radius * 0.34
		_model("low_poly_tribal_banner", p, _rng.randf() * TAU)
	for k in 32:
		var p := c + Vector2.from_angle(TAU * k / 32.0) * radius * 0.46
		var seat := p + (c - p).normalized() * 5.0
		if _clear_of_encounters(p, 7.0) and layout.road_at(p.x, p.y).x > 7.0 and layout.road_at(seat.x, seat.y).x > 3.5:
			var yaw := atan2(c.x - p.x, c.y - p.y)
			_model("low_poly_horned_grand_pavilion", p, yaw)
			_model("low_poly_chieftains_throne", seat, yaw)
			break
	_bone_spikes(c, radius, gates, half)
	_lookout(c + Vector2.from_angle(float(gates[0]) + 0.5) * radius * 0.82)
	_lookout(c + Vector2.from_angle(float(gates[0]) + PI) * radius * 0.82)


func _clear_of_encounters(p: Vector2, margin: float) -> bool:
	for id in layout.data["encounters"]:
		if p.distance_to(OpenLayout._v2(layout.data["encounters"][id]["position"])) < margin:
			return false
	return true


## A timber lookout platform on four legs.
func _lookout(p: Vector2) -> void:
	var g := _g(p)
	for dx in [-1.2, 1.2]:
		for dz in [-1.2, 1.2]:
			_cyl(g + Vector3(dx, 3.2, dz), 0.18, 0.15, 6.8, WOOD_DARK, true, 6)
	_box(g + Vector3(0, 6.4, 0), Vector3(3.4, 0.25, 3.4), WOOD, Basis(), false)
	for side in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * side)
		_box(g + Vector3(0, 7.1, 0) + b * Vector3(0, 0, 1.65), Vector3(3.4, 0.14, 0.14), WOOD_DARK, b, false)
	_cyl(g + Vector3(0, 9.0, 0), 2.6, 0.0, 1.8, WOOD_DARK, false, 4)


func _ruined_tower(c: Vector2) -> void:
	var r := _rng.randf_range(3.2, 4.4)
	var broken := _rng.randf() * TAU
	var g := _g(c)
	var n := 14
	for i in n:
		var a := TAU * float(i) / n
		var d := absf(wrapf(a - broken, -PI, PI)) / PI
		if d < 0.16:
			continue
		var h := 2.0 + d * d * _rng.randf_range(10.0, 14.0)
		var p := c + Vector2.from_angle(a) * r
		var width := TAU * r / n + 0.15
		_masonry(Vector3(p.x, g.y - 1.0, p.y), 1.0, h + 1.0, width, Basis(Vector3.UP, -a))
	for k in 9:
		var p := c + Vector2.from_angle(broken + _rng.randf_range(-0.7, 0.7)) * _rng.randf_range(r, r + 5.0)
		_rock(_g(p), _rng.randf_range(0.5, 1.4))


## Broken walls around a courtyard.
func _ruins(c: Vector2, radius: float) -> void:
	var half := radius * 0.62
	var corners := [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
	var turn := _rng.randf() * 0.7
	for side in 4:
		var a: Vector2 = c + (corners[side] as Vector2).rotated(turn)
		var b: Vector2 = c + (corners[(side + 1) % 4] as Vector2).rotated(turn)
		var pieces := int(a.distance_to(b) / 2.6)
		var yaw := atan2(b.x - a.x, b.y - a.y)
		for i in pieces:
			if i == pieces / 2 or _rng.randf() < 0.22:
				continue   # doorway and gaps
			var p := a.lerp(b, (float(i) + 0.5) / pieces)
			var h := _rng.randf_range(0.8, 4.2)
			_masonry(_g(p) - Vector3(0, 0.6, 0), 0.9, h + 0.6, a.distance_to(b) / pieces + 0.05, Basis(Vector3.UP, yaw))
	for k in 12:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4.0, radius)
		_rock(_g(p), _rng.randf_range(0.4, 1.1), false)


func _stones(c: Vector2, radius: float) -> void:
	for i in 9:
		var a := TAU * float(i) / 9.0
		var p := c + Vector2.from_angle(a) * radius
		var h := _rng.randf_range(2.4, 4.2)
		var tilt := Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, _rng.randf_range(-0.16, 0.16))
		_menhir(_g(p) - Vector3(0, 0.5, 0), h + 0.5, tilt)


## A weathered standing stone: an uneven tapering prism with a slanted crown, collision box inside it.
func _menhir(foot: Vector3, height: float, basis: Basis) -> void:
	const SIDES := 6
	var rings: Array = []
	var lean := _rng.randf_range(-0.25, 0.25)
	for level in 4:
		var t := level / 3.0
		var ring: Array[Vector3] = []
		for k in SIDES:
			var a := TAU * (k + 0.5) / SIDES
			var r := (1.0 - 0.38 * t * t) * _rng.randf_range(0.82, 1.16)
			var y := height * t + (_rng.randf_range(-0.22, 0.12) if level > 0 else 0.0)
			if level == 3:
				y += cos(a) * lean * 2.0
			ring.append(Vector3(cos(a) * 0.5 * r, y, sin(a) * 0.9 * r))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var crown := Vector3.ZERO
	for v: Vector3 in rings[3]:
		crown += v / SIDES
	crown.y += 0.18
	for k in SIDES:
		var n := (k + 1) % SIDES
		for level in 3:
			for v: Vector3 in [rings[level][k], rings[level][n], rings[level + 1][k], rings[level][n], rings[level + 1][n], rings[level + 1][k]]:
				st.add_vertex(v)
		for v: Vector3 in [rings[3][k], rings[3][n], crown]:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(STONE_DARK)
	mi.transform = Transform3D(basis, foot)
	add_child(mi)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, height, 1.3)
	cs.shape = box
	cs.transform = Transform3D(basis, foot + basis.y * height * 0.5)
	_body.add_child(cs)


## Sharpened bone leaning out from the foot of the palisade (outside it: nobody walks there).
func _bone_spikes(c: Vector2, radius: float, gates: Array, half: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = 0.13
	mesh.top_radius = 0.0
	mesh.height = 1.0
	mesh.radial_segments = 5
	mesh.rings = 1
	var spikes: Array = []
	var n := int(TAU * radius / 1.5)
	for i in n:
		var a := TAU * float(i) / n
		if _gap(a, gates, half + 0.06):
			continue
		var out := Vector2.from_angle(a)
		var p := c + out * (radius + 0.8)
		var length := _rng.randf_range(1.4, 2.4)
		var lean := Vector3(out.x, 0.9 + _rng.randf_range(-0.2, 0.3), out.y).normalized()
		var side := lean.cross(Vector3.UP).normalized()
		var basis := Basis(side, lean, side.cross(lean))
		spikes.append(Transform3D(basis * Basis.from_scale(Vector3(1.0, length, 1.0)), _g(p) + lean * length * 0.42))
	var batch := ForestRoute.vegetation_batch(mesh, spikes, 220.0, true)
	batch.material_override = _mat(BONE)
	add_child(batch)


## The great chasm on the mountain's flank: a taller mouth, torches that never go out and steps cut up to it.
func _abyss(c: Vector2, face: Vector2) -> void:
	_cave_mouth(c, face)
	var dir := (face - c).normalized()
	var side := Vector2(-dir.y, dir.x)
	_box(_g(c) + Vector3(0, 3.0, 0) - Basis(Vector3.UP, atan2(dir.x, dir.y)).z * 0.5, Vector3(5.2, 6.4, 0.4), VOID, Basis(Vector3.UP, atan2(dir.x, dir.y)), false)
	for s: float in [-1.0, 1.0]:
		_torch(c + dir * 3.2 + side * s * 3.4)
		_torch(c + dir * 11.0 + side * s * 3.2)
	var pts: PackedVector3Array = layout.road("abyss_stair")["points"]
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z)
		var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var n := int(a.distance_to(b) / 1.3)
		var yaw := atan2(b.x - a.x, b.y - a.y)
		for k in n:
			var q := a.lerp(b, float(k) / n)
			_box(_g(q) + Vector3(0, 0.02, 0), Vector3(_rng.randf_range(2.6, 3.3), 0.14, 0.9), STONE if k % 4 else STONE_DARK, Basis(Vector3.UP, yaw + _rng.randf_range(-0.07, 0.07)), false, 250.0)


## A standing torch that burns day and night.
func _torch(xz: Vector2) -> void:
	var g := _g(xz)
	_box(g + Vector3(0, 1.0, 0), Vector3(0.18, 2.0, 0.18), WOOD_DARK, Basis(), false, 200.0)
	var flame := SphereMesh.new()
	flame.radius = 0.2
	flame.height = 0.55
	flame.radial_segments = 6
	flame.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.55, 0.16)
	var mi := MeshInstance3D.new()
	mi.mesh = flame
	mi.material_override = m
	mi.position = g + Vector3(0, 2.25, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 600.0
	add_child(mi)
	_fire(g + Vector3(0, 1.0, 0), 1.8)


## The village mill: a stone tower, a pointed cap and four slowly turning sails facing `face`.
func _windmill(c: Vector2, face: Vector2) -> void:
	var g := _g(c)
	var dir := (face - c).normalized()
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	_cyl(g + Vector3(0, 4.2, 0), 3.1, 2.2, 9.0, PLASTER, true, 12)
	_cyl(g + Vector3(0, 10.2, 0), 2.6, 0.05, 3.0, ROOF_RED, false, 12)
	_box(g + basis.z * 3.0 + Vector3(0, 1.1, 0), Vector3(1.3, 2.4, 0.3), WOOD_DARK, basis, false)
	var hub := Node3D.new()
	hub.set_script(load("res://world/spin.gd"))
	hub.transform = Transform3D(basis, g + basis.z * 2.9 + Vector3(0, 7.8, 0))
	add_child(hub)
	for k in 4:
		var turn := Basis(Vector3.BACK, TAU * k / 4.0)
		for part in [[Vector3(0, 3.1, 0), Vector3(0.18, 6.2, 0.14), WOOD_DARK], [Vector3(0.7, 3.6, -0.04), Vector3(1.2, 4.8, 0.06), BONE]]:
			var box := BoxMesh.new()
			box.size = part[1]
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.material_override = _mat(part[2])
			mi.transform = Transform3D(turn, turn * (part[0] as Vector3))
			hub.add_child(mi)


## A rock mound with a dark opening toward `face`. The interior is a later increment.
func _cave_mouth(c: Vector2, face: Vector2) -> void:
	var dir := (face - c).normalized()
	var side := Vector2(-dir.y, dir.x)
	var g := _g(c)
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	_box(g + Vector3(0, 2.0, 0) - basis.z * 0.4, Vector3(5.0, 4.6, 0.4), VOID, basis)
	# the rock models are about 3.4 m wide at scale 1, so every offset keeps size * 1.7 clear of the opening
	for s: float in [-1.0, 1.0]:
		var off := 2.4
		for k in 4:
			var size := _rng.randf_range(1.7, 2.4) - k * 0.2
			off += size * (1.65 if k == 0 else 0.9)
			var p := c + side * s * off - dir * _rng.randf_range(0.2, 1.2)
			_rock(_g(p) + Vector3(0, 0.2, 0), size)
		_rock(g + Vector3(side.x * s * 4.4, 3.4, side.y * s * 4.4) - basis.z * 1.2, 1.8, false)
	_rock(g + Vector3(0, 5.0, 0) - basis.z * 1.8, 2.3, false)
	for s: float in [-1.0, 1.0]:   # ragged jambs so the opening is not a clean rectangle
		for k in 3:
			_rock(g + Vector3(side.x * s * 2.9, 0.3 + k * 1.5, side.y * s * 2.9) - basis.z * 0.3, _rng.randf_range(0.5, 0.75), false)
	_rock(g + Vector3(0, 4.2, 0) - basis.z * 0.5, 1.1, false)
	for k in 14:
		var size := _rng.randf_range(3.0, 6.0)
		var p := c - dir * (size * 1.8 + _rng.randf_range(0.8, 6.0)) + side * _rng.randf_range(-9.0, 9.0)   # never spilling in front of the opening
		_rock(_g(p) + Vector3(0, _rng.randf_range(0.5, 3.0), 0), size)
	for s: float in [-1.0, 1.0]:
		var p := c + dir * 5.0 + side * s * 3.0
		_rock(_g(p), 0.8)


func _mine_works(c: Vector2, face: Vector2) -> void:
	var dir := (face - c).normalized()
	var side := Vector2(-dir.y, dir.x)
	var mouth := c - dir * 9.0
	_cave_mouth(mouth, c)
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))
	for k in 3:
		var p := mouth + dir * (1.2 + k * 2.4)
		for s: float in [-1.0, 1.0]:
			_box(_g(p + side * s * 2.3) + Vector3(0, 1.5, 0), Vector3(0.34, 3.4, 0.34), WOOD_DARK, basis)
		_box(_g(p) + Vector3(0, 3.35, 0), Vector3(5.2, 0.36, 0.4), WOOD, basis, false)
	for k in 12:
		var p := mouth + dir * (1.0 + k * 1.1)
		_box(_g(p) + Vector3(0, 0.07, 0), Vector3(1.9, 0.1, 0.3), WOOD_DARK, basis, false, 90.0)
	for pair in [["handcart", 6.0, 4.0], ["wooden_crate", 3.0, -4.2], ["wooden_crate", 4.2, -4.8], ["wooden_barrel", 2.0, -4.6], ["firewood_stack", 8.0, -5.5]]:
		var p: Vector2 = mouth + dir * float(pair[1]) + side * float(pair[2])
		_model(str(pair[0]), p, _rng.randf() * TAU)


func _fields(c: Vector2) -> void:
	for plot in [Vector2(-28, -20), Vector2(24, -24), Vector2(-26, 24), Vector2(26, 22)]:
		var pc: Vector2 = c + plot
		var crop: bool = plot.x > 0.0
		for row in 9:
			for k in 8:
				var p := pc + Vector2(-17.5 + k * 5.0, -12.0 + row * 3.0)
				var along := layout.height(p.x + 2.5, p.y) - layout.height(p.x - 2.5, p.y)
				var tilt := Basis(Vector3.BACK, atan2(along, 5.0))
				_box(_g(p) + Vector3(0, 0.03, 0), Vector3(5.05, 0.16, 1.5), SOIL, tilt, false, 380.0)
				if crop:
					_box(_g(p) + Vector3(0, 0.32, 0), Vector3(5.0, 0.5, 0.55), CROP, tilt, false, 240.0)
	for k in 7:
		var p := c + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-40.0, 40.0))
		_model("hay_bale", p, _rng.randf() * TAU)
	_model("wooden_timber_barn", c + Vector2(-2, 2), PI * 0.5)


# --- The coastal city ------------------------------------------------------------------------

func _tower(p: Vector2, radius: float, height: float) -> void:
	var g := _g(p)
	_cyl(g + Vector3(0, height * 0.5 - 2.0, 0), radius, radius * 0.92, height + 4.0, STONE)
	_cyl(g + Vector3(0, height + 0.4, 0), radius * 1.18, radius * 1.18, 1.0, STONE_DARK, false)
	_cyl(g + Vector3(0, height + 0.9 + radius * 1.1, 0), radius * 1.25, 0.0, radius * 2.2, ROOF, false)


func _wall_run(a: Vector2, b: Vector2, height: float) -> void:
	var pieces := maxi(1, int(a.distance_to(b) / 8.0))
	var yaw := atan2(b.x - a.x, b.y - a.y)
	var basis := Basis(Vector3.UP, yaw)
	for i in pieces:
		var p := a.lerp(b, (float(i) + 0.5) / pieces)
		var length := a.distance_to(b) / pieces + 0.15
		var g := _g(p)
		_box(g + Vector3(0, height * 0.5 - 2.0, 0), Vector3(2.8, height + 4.0, length), STONE, basis)
		for k in int(length / 2.2):
			var off := -length * 0.5 + 1.1 + k * 2.2
			_box(g + Vector3(0, height + 0.45, 0) + basis * Vector3(0, 0, off), Vector3(2.9, 0.9, 1.1), STONE_DARK, basis, false, 420.0)


func _capital(c: Vector2, radius: float) -> void:
	var gates := _gate_angles(c, radius) + _ending_gates(c, radius)
	var uniq: Array = []
	for g in gates:
		if not _gap(float(g), uniq, 0.3):
			uniq.append(float(g))
	var half := 5.5 / radius
	var verts := 20
	var marks: Array = []
	for i in verts:
		var a := TAU * float(i) / verts
		if not _gap(a, uniq, half + 0.12):
			marks.append(a)
	for g in uniq:
		for s: float in [-1.0, 1.0]:
			marks.append(wrapf(float(g) + s * (half + 0.03), 0.0, TAU))
			_tower(c + Vector2.from_angle(float(g) + s * (half + 0.03)) * radius, 3.4, 13.0)
		var p := c + Vector2.from_angle(float(g)) * radius
		var yaw := atan2(-sin(float(g)), cos(float(g)))
		_box(_g(p) + Vector3(0, 9.0, 0), Vector3(3.2, 2.4, 12.5), STONE_DARK, Basis(Vector3.UP, yaw))
	marks.sort()
	for i in marks.size():
		var a0: float = marks[i]
		var a1: float = marks[(i + 1) % marks.size()]
		if _gap(a0 + wrapf(a1 - a0, 0.0, TAU) * 0.5, uniq, half):
			continue
		var p0 := c + Vector2.from_angle(a0) * radius
		_wall_run(p0, c + Vector2.from_angle(a1) * radius, 8.0)
		if not _gap(a0, uniq, half + 0.08):
			_tower(p0, 3.9, 11.0)
	_paving(c, radius - 1.0)
	# streets: a square in the middle and a clear lane from every gate to it
	var houses := Outdoor._ids("house", "ring")
	var step := 13.5
	var reach := int(radius / step)
	var used := 0
	for ix in range(-reach, reach + 1):
		for iz in range(-reach, reach + 1):
			var p := c + Vector2(ix, iz) * step + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
			var d := p.distance_to(c)
			if d > radius - 12.0 or d < 20.0:
				continue
			var lane := false
			for g in uniq:
				var end := c + Vector2.from_angle(float(g)) * radius
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, c, end)) < 7.5:
					lane = true
			if lane:
				continue
			if used % 3 == 0:
				_lamp(p + (c - p).normalized() * 6.2)
			var id := str(houses[used % houses.size()])
			var to_c := c - p
			var yaw := (atan2(signf(to_c.x), 0.0) if absf(to_c.x) > absf(to_c.y) else atan2(0.0, signf(to_c.y)))
			_house(id, p, yaw)
			used += 1
	_model("stone_well", c, 0.0)
	for k in 6:
		var p := c + Vector2.from_angle(TAU * k / 6.0 + 0.3) * 11.0
		_model("market_stall", p, atan2(c.x - p.x, c.y - p.y))
		_lamp(c + Vector2.from_angle(TAU * k / 6.0 + 0.82) * 12.5)
	for g in uniq:   # a pair at every gate
		var in_dir := -Vector2.from_angle(float(g))
		var across := Vector2(-in_dir.y, in_dir.x)
		for s: float in [-1.0, 1.0]:
			_lamp(c - in_dir * radius + in_dir * 4.0 + across * s * 4.6)
	_fire(_g(c), 1.6)


## Cobbled ground inside the walls, laid just over the terrain it follows.
func _paving(c: Vector2, radius: float) -> void:
	var rings := 14
	var sides := 48
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(r: int, a: int) -> Vector3:
		var q := c + Vector2.from_angle(TAU * a / sides) * radius * r / rings
		return _g(q) + Vector3(0, 0.05, 0)
	for r in rings:
		for a in sides:
			var corners := [point.call(r, a), point.call(r + 1, a), point.call(r, a + 1), point.call(r + 1, a), point.call(r + 1, a + 1), point.call(r, a + 1)]
			for v: Vector3 in corners:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	_mesh(st.commit(), Transform3D.IDENTITY, PAVING, 600.0)


## A house with a simple stand-in that takes over where the detailed model fades out.
func _house(id: String, p: Vector2, yaw: float) -> void:
	_model(id, p, yaw)
	var bb := Outdoor._aabb_of(id)
	var size := float(Outdoor.asset_defs()[id]["size"])
	var far := LodUtil.ranges_for(maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) * size).y
	if far <= 0.0:
		return
	var g := _g(p)
	var basis := Basis(Vector3.UP, yaw)
	var w := bb.size.x * size * 0.82
	var h := bb.size.y * size * 0.55
	var d := bb.size.z * size * 0.82
	var body := BoxMesh.new()
	body.size = Vector3(w, h, d)
	_mesh(body, Transform3D(basis, g + Vector3(0, h * 0.5, 0)), PLASTER, 0.0, far)
	var roof := PrismMesh.new()
	roof.size = Vector3(w * 1.15, h * 0.75, d * 1.1)
	_mesh(roof, Transform3D(basis, g + Vector3(0, h * 1.37, 0)), ROOF_RED, 0.0, far)


func _citadel(c: Vector2) -> void:
	var g := _g(c)
	_box(g + Vector3(0, 9.0, 0), Vector3(30.0, 22.0, 22.0), STONE)
	var roof := PrismMesh.new()
	roof.size = Vector3(30.5, 9.0, 22.5)
	_mesh(roof, Transform3D(Basis(), g + Vector3(0, 24.5, 0)), ROOF)
	for dx in [-17.0, 17.0]:
		for dz in [-13.0, 13.0]:
			_tower(c + Vector2(dx, dz), 4.2, 27.0)
	_tower(c + Vector2(0, -17), 6.0, 46.0)
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		if k == 2 or k == 3:
			continue   # the approach from the city
		_wall_run(c + Vector2.from_angle(a) * 38.0, c + Vector2.from_angle(b) * 38.0, 6.0)
	for k in 6:
		_box(g + Vector3(-11.0 + k * 4.4, 12.0, 11.15), Vector3(1.3, 3.4, 0.2), VOID, Basis(), false)


func _harbor(c: Vector2) -> void:
	var water := layout.water_y
	var shore := layout.coast_x(c.y) - 12.0
	for k in 3:
		var z := c.y - 24.0 + k * 24.0
		var start := layout.coast_x(z) - 30.0
		while layout.height(start + 1.0, z) > water + 0.45 and start < layout.coast_x(z) + 30.0:
			start += 1.0   # the pier begins where the beach meets the deck height
		var length := 46.0 if k == 1 else 30.0
		_box(Vector3(start + length * 0.5, water + 0.55, z), Vector3(length, 0.3, 3.6), WOOD)
		var x := start + 3.0
		while x < start + length:
			for s: float in [-1.7, 1.7]:
				_cyl(Vector3(x, water - 2.0, z + s), 0.18, 0.18, 5.6, WOOD_DARK, false, 6)
			x += 5.0
		var boat := load("res://assets/village_kit/Prop_Boat_1.obj") as Mesh
		if boat != null:
			var bb := boat.get_aabb()
			var scale_v := 7.0 / maxf(bb.size.x, bb.size.z)
			var mi := MeshInstance3D.new()
			mi.mesh = boat
			mi.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 if bb.size.z > bb.size.x else 0.0).scaled(Vector3.ONE * scale_v), Vector3(start + length * 0.85, water - 0.1, z + 4.2))
			add_child(mi)
	# the waterfront: sheds and cottages behind the piers, facing the sea, on dry level ground off the road
	var row := ["wooden_timber_barn", "low_stone_cottage", "thatched_village_house", "wooden_timber_barn", "small_village_house"]
	for k in row.size():
		var z := c.y - 36.0 + k * 18.0
		for back in 6:
			var p := Vector2(shore - 20.0 - back * 4.0, z)
			var h := layout.height(p.x, p.y)
			if h < water + 0.8 or absf(layout.height(p.x + 4.0, p.y) - h) > 0.6 or layout.road_at(p.x, p.y).x < 9.0:
				continue
			_house(row[k], p, PI * 0.5)
			_lamp(p + Vector2(7.5, -3.0))
			_model("handcart" if k % 2 else "firewood_stack", p + Vector2(7.5, 3.0), _rng.randf() * TAU)
			break
	for j in 10:
		var p := Vector2(shore - _rng.randf_range(2.0, 12.0), c.y + _rng.randf_range(-30.0, 30.0))
		_model("wooden_crate" if j % 2 else "wooden_barrel", p, _rng.randf() * TAU)


# --- Bridges ---------------------------------------------------------------------------------

func _bridge(b: Dictionary) -> void:
	var center: Vector3 = b["center"]
	var dir: Vector2 = b["dir"]
	var half := float(b["length"]) * 0.5
	var ends: Array = []
	for s: float in [-1.0, 1.0]:
		var p := Vector2(center.x, center.z) + dir * half * s
		ends.append(_g(p))
	var mid_y: float = maxf((ends[0].y + ends[1].y) * 0.5, layout.water_y + 1.6)
	var mid := Vector3(center.x, mid_y, center.z)
	for k in 2:
		var a: Vector3 = ends[k] if k == 0 else mid
		var c: Vector3 = mid if k == 0 else ends[1]
		var along := (c - a).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var basis := Basis(side, side.cross(along).normalized(), -along)
		var length := a.distance_to(c)
		var centre := (a + c) * 0.5
		_box(centre - basis.y * 0.12, Vector3(4.4, 0.3, length + 0.3), WOOD, basis)
		for s: float in [-2.05, 2.05]:
			_box(centre + basis.x * s + basis.y * 1.0, Vector3(0.16, 0.14, length), WOOD_DARK, basis, false)
			var i := 0.0
			while i <= length:
				var q := a + along * i + basis.x * s
				_box(q + Vector3(0, 0.5, 0), Vector3(0.18, 1.2, 0.18), WOOD_DARK, Basis(), false, 200.0)
				i += 2.6
			var cs := CollisionShape3D.new()
			var rail := BoxShape3D.new()
			rail.size = Vector3(0.2, 1.1, length)
			cs.shape = rail
			cs.transform = Transform3D(basis, centre + basis.x * s + basis.y * 0.55)
			_body.add_child(cs)
	for s: float in [-1.0, 1.0]:
		var p := Vector2(center.x, center.z) + dir * 4.0 * s
		_cyl(Vector3(p.x, (layout.water_y + mid_y) * 0.5 - 1.2, p.y), 0.45, 0.45, mid_y - layout.water_y + 2.6, STONE_DARK, false, 8)
