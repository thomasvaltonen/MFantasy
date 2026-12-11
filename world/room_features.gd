class_name RoomFeatures
extends Node3D
## Visible main features of the cave rooms (10.12.2026, audit finding 1): each room's written description is built as large shapes that
## read from its entrance. Data: data/room_features.json. Positions are [forward, right] metres from the hall centre, forward meaning
## away from the room's entrance, so a piece stays in view when the layout changes. The cave itself is not touched.

const SHAFT_SHADER := preload("res://world/light_shaft.gdshader")

var region: Region
var _rng := RandomNumberGenerator.new()
var _centre: Vector3
var _fwd: Vector3
var _right: Vector3


static func spawn_all(r: Region) -> void:
	var rooms: Dictionary = DataDB.room_features.get(r.id, {})
	var spaces: Dictionary = r.def.get("spaces", {})
	for key in rooms:
		if not spaces.has(key):
			continue
		var node := RoomFeatures.new()
		node.name = "RoomFeature_" + str(key)
		node.region = r
		r.add_child(node)
		node._build(spaces[key], rooms[key], hash(r.id + str(key)))


func _build(space: Dictionary, parts: Array, seed_v: int) -> void:
	_rng.seed = seed_v
	var hall: Array = space["hall"]
	var ent: Array = space["entrance"]["pos"]
	_centre = Vector3(float(hall[0]), float(hall[1]), float(hall[2]))
	var ahead := Vector3(_centre.x - float(ent[0]), 0.0, _centre.z - float(ent[2])).normalized()
	if ahead == Vector3.ZERO:   # tower floors lie one above the other: the entrance gives no heading
		ahead = Vector3.FORWARD
	for p in parts:
		# "turn" (degrees, counterclockwise) swings the frame, for a wall to the side of the entrance
		_fwd = ahead.rotated(Vector3.UP, deg_to_rad(float(p.get("turn", 0.0))))
		_right = _fwd.cross(Vector3.UP)
		call("_" + str(p["type"]), p)


## Ground the solid pieces cover, as circles (x, z, radius), from the data alone: random placement keeps off them.
static func solid_circles(region_id: String, def: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var spaces: Dictionary = def.get("spaces", {})
	var rooms: Dictionary = DataDB.room_features.get(region_id, {})
	for key in rooms:
		if not spaces.has(key):
			continue
		var hall: Array = spaces[key]["hall"]
		var ent: Array = spaces[key]["entrance"]["pos"]
		var centre := Vector2(float(hall[0]), float(hall[2]))
		var ahead := (centre - Vector2(float(ent[0]), float(ent[2]))).normalized()
		if ahead == Vector2.ZERO:
			ahead = Vector2(0, -1)
		for p: Dictionary in rooms[key]:
			var fwd := ahead.rotated(-deg_to_rad(float(p.get("turn", 0.0))))
			var right := Vector2(-fwd.y, fwd.x)
			var world := func(f: float, r: float) -> Vector2: return centre + fwd * f + right * r
			var add := func(at: Vector2, radius: float) -> void: out.append(Vector3(at.x, at.y, radius + 0.5))
			match str(p["type"]):
				"columns":
					for at in p["at"]:
						add.call(world.call(float(at[0]), float(at[1])), float(p.get("radius", 0.6)) * 1.5)
				"slabs":
					for it in p["items"]:
						add.call(world.call(float(it[0]), float(it[1])), float(it[2]) * 0.2 + 0.3)
				"stones":
					if float(p.get("height", 0.35)) > 0.45:
						for o: Vector2 in stone_layout(p):
							add.call(world.call(o.x, o.y), float(p.get("size", 0.6)))
				"rubble":
					add.call(world.call(float(p["at"][0]), float(p["at"][1])), float(p.get("radius", 3.0)))
				"tiers":
					var width := float(p.get("width", 6.0))
					for s in int(p.get("steps", 3)):
						for i in int(width) + 1:
							var side := -width * 0.5 + float(i) * width / float(int(width))
							var bow := float(p.get("curve", 0.0)) * pow(side / maxf(width * 0.5, 0.1), 2.0)
							add.call(world.call(float(p["at"][0]) + float(s) * float(p.get("depth", 1.1)) - bow, float(p["at"][1]) + side), 0.8)
	return out


## World point for a [forward, right] offset, on the cave floor. y is -INF where there is no floor.
func _floor(at: Array) -> Vector3:
	var p := _centre + _fwd * float(at[0]) + _right * float(at[1])
	return _drawn_floor(p.x, p.z)


## The floor as drawn, found against the cave's own triangles. The distance field is not enough: it also holds shapes too
## thin to appear in the surface, and a stone set on one of those hangs in the air.
func _drawn_floor(x: float, z: float) -> Vector3:
	var from := Vector3(x, _centre.y + 0.5, z)
	var best := -INF
	for entry: Array in _surfaces():
		var box: AABB = entry[1]
		if x < box.position.x or x > box.end.x or z < box.position.z or z > box.end.z or from.y < box.position.y:
			continue
		var hit: Dictionary = (entry[0] as TriangleMesh).intersect_ray(from, Vector3.DOWN)
		if not hit.is_empty():
			best = maxf(best, (hit["position"] as Vector3).y)
	if best == -INF or region.cave.sdf.air(Vector3(x, best + 0.8, z)) >= 0.0:
		return Vector3(x, -INF, z)   # no floor, or inside the rock: nothing is built there
	return Vector3(x, best, z)


var _tris: Array = []   ## [TriangleMesh, AABB] of the cave chunks under this room


func _surfaces() -> Array:
	if not _tris.is_empty():
		return _tris
	var reach := AABB(_centre - Vector3(18, 40, 18), Vector3(36, 60, 36))
	for n in region.cave.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.get_aabb().intersects(reach):
			continue
		var cached: Variant = mi.get_meta("tris") if mi.has_meta("tris") else null
		if cached == null:
			cached = mi.mesh.generate_triangle_mesh()
			mi.set_meta("tris", cached)
		_tris.append([cached, mi.get_aabb()])
	return _tris


## Height of the rock above a floor point.
func _headroom(floor_p: Vector3, limit: float = 18.0) -> float:
	var h := 0.8
	while h < limit:
		var a := region.cave.sdf.air(floor_p + Vector3(0, h, 0))
		if a >= 0.0:
			break
		h += maxf(0.25, -a * 0.6)   # open space: stride towards the rock
	return minf(h, limit)


func _yaw_to_entrance() -> float:
	return atan2(-_fwd.x, -_fwd.z)


# --- rock meshes -------------------------------------------------------------

## A faceted rock: a ring stack from radius r0 at the bottom to r1 at the top, roughened by seeded noise. Squash flattens it into a slab.
func _rock_mesh(r0: float, r1: float, height: float, squash: float = 1.0, rough: float = 0.22, sides: int = 9, flat_top: bool = false) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.8
	var rings := maxi(2, int(height / 0.6) + 1)
	var pts: Array = []
	for j in rings + 1:
		var t := float(j) / float(rings)
		var rad := lerpf(r0, r1, t)
		var ring: Array = []
		for i in sides:
			var a := TAU * float(i) / float(sides)
			var k := 1.0 + rough * 2.0 * noise.get_noise_3d(cos(a) * 2.0, t * height * 1.3, sin(a) * 2.0)
			ring.append(Vector3(cos(a) * rad * k, t * height, sin(a) * rad * k * squash))
		pts.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for j in rings:
		for i in sides:
			var n := (i + 1) % sides
			for v in [pts[j][i], pts[j][n], pts[j + 1][i], pts[j][n], pts[j + 1][n], pts[j + 1][i]]:
				st.add_vertex(v)
	var top := Vector3(0, height + (0.0 if flat_top else minf(r1, 0.35)), 0)
	for i in sides:
		var n2 := (i + 1) % sides
		for v in [pts[rings][i], pts[rings][n2], top, pts[0][n2], pts[0][i], Vector3.ZERO]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _rock(mesh: ArrayMesh, xf: Transform3D, solid: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = region.cave.material
	m.transform = xf
	add_child(m)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_convex_shape()
		body.add_child(cs)
		m.add_child(body)
	return m


# --- parts -------------------------------------------------------------------

## {"type":"columns","at":[[f,r],...],"radius":0.6,"broken":true}: pillars from floor to roof, or broken stumps of varying height.
func _columns(p: Dictionary) -> void:
	var radius := float(p.get("radius", 0.6))
	for at in p["at"]:
		var f := _floor(at)
		if f.y == -INF:
			continue
		var h := _headroom(f) + 0.8
		if bool(p.get("broken", false)):
			h = minf(h, _rng.randf_range(1.4, 3.4))
		_rock(_rock_mesh(radius * 1.35, radius * (0.8 if h < 4.0 else 1.1), h + 0.4), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f - Vector3(0, 0.4, 0)), true)


## {"type":"slabs","items":[[f,r,height,lean_deg,turn_deg],...]}: tall flat stones leaning on each other.
func _slabs(p: Dictionary) -> void:
	for it in p["items"]:
		var f := _floor([it[0], it[1]])
		if f.y == -INF:
			continue
		var h := float(it[2])
		var basis := Basis(Vector3.UP, _yaw_to_entrance() + deg_to_rad(float(it[4]))) * Basis(Vector3.BACK, deg_to_rad(float(it[3])))
		_rock(_rock_mesh(h * 0.17, h * 0.12, h, 0.3, 0.14, 7), Transform3D(basis, f - Vector3(0, 0.35, 0)), true)


## {"type":"tiers","at":[f,r],"steps":3,"width":6,"rise":0.5,"depth":1.1}: broad stone steps or benches climbing away from the entrance.
func _tiers(p: Dictionary) -> void:
	var width := float(p.get("width", 6.0))
	var rise := float(p.get("rise", 0.5))
	var depth := float(p.get("depth", 1.1))
	var base := _floor(p["at"])
	if base.y == -INF:
		return
	var yaw := _yaw_to_entrance()
	var blocks := maxi(2, int(width / 1.7))
	for s in int(p.get("steps", 3)):
		for b in blocks:
			var side := (float(b) - float(blocks - 1) * 0.5) * (width / float(blocks))
			var bow := float(p.get("curve", 0.0)) * pow(side / maxf(width * 0.5, 0.1), 2.0)
			var pos := base + _fwd * (float(s) * depth - bow) + _right * side
			var under := _drawn_floor(pos.x, pos.z)
			if under.y == -INF:
				continue
			var drop := maxf(0.0, base.y - under.y)   # over a dip the block reaches down; its top stays level
			pos.y = base.y - drop
			var h := drop + rise * float(s + 1) + 0.5 + _rng.randf_range(-0.06, 0.06)
			var half := width / float(blocks) * _rng.randf_range(0.56, 0.78)
			pos += _fwd * _rng.randf_range(-0.18, 0.18)
			_rock(_rock_mesh(half, half * _rng.randf_range(0.82, 0.96), h, depth * 0.62 / half, 0.13, 8, true), Transform3D(Basis(Vector3.UP, yaw + _rng.randf_range(-0.22, 0.22)), pos - Vector3(0, 0.5, 0)), true)


## {"type":"rubble","at":[f,r],"radius":3,"height":2.6,"count":22}: a collapsed slope of boulders, highest at the far side.
func _rubble(p: Dictionary) -> void:
	var radius := float(p.get("radius", 3.0))
	var height := float(p.get("height", 2.4))
	for i in int(p.get("count", 20)):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * radius
		var off := [float(p["at"][0]) + cos(a) * d * 0.7, float(p["at"][1]) + sin(a) * d]
		var f := _floor(off)
		if f.y == -INF:
			continue
		var far := clampf(0.5 + cos(a) * d / radius * 0.8, 0.0, 1.0)
		var size := _rng.randf_range(0.35, 0.75) + far * 0.35
		var lift := far * height * (1.0 - d / radius * 0.4) * _rng.randf_range(0.3, 1.0)
		if lift > 0.5:   # raised boulders rest on a stub of fallen rock, not on air
			_rock(_rock_mesh(size * 1.1, size * 0.8, lift + 0.3), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f - Vector3(0, 0.3, 0)), true)
		else:
			lift = minf(lift, size * 0.15)
		var basis := Basis(Vector3(_rng.randf() - 0.5, 1.0, _rng.randf() - 0.5).normalized(), _rng.randf() * TAU)
		_rock(_rock_mesh(size, size * 0.65, size * 0.9, 0.85, 0.3, 7), Transform3D(basis, f + Vector3(0, lift - size * 0.3, 0)), size > 0.55)


## {"type":"spikes","at":[f,r],"radius":3,"count":14,"length":[0.8,2.2]}: stone teeth hanging from the roof.
func _spikes(p: Dictionary) -> void:
	var radius := float(p.get("radius", 3.0))
	var lengths: Array = p.get("length", [0.7, 1.8])
	for i in int(p.get("count", 12)):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * radius
		var f := _floor([float(p["at"][0]) + cos(a) * d, float(p["at"][1]) + sin(a) * d])
		if f.y == -INF:
			continue
		var head := _headroom(f)
		var length := minf(_rng.randf_range(float(lengths[0]), float(lengths[1])), head - 2.0)
		if head >= 18.0 or length < 0.4:
			continue
		var flip := Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, _rng.randf() * TAU)
		_rock(_rock_mesh(length * 0.22, 0.03, length + 0.5, 1.0, 0.16, 7), Transform3D(flip, f + Vector3(0, head + 0.5, 0)), false)


## {"type":"pool","at":[f,r],"radius":3}: shallow standing water. Looks only: no swimming, no collision.
func _pool(p: Dictionary) -> void:
	var radius := float(p.get("radius", 3.0))
	var c := _floor(p["at"])
	if c.y == -INF:
		return
	# the surface sits a little above the typical floor under it, so the rock breaks it into an irregular shore
	var heights: Array = [c.y]
	for i in 16:
		var a := TAU * float(i) / 16.0
		var q := region.floor_near(c.x + cos(a) * radius * 0.55, c.z + sin(a) * radius * 0.55, c.y + 1.2)
		if q.y > -INF and absf(q.y - c.y) < 1.2:
			heights.append(q.y)
	heights.sort()
	var level: float = float(heights[int(float(heights.size()) * 0.6)]) + 0.1
	# tiles are laid only where the floor is just under (or just over) the surface, so no water hangs over a drop
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 0.55
	var span := int(ceil(radius / cell)) + 1
	var phase := _rng.randf() * TAU
	var wet := {}   # grid corner -> 1 inside the shore, 0 outside; the shader fades the water between them
	for ix in range(-span, span + 1):
		for iz in range(-span, span + 1):
			var at := Vector2(float(ix) * cell, float(iz) * cell)
			var inside := at.length() <= radius * (0.9 + 0.12 * sin(at.angle() * 3.0 + phase))
			if inside:
				# two probes are enough: rock below the surface, open air just above it
				var p0 := Vector3(c.x + at.x, level - 0.7, c.z + at.y)
				inside = region.cave.sdf.air(p0) >= 0.0 and region.cave.sdf.air(p0 + Vector3(0, 0.95, 0)) < 0.0
			wet[Vector2i(ix, iz)] = 1.0 if inside else 0.0
	for ix in range(-span, span):
		for iz in range(-span, span):
			var corners := [Vector2i(ix, iz), Vector2i(ix + 1, iz), Vector2i(ix, iz + 1), Vector2i(ix + 1, iz), Vector2i(ix + 1, iz + 1), Vector2i(ix, iz + 1)]
			if corners.all(func(k: Vector2i) -> bool: return float(wet[k]) == 0.0):
				continue
			for k: Vector2i in corners:
				st.set_normal(Vector3.UP)
				st.set_color(Color(1, 1, 1, float(wet[k])))
				st.add_vertex(Vector3(float(k.x) * cell, 0, float(k.y) * cell))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/shallow_water.gdshader")
	m.material_override = mat
	m.position = Vector3(c.x, level, c.z)
	add_child(m)


## {"type":"shaft","at":[f,r],"color":[r,g,b],"width":1.2,"energy":1.4,"lean":[x,z],"rise":false}: light falling through a crack
## in the roof, with dust in it. With "rise" the motes drift upwards (warm air leaving through a chimney).
func _shaft(p: Dictionary) -> void:
	var f := _floor(p["at"])
	if f.y == -INF:
		return
	var head := minf(_headroom(f, 30.0), 30.0) + 0.6
	var width := float(p.get("width", 1.2))
	var col := Color(p["color"][0], p["color"][1], p["color"][2])
	var cyl := CylinderMesh.new()
	cyl.top_radius = width * 0.35
	cyl.bottom_radius = width
	cyl.height = head
	cyl.radial_segments = 20
	cyl.cap_top = false
	cyl.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = cyl
	var mat := ShaderMaterial.new()
	mat.shader = SHAFT_SHADER
	mat.set_shader_parameter("tint", col)
	mat.set_shader_parameter("strength", float(p.get("strength", 0.16)))
	mat.set_shader_parameter("height", head)
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = f + Vector3(0, head * 0.5, 0)
	add_child(beam)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = float(p.get("energy", 1.2))
	light.omni_range = width * 4.0 + 2.0
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	light.position = f + Vector3(0, 1.4, 0)
	light.add_to_group("light_sources")
	add_child(light)
	var rising := bool(p.get("rise", false))
	_motes(f + Vector3(0, head * 0.45, 0), Vector3(width * 0.6, head * 0.42, width * 0.6), col, Vector3(0, 0.25 if rising else -0.06, 0), 46, 0.035)


## {"type":"drips","at":[f,r],"radius":1.2}: drops falling from the roof.
func _drips(p: Dictionary) -> void:
	var f := _floor(p["at"])
	if f.y == -INF:
		return
	var head := minf(_headroom(f), 9.0) - 0.3
	var radius := float(p.get("radius", 1.0))
	var ps := _particles(Vector3(radius, 0.05, radius), Color(0.7, 0.85, 1.0), 14, 0.05)
	ps.position = f + Vector3(0, head, 0)
	ps.lifetime = sqrt(2.0 * head / 9.0)
	ps.gravity = Vector3(0, -9.0, 0)
	ps.initial_velocity_min = 0.0
	ps.initial_velocity_max = 0.0
	(ps.mesh as SphereMesh).height = 0.28


func _motes(centre: Vector3, extent: Vector3, col: Color, drift: Vector3, amount: int, size: float) -> void:
	var ps := _particles(extent, col, amount, size)
	ps.position = centre
	ps.lifetime = 7.0
	ps.preprocess = 7.0
	ps.gravity = drift * 0.2
	ps.direction = drift.normalized() if drift.length() > 0.001 else Vector3.DOWN
	ps.initial_velocity_min = drift.length() * 0.5
	ps.initial_velocity_max = drift.length() * 1.5


func _particles(extent: Vector3, col: Color, amount: int, size: float) -> CPUParticles3D:
	var ps := CPUParticles3D.new()
	ps.amount = amount
	ps.spread = 25.0
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ps.emission_box_extents = extent
	var mesh := SphereMesh.new()
	mesh.radius = size * 0.5
	mesh.height = size
	mesh.radial_segments = 4
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	mesh.material = mat
	ps.mesh = mesh
	add_child(ps)
	return ps


# --- what the mad goblins leave behind ---------------------------------------

## Rock faces around the hall centre: [{at: point on the rock, n: outward normal}], found with rays once the cave collides.
func _wall_spots(count: int, heights: Array, turn_deg: float, arc_deg: float, rng: RandomNumberGenerator) -> Array:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var out: Array = []
	if not is_inside_tree():
		return out
	var base := region.floor_near(_centre.x, _centre.z, _centre.y + 0.5)
	var floor_y := base.y if base.y > -INF else _centre.y - 3.2
	var space := get_world_3d().direct_space_state
	var ahead := _fwd
	var tries := 0
	while out.size() < count and tries < count * 4:
		tries += 1
		var a := deg_to_rad(turn_deg + rng.randf_range(-arc_deg, arc_deg) * 0.5)
		var from := Vector3(_centre.x, floor_y + rng.randf_range(float(heights[0]), float(heights[1])), _centre.z)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead.rotated(Vector3.UP, a) * 12.0, 1))
		if hit.is_empty() or absf((hit["normal"] as Vector3).y) > 0.55:
			continue
		if out.any(func(o: Dictionary) -> bool: return (o["at"] as Vector3).distance_to(hit["position"]) < 0.55):
			continue
		out.append({"at": hit["position"], "n": hit["normal"]})
	return out


## A flat paint stroke lying just off the rock: `x`/`y` are in the wall's own plane.
func _stroke(st: SurfaceTool, spot: Dictionary, x: float, y: float, w: float, h: float, tilt: float) -> void:
	var n: Vector3 = spot["n"]
	var side := n.cross(Vector3.UP).normalized()
	var up := side.cross(n).normalized()
	var centre: Vector3 = (spot["at"] as Vector3) + n * 0.09 + side * x + up * y
	var across := side * cos(tilt) + up * sin(tilt)
	var along := up * cos(tilt) - side * sin(tilt)
	var a := centre - across * w * 0.5 - along * h * 0.5
	var b := centre + across * w * 0.5 - along * h * 0.5
	var c := centre + across * w * 0.35 + along * h * 0.5
	var d := centre - across * w * 0.35 + along * h * 0.5
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(v)


func _paint(st: SurfaceTool, color: Color) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color * 0.22   # readable in the dark without lighting anything around it
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## {"type":"tally","count":20,"height":[0.5,2.2],"turn":0,"arc":360}: scratched counts, four strokes and one across.
func _tally(p: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.randi()
	var spots: Array = await _wall_spots(int(p.get("count", 16)), p.get("height", [0.5, 2.0]), float(p.get("turn", 0.0)), float(p.get("arc", 360.0)), rng)
	if spots.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spot: Dictionary in spots:
		var tall := rng.randf_range(0.2, 0.34)
		var strokes := 4 if rng.randf() < 0.75 else rng.randi_range(1, 3)
		for i in strokes:
			_stroke(st, spot, (i - 1.5) * 0.085 + rng.randf_range(-0.012, 0.012), rng.randf_range(-0.02, 0.02), 0.026, tall, rng.randf_range(-0.12, 0.12))
		if strokes == 4:
			_stroke(st, spot, 0.0, 0.0, 0.024, 0.42, rng.randf_range(0.95, 1.25))
	_paint(st, Color(0.78, 0.72, 0.6))


## {"type":"eyes","count":3,"height":[1.4,2.4],"turn":0,"arc":200}: staring eyes daubed in ochre, some far too large.
func _eyes(p: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.randi()
	var spots: Array = await _wall_spots(int(p.get("count", 3)), p.get("height", [1.2, 2.2]), float(p.get("turn", 0.0)), float(p.get("arc", 360.0)), rng)
	if spots.is_empty():
		return
	var ochre := SurfaceTool.new()
	ochre.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spot: Dictionary in spots:
		var size := rng.randf_range(0.16, 0.42)
		for eye in [-1.0, 1.0]:
			for i in 12:   # an uneven ring
				var a := TAU * i / 12.0
				var r := size * rng.randf_range(0.85, 1.15)
				_stroke(ochre, spot, eye * size * 1.3 + cos(a) * r, sin(a) * r * 0.7, size * 0.55, size * 0.16, a + PI * 0.5)
			_stroke(ochre, spot, eye * size * 1.3, 0.0, size * 0.4, size * 0.4, 0.0)
		_stroke(ochre, spot, rng.randf_range(-0.1, 0.1), -size * 1.5, 0.04, size * 1.2, rng.randf_range(-0.2, 0.2))   # a drip
	_paint(ochre, Color(0.72, 0.2, 0.07))


## {"type":"cairns","at":[f,r],"radius":2,"count":3,"stones":5}: stones stacked with great care, none of them for any use.
func _cairns(p: Dictionary) -> void:
	var radius := float(p.get("radius", 1.5))
	for i in int(p.get("count", 3)):
		var a := TAU * i / maxf(float(p.get("count", 3)), 1.0) + _rng.randf_range(-0.3, 0.3)
		var d := radius * _rng.randf_range(0.6, 1.0)
		var f := _floor([float(p["at"][0]) + cos(a) * d, float(p["at"][1]) + sin(a) * d])
		if f.y == -INF:
			continue
		var y := -0.08
		var size := _rng.randf_range(0.24, 0.34)
		for s in int(p.get("stones", 5)) - _rng.randi_range(0, 2):
			var h := size * _rng.randf_range(0.55, 0.75)
			var lean := Vector3(_rng.randf_range(-0.03, 0.03), y, _rng.randf_range(-0.03, 0.03))
			_rock(_rock_mesh(size, size * 0.86, h, 0.85, 0.16, 7, true), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f + lean), false)
			y += h * 0.96
			size *= 0.8


## {"type":"coals","at":[f,r]}: a ring of small stones around a few embers that somebody keeps alive.
func _coals(p: Dictionary) -> void:
	var f := _floor(p["at"])
	if f.y == -INF:
		return
	for i in 7:
		var a := TAU * i / 7.0
		_rock(_rock_mesh(0.13, 0.09, 0.14, 0.9, 0.3, 6), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f + Vector3(cos(a) * 0.34, -0.04, sin(a) * 0.34)), false)
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = Color(1.0, 0.42, 0.08)
	for i in 6:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(_rng.randf_range(0.05, 0.12), 0.035, _rng.randf_range(0.05, 0.1))
		m.mesh = box
		m.material_override = ember
		m.position = f + Vector3(_rng.randf_range(-0.18, 0.18), 0.05, _rng.randf_range(-0.18, 0.18))
		m.rotation.y = _rng.randf() * TAU
		add_child(m)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.light_energy = 0.9
	light.omni_range = 4.5
	light.position = f + Vector3(0, 0.5, 0)
	light.add_to_group("light_sources")
	add_child(light)
	_motes(f + Vector3(0, 0.9, 0), Vector3(0.18, 0.5, 0.18), Color(1.0, 0.55, 0.2), Vector3(0, 0.3, 0), 10, 0.025)


# --- stone arrangements, silk and crystal -------------------------------------

## [forward, right] offsets of a "stones" part: a ring, an arc of one, a coil towards the middle or a broken line across.
static func stone_layout(p: Dictionary) -> Array:
	var at := Vector2(float(p["at"][0]), float(p["at"][1]))
	var count := int(p.get("count", 8))
	var radius := float(p.get("radius", 2.5))
	var out: Array = []
	for i in count:
		var t := float(i) / maxf(count, 1)
		match str(p.get("shape", "ring")):
			"spiral":
				out.append(at + Vector2.from_angle(t * TAU * 1.7) * radius * (1.0 - t * 0.8))
			"line":
				out.append(at + Vector2(sin(i * 2.3) * 0.35, (t - 0.5) * radius * 2.0))
			"arc":
				out.append(at + Vector2.from_angle(t * PI * 1.15 - 0.6) * radius)
			_:
				out.append(at + Vector2.from_angle(t * TAU) * radius)
	return out


## {"type":"stones","shape":"ring","at":[f,r],"radius":2.5,"count":8,"size":0.6,"height":0.35}
func _stones(p: Dictionary) -> void:
	var size := float(p.get("size", 0.6))
	var height := float(p.get("height", 0.35))
	for o: Vector2 in stone_layout(p):
		var f := _floor([o.x, o.y])
		if f.y == -INF:
			continue
		var s := size * _rng.randf_range(0.75, 1.15)
		_rock(_rock_mesh(s, s * 0.7, height * _rng.randf_range(0.8, 1.2) + 0.25, 0.85, 0.2, 8), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f - Vector3(0, 0.25, 0)), height > 0.45)


func _silk(alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.66, 0.68, 0.72, alpha)
	mat.emission_enabled = true
	mat.emission = Color(0.09, 0.1, 0.12)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## A thread as a thin ribbon seen from both sides, so one mesh holds a whole web.
func _thread_into(st: SurfaceTool, a: Vector3, b: Vector3, width: float) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	for turn in [side, along.cross(side)]:
		var w: Vector3 = turn * width * 0.5
		for v: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w]:
			st.add_vertex(v)


func _finish_silk(st: SurfaceTool, alpha: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _silk(alpha)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## {"type":"webs","items":[[f,r,width,height,turn_deg],...]}: sheets of web hung off the floor, high enough to pass under or
## beside. Looks only: nothing sticks to them.
func _webs(p: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for it in p["items"]:
		var f := _floor([it[0], it[1]])
		if f.y == -INF:
			continue
		var head := _headroom(f, 9.0)
		var half_w := float(it[2]) * 0.5
		var half_h := minf(float(it[3]), head - 0.4) * 0.5
		if half_h < 0.4:
			continue
		any = true
		var side := _right.rotated(Vector3.UP, deg_to_rad(float(it[4])))
		var hub := f + Vector3(0, minf(head - half_h - 0.2, half_h + float(p.get("lift", 0.5))), 0)
		var spokes := 13
		var rim: Array = []
		for i in spokes:
			var a := TAU * i / spokes + _rng.randf_range(-0.1, 0.1)
			var tip := hub + side * cos(a) * half_w * _rng.randf_range(0.85, 1.15) + Vector3.UP * sin(a) * half_h * _rng.randf_range(0.85, 1.15)
			rim.append(tip)
			_thread_into(st, hub, tip, 0.016)
		for ring in [0.22, 0.4, 0.58, 0.77, 0.95]:
			for i in spokes:
				var a: Vector3 = hub.lerp(rim[i], ring)
				var b: Vector3 = hub.lerp(rim[(i + 1) % spokes], ring)
				var sag := a.lerp(b, 0.5) + Vector3(0, -0.05, 0)
				_thread_into(st, a, sag, 0.011)
				_thread_into(st, sag, b, 0.011)
	if any:
		_finish_silk(st, 0.5)


## {"type":"sacs","at":[f,r],"radius":3,"count":8,"size":0.5}: wrapped shapes hanging from the roof on long threads.
## {"type":"threads", ...}: the threads alone.
func _sacs(p: Dictionary, wrapped := true) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radius := float(p.get("radius", 3.0))
	var size := float(p.get("size", 0.45))
	var hung := 0
	for i in int(p.get("count", 8)):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * radius
		var f := _floor([float(p["at"][0]) + cos(a) * d, float(p["at"][1]) + sin(a) * d])
		if f.y == -INF:
			continue
		var head := _headroom(f)
		if head < 2.6 or head >= 18.0:
			continue
		var low := _rng.randf_range(2.0, maxf(2.1, head - 1.0))
		var sway := Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.1, 0.1))
		_thread_into(st, f + Vector3(0, head + 0.3, 0), f + Vector3(0, low, 0) + sway, 0.018)
		hung += 1
		if wrapped:
			var s := size * _rng.randf_range(0.7, 1.25)
			var sac := _blob(Vector3(s * 0.55, s * 1.1, s * 0.55), Color(0.36, 0.35, 0.33))
			sac.position = f + Vector3(0, low - s * 0.9, 0) + sway
			sac.rotation = Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf() * TAU, _rng.randf_range(-0.15, 0.15))
	if hung > 0:
		_finish_silk(st, 0.65)


func _threads(p: Dictionary) -> void:
	_sacs(p, false)


func _blob(half: Vector3, color: Color) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 8
	ball.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	var m := MeshInstance3D.new()
	m.mesh = ball
	m.material_override = mat
	m.scale = half
	add_child(m)
	return m


## {"type":"eggs","at":[f,r],"radius":3,"count":5}: low silk mounds studded with eggs.
func _eggs(p: Dictionary) -> void:
	var radius := float(p.get("radius", 3.0))
	var count := int(p.get("count", 5))
	for i in count:
		var a := TAU * i / maxf(count, 1) + _rng.randf_range(-0.25, 0.25)
		var f := _floor([float(p["at"][0]) + cos(a) * radius, float(p["at"][1]) + sin(a) * radius])
		if f.y == -INF:
			continue
		_blob(Vector3(0.75, 0.2, 0.75), Color(0.3, 0.3, 0.3)).position = f + Vector3(0, 0.02, 0)
		for e in _rng.randi_range(4, 7):
			var off := Vector3(_rng.randf_range(-0.4, 0.4), 0.2, _rng.randf_range(-0.4, 0.4))
			var s := _rng.randf_range(0.13, 0.2)
			_blob(Vector3(s, s * 1.3, s), Color(0.55, 0.51, 0.41)).position = f + off


## {"type":"crystals","at":[f,r],"radius":3,"count":6,"color":[r,g,b],"size":0.8,"light":0.8}: clusters of glowing points.
func _crystals(p: Dictionary) -> void:
	var radius := float(p.get("radius", 3.0))
	var size := float(p.get("size", 0.8))
	var col := Color(p["color"][0], p["color"][1], p["color"][2])
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col * 0.55
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.9
	var lit := 0
	for i in int(p.get("count", 6)):
		var a := TAU * i / maxf(float(p.get("count", 6)), 1.0) + _rng.randf_range(-0.4, 0.4)
		var d := radius * _rng.randf_range(0.55, 1.1)
		var f := _floor([float(p["at"][0]) + cos(a) * d, float(p["at"][1]) + sin(a) * d])
		if f.y == -INF:
			continue
		for k in _rng.randi_range(3, 5):
			var h := size * _rng.randf_range(0.35, 1.0)
			var shard := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = h * 0.16
			cone.height = h
			cone.radial_segments = 5
			cone.rings = 0
			shard.mesh = cone
			shard.material_override = mat
			shard.transform = Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.55, 0.55), _rng.randf() * TAU, _rng.randf_range(-0.55, 0.55))), f + Vector3(_rng.randf_range(-0.25, 0.25), h * 0.32, _rng.randf_range(-0.25, 0.25)))
			add_child(shard)
		if lit < 2 and float(p.get("light", 0.8)) > 0.0:
			lit += 1
			var light := OmniLight3D.new()
			light.light_color = col
			light.light_energy = float(p.get("light", 0.8))
			light.omni_range = 4.5
			light.position = f + Vector3(0, 0.8, 0)
			light.add_to_group("light_sources")
			add_child(light)


## Whether something already lies where a loose prop of this size would go.
func _crowded(at: Vector3, size: float) -> bool:
	for group in ["pickups", "stashes", "loose_props"]:
		for n: Node3D in get_tree().get_nodes_in_group(group):
			var reach := size if group == "loose_props" else size * 0.5 + 0.7
			if n.global_position.distance_to(at) < reach:
				return true
	return false


## {"type":"scatter","at":[f,r],"radius":2,"role":"bone_pile","count":3,"size":0.5}: existing small props lying on the floor.
## Placed a couple of physics frames later, so they rest on the drawn rock and not on the field estimate a few centimetres off.
func _scatter(p: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.randi()
	var radius := float(p.get("radius", 1.5))
	var spots: Array = []
	for i in int(p.get("count", 3)):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var f := _floor([float(p["at"][0]) + cos(a) * d, float(p["at"][1]) + sin(a) * d])
		if f.y > -INF:
			spots.append(f)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for f: Vector3 in spots:
		var level := f.y + 0.6
		var ground := func(x: float, z: float) -> Vector3: return region.floor_physical(x, z, level)
		var prop := PropKit.make(str(p["role"]), rng, float(p.get("size", 0.4)) * rng.randf_range(0.75, 1.2), str(p.get("mode", "width")))
		prop.position = region.floor_physical(f.x, f.z, level)
		prop.rotation.y = rng.randf() * TAU
		if bool(p.get("lie", false)):
			prop.rotation.x = PI * 0.5
		if _crowded(prop.position, float(p.get("size", 0.4)) * (1.3 if p.get("lie", false) else 1.0)):
			prop.free()   # not through a pickup, a stash or another loose piece
			continue
		add_child(prop)
		if Placement.settle_node(prop, ground, 0.8, 0.3, true):
			prop.set_meta("grounded", true)
			prop.set_meta("on_drawn_floor", true)
			prop.add_to_group("loose_props")
		else:
			prop.queue_free()   # a ledge or a steep slope: better nothing than a floating item
