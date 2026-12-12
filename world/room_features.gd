class_name RoomFeatures
extends Node3D
## What the creatures of a room have left there: silk, eggs, bones, crystal, the mad goblins' marks. No built rock, light beams or
## flat water (user's F8 reports 11.12.2026). Data: data/room_features.json. Positions are [forward, right] metres from the hall centre, forward meaning
## away from the room's entrance, so a piece stays in view when the layout changes. The cave itself is not touched.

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


## A feature's position: world "<key>_xz": [x, z] when given (long features spanning several rooms), otherwise the [forward, right] offset "<key>".
func _spot(p: Dictionary, key: String) -> Vector3:
	if p.has(key + "_xz"):
		var xz: Array = p[key + "_xz"]
		return _drawn_floor(float(xz[0]), float(xz[1]), float(p.get("y", -INF)))   # "y": search down from there (a floor above the hall centre)
	return _floor(p[key])


## World point for a [forward, right] offset, on the cave floor. y is -INF where there is no floor.
func _floor(at: Array) -> Vector3:
	var p := _centre + _fwd * float(at[0]) + _right * float(at[1])
	return _drawn_floor(p.x, p.z)


## The floor as drawn, found against the cave's own triangles. The distance field is not enough: it also holds shapes too
## thin to appear in the surface, and a stone set on one of those hangs in the air.
func _drawn_floor(x: float, z: float, level := -INF) -> Vector3:
	var from := Vector3(x, (_centre.y if level == -INF else level) + 0.5, z)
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
	var reach := AABB(_centre - Vector3(32, 40, 32), Vector3(64, 60, 64))   # world-placed features (at_xz) may lie well outside the hall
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


func _rock(mesh: ArrayMesh, xf: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = region.cave.material
	m.transform = xf
	add_child(m)


# --- parts -------------------------------------------------------------------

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
			_rock(_rock_mesh(size, size * 0.86, h, 0.85, 0.16, 7, true), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f + lean))
			y += h * 0.96
			size *= 0.8


## {"type":"coals","at":[f,r]}: a ring of small stones around a few embers that somebody keeps alive.
func _coals(p: Dictionary) -> void:
	var f := _floor(p["at"])
	if f.y == -INF:
		return
	for i in 7:
		var a := TAU * i / 7.0
		_rock(_rock_mesh(0.13, 0.09, 0.14, 0.9, 0.3, 6), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f + Vector3(cos(a) * 0.34, -0.04, sin(a) * 0.34)))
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


# --- the geckos' home: a small lava pool -----------------------------------------

## {"type":"lava","at":[f,r],"radius":2.0,"cracks":6}: a crusted pool of lava with glowing cracks running out of it, a warm flickering light and rising sparks.
## Decoration only: it does not hurt. The crust, the ridge of dark stones round the rim and the uneven glow keep it from reading as a flat sheet.
func _lava(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var radius := float(p.get("radius", 2.0))
	if bool(p.get("pile", false)):
		_lava_pile(p, f, radius)
		return
	var rim := 36
	var ph1 := _rng.randf() * TAU
	var ph2 := _rng.randf() * TAU
	var shape: Array = []   # the pool's outline: a smooth, uneven blob (a few low waves, not random points)
	for i in rim:
		var a := TAU * float(i) / float(rim)
		var wob := 0.86 + 0.09 * sin(a * 2.0 + ph1) + 0.06 * sin(a * 3.0 + ph2)
		shape.append(Vector2(cos(a), sin(a)) * radius * wob)
	# the glow: three rings from a hot middle to a dark red edge, every vertex on the floor under it so the edge never floats or sinks
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_k := [0.0, 0.45, 0.8, 1.0]
	var ring_c := [Color(1.0, 0, 0), Color(0.95, 0, 0), Color(0.6, 0, 0), Color(0.0, 0, 0)]   # COLOR.r: hot middle to cooled rim (world/lava_flow.gdshader)
	var pts: Array = []
	for r in ring_k.size():
		var row: Array = []
		var last_y := f.y
		for i in rim:
			var q := Vector2(f.x, f.z) + (shape[i] as Vector2) * float(ring_k[r])
			var g := _drawn_floor(q.x, q.y)
			if g.y != -INF and absf(g.y - last_y) < 0.35:
				last_y = g.y   # follow the floor, but never jump: a bad lookup keeps the neighbour's height
			row.append(Vector3(q.x, last_y + 0.09 + float(r) * 0.01, q.y))
		# smooth the ring once so one lumpy sample cannot make a spike
		var smooth: Array = []
		for i in rim:
			var a3: Vector3 = row[(i + rim - 1) % rim]
			var b3: Vector3 = row[i]
			var c3: Vector3 = row[(i + 1) % rim]
			smooth.append(Vector3(b3.x, maxf(b3.y, (a3.y + b3.y * 2.0 + c3.y) * 0.25), b3.z))
		pts.append(smooth)
	for r in ring_k.size() - 1:
		for i in rim:
			var j := (i + 1) % rim
			var quad := [[pts[r][i], ring_c[r]], [pts[r + 1][i], ring_c[r + 1]], [pts[r + 1][j], ring_c[r + 1]], [pts[r][i], ring_c[r]], [pts[r + 1][j], ring_c[r + 1]], [pts[r][j], ring_c[r]]]
			if r == 0:
				quad = [[pts[0][i], ring_c[0]], [pts[1][i], ring_c[1]], [pts[1][j], ring_c[1]]]
			for v in quad:
				st.set_color(v[1])
				st.add_vertex(v[0])
	var level := f.y + 0.06
	var glow := MeshInstance3D.new()
	glow.mesh = st.commit()
	glow.material_override = _lava_mat(false, 0.0, float(p.get("crust", 0.55)))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	var mat := StandardMaterial3D.new()   # the cracks
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if bool(p.get("steam", radius > 2.2)):
		_steam(f + Vector3(radius * 0.3, 0.1, 0), 0.8)
	# a few heavier crust plates riding on it
	for i in 4:
		var a3 := _rng.randf() * TAU
		var d := radius * 0.6 * sqrt(_rng.randf())
		_rock(_rock_mesh(_rng.randf_range(0.14, 0.3), _rng.randf_range(0.1, 0.22), 0.06, 0.8, 0.3, 7, true), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(f.x + cos(a3) * d, level + 0.02, f.z + sin(a3) * d)))
	# the rim: dark stones set round the edge, the crust piled up where it cooled
	for i in range(0, rim, 2):
		var out: Vector2 = (shape[i] as Vector2) * 1.1
		var g := _drawn_floor(f.x + out.x, f.z + out.y)
		if g.y == -INF or absf(g.y - f.y) > 0.8:
			continue
		_rock(_rock_mesh(_rng.randf_range(0.16, 0.3), _rng.randf_range(0.1, 0.22), _rng.randf_range(0.12, 0.3), 0.8, 0.3, 8), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), g + Vector3(0, -0.05, 0)))
	# cracks that glow, running out of the pool along the floor
	var crack := SurfaceTool.new()
	crack.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := 0
	for i in int(p.get("cracks", 6)):
		var a5 := _rng.randf() * TAU
		var dir := Vector2(cos(a5), sin(a5))
		var at := Vector2(f.x, f.z) + dir * radius * 0.95
		var prev := Vector3(at.x, level, at.y)
		var width := 0.07
		var bend := _rng.randf_range(-0.22, 0.22)   # a steady curve rather than random zigzags
		for s in _rng.randi_range(6, 11):
			dir = dir.rotated(bend + _rng.randf_range(-0.12, 0.12))
			at += dir * _rng.randf_range(0.2, 0.34)
			var g := _drawn_floor(at.x, at.y)
			if g.y == -INF or absf(g.y - f.y) > 0.9:
				break
			var next := Vector3(at.x, g.y + 0.04, at.y)
			var side := Vector3(-dir.y, 0.0, dir.x) * width * 0.5
			for v in [prev - side, prev + side, next + side, prev - side, next + side, next - side]:
				crack.set_color(Color(0.85, 0.24, 0.03, 1.0).lerp(Color(0.45, 0.09, 0.03), clampf(1.0 - width / 0.07, 0.0, 1.0)))
				crack.add_vertex(v)
			prev = next
			width *= 0.88
			made += 1
	if made > 0:
		var cm := MeshInstance3D.new()
		cm.mesh = crack.commit()
		cm.material_override = mat
		add_child(cm)
	_lava_light(f, radius)


## {"type":"lava_stream","at_xz":[x,z],"to_xz":[x,z],"width":0.8}: a glowing lava stream along the floor from one point to another (between pools), a bright
## core in a darker edge with a slow ripple in its width; it stops where the floor breaks off. Decoration only.
func _lava_stream(p: Dictionary) -> void:
	var a := _spot(p, "at")
	var b := _spot(p, "to")
	if a.y == -INF or b.y == -INF:
		return
	var width := float(p.get("width", 0.8))
	var total := Vector2(b.x - a.x, b.z - a.z).length()
	if total < 0.5:
		return
	var steps := int(ceil(total / 0.4))
	var dir0 := Vector2(b.x - a.x, b.z - a.z) / total
	var norm := Vector2(-dir0.y, dir0.x)
	var ph := _rng.randf() * TAU
	var bend := _rng.randf_range(0.8, 1.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_l := Vector3.INF
	var prev_r := Vector3.INF
	var prev_v := 0.0
	var run := 0.0
	var prev_c := Vector2(a.x, a.z)
	var last_y := a.y
	var lights := 0
	for i in steps + 1:
		var t := float(i) / float(steps)
		var sway := sin(t * PI * bend + ph) * total * 0.06 * sin(t * PI)   # a lazy meander, ends pinned to the pools
		var c := Vector2(a.x, a.z) + dir0 * total * t + norm * sway
		run += c.distance_to(prev_c)
		prev_c = c
		var g := _drawn_floor(c.x, c.y)
		if g.y == -INF or absf(g.y - last_y) > 0.55:
			prev_l = Vector3.INF
			continue
		last_y = g.y
		var w := width * (0.8 + 0.3 * sin(t * 11.0 + ph)) * clampf(minf(t, 1.0 - t) * 6.0 + 0.5, 0.5, 1.0)
		var y := g.y + 0.07
		var pl := Vector3(c.x + norm.x * w * 0.5, y, c.y + norm.y * w * 0.5)
		var pr := Vector3(c.x - norm.x * w * 0.5, y, c.y - norm.y * w * 0.5)
		if prev_l != Vector3.INF:
			_ribbon_quad(st, prev_l, prev_r, pl, pr, prev_v, run)
		prev_l = pl
		prev_r = pr
		prev_v = run
		if i % 12 == 6 and lights < 3:
			lights += 1
			_motes(Vector3(c.x, y + 0.5, c.y), Vector3(0.35, 0.35, 0.35), Color(1.0, 0.5, 0.15), Vector3(0, 0.4, 0), 4, 0.02)
	var mesh := st.commit()
	if mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _lava_mat(true, 0.35, 0.35)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mid := _spot({"at_xz": [(a.x + b.x) * 0.5, (a.z + b.z) * 0.5]}, "at")
	if mid.y != -INF:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.45, 0.14)
		light.light_energy = 0.9
		light.omni_range = 4.5
		light.position = mid + Vector3(0, 0.6, 0)
		light.add_to_group("light_sources")
		add_child(light)


## The gecko home as a heap of dark rock with lava glowing between the stones (Meshy "Rocha Magma", props_meshy/magma_pile.glb): the model stands where the pool would,
## with the same warm light, sparks and a few cracks seeping from its foot.
func _lava_pile(p: Dictionary, f: Vector3, radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _rng.randi()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var level := f.y + 0.6
	var ground := func(x: float, z: float) -> Vector3: return region.floor_physical(x, z, level)
	var prop := PropKit.make("magma_pile", rng, radius * 1.5, "width")
	prop.position = region.floor_physical(f.x, f.z, level)
	prop.rotation.y = rng.randf() * TAU
	add_child(prop)
	Placement.settle_node(prop, ground, 0.8, 0.3, true)   # a heap this big may not pass the loose-prop slope test; it stays on the floor it was put on
	prop.set_meta("grounded", true)
	prop.set_meta("on_drawn_floor", true)
	# The heap is solid: a squat cylinder body at its measured size (the player walked through it).
	var pr := float(prop.get_meta("radius", radius * 0.75))
	var ph := float(prop.get_meta("height", 1.2))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = maxf(pr * 0.8, 0.5)
	cyl.height = maxf(ph * 0.9, 0.6)
	cs.shape = cyl
	cs.position = Vector3(0, cyl.height * 0.5, 0)
	body.add_child(cs)
	prop.add_child(body)
	var crack := SurfaceTool.new()
	crack.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := 0
	for i in int(p.get("cracks", 5)):
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var at := Vector2(f.x, f.z) + dir * radius * 0.7
		var prev := Vector3(at.x, f.y + 0.05, at.y)
		var width := 0.1
		var bend := rng.randf_range(-0.2, 0.2)
		for s in rng.randi_range(5, 9):
			dir = dir.rotated(bend + rng.randf_range(-0.1, 0.1))
			at += dir * rng.randf_range(0.2, 0.32)
			var g := _drawn_floor(at.x, at.y)
			if g.y == -INF or absf(g.y - f.y) > 0.6:
				break
			var next := Vector3(at.x, g.y + 0.04, at.y)
			var side := Vector3(-dir.y, 0.0, dir.x) * width * 0.5
			for v in [prev - side, prev + side, next + side, prev - side, next + side, next - side]:
				crack.set_color(Color(0.85, 0.24, 0.03).lerp(Color(0.5, 0.1, 0.03), clampf(1.0 - width / 0.1, 0.0, 1.0)))
				crack.add_vertex(v)
			prev = next
			width *= 0.88
			made += 1
	if made > 0:
		var cm := MeshInstance3D.new()
		cm.mesh = crack.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.material_override = mat
		add_child(cm)
	_lava_light(f, radius)


func _lava_light(f: Vector3, radius: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.14)
	light.light_energy = 2.0
	light.omni_range = 9.0
	light.position = f + Vector3(0, 0.9, 0)
	light.add_to_group("light_sources")
	add_child(light)
	var flicker := create_tween().set_loops()
	flicker.tween_property(light, "light_energy", 2.5, 0.9).set_trans(Tween.TRANS_SINE)
	flicker.tween_property(light, "light_energy", 1.6, 1.3).set_trans(Tween.TRANS_SINE)
	_motes(f + Vector3(0, 1.2, 0), Vector3(radius * 0.6, 0.6, radius * 0.6), Color(1.0, 0.5, 0.15), Vector3(0, 0.5, 0), 18, 0.03)


# --- the magma gecko habitat (12.12.2026, after the user's reference sheet docs/plans/world/Magma/Magma_Env_Ref.jpeg) ---------------
# Stepped basalt ledges with lava falling down them, steaming crater vents, glowing egg clutches and moving crusted lava.

const LAVA_SHADER := preload("res://world/lava_flow.gdshader")
const SMOKE_TEX := preload("res://assets/vfx/smoke_particle.png")


var _basalt: StandardMaterial3D


## Dark, matte basalt for the ledges and cones: stands out from the warm cave floor, facets catch the lava's light.
func _basalt_rock(mesh: ArrayMesh, xf: Transform3D) -> void:
	if _basalt == null:
		_basalt = StandardMaterial3D.new()
		_basalt.albedo_color = Color(0.16, 0.13, 0.125)
		_basalt.roughness = 0.95
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _basalt
	m.transform = xf
	add_child(m)


func _lava_mat(along_uv: bool, speed: float, crust: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LAVA_SHADER
	m.set_shader_parameter("along_uv", along_uv)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("crust", crust)
	m.set_shader_parameter("drift", Vector2(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.05, 0.05)))
	return m


## One quad of a lava ribbon: UV x across (0 left, 1 right), y along in metres; COLOR.r = 1 (hot).
func _ribbon_quad(st: SurfaceTool, pl: Vector3, pr: Vector3, nl: Vector3, nr: Vector3, v0: float, v1: float) -> void:
	for q in [[pl, 0.0, v0], [nl, 0.0, v1], [nr, 1.0, v1], [pl, 0.0, v0], [nr, 1.0, v1], [pr, 1.0, v0]]:
		st.set_color(Color(1, 0, 0))
		st.set_uv(Vector2(q[1], q[2]))
		st.add_vertex(q[0])


## Steam or smoke rising in a slow grey column (no light of its own).
func _steam(at: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.amount = int(5 + 5 * size)
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.anim_offset_max = 1.0
	p.direction = Vector3.UP
	p.spread = 8.0
	p.initial_velocity_min = 0.35 * size + 0.2
	p.initial_velocity_max = 0.55 * size + 0.3
	p.gravity = Vector3(0.05, 0.06, 0.0)
	p.angle_min = -30.0
	p.angle_max = 30.0
	p.scale_amount_min = 0.6 * size
	p.scale_amount_max = 1.1 * size
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 2.2))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.5, 0.47, 0.0))
	grad.add_point(0.15, Color(0.55, 0.5, 0.47, 0.22))
	grad.set_color(grad.get_point_count() - 1, Color(0.3, 0.29, 0.3, 0.0))
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = SMOKE_TEX
	mat.particles_anim_h_frames = 2
	mat.particles_anim_v_frames = 2
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## Glowing cracks in the ash running out from a point (vents, terraces).
func _cracks(f: Vector3, radius: float, count: int, width0: float = 0.07) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := 0
	for i in count:
		var dir := Vector2.from_angle(_rng.randf() * TAU)
		var at := Vector2(f.x, f.z) + dir * radius
		var g0 := _drawn_floor(at.x, at.y)
		if g0.y == -INF:
			continue
		var prev := Vector3(at.x, g0.y + 0.04, at.y)
		var width := width0
		var bend := _rng.randf_range(-0.22, 0.22)
		for s in _rng.randi_range(5, 10):
			dir = dir.rotated(bend + _rng.randf_range(-0.12, 0.12))
			at += dir * _rng.randf_range(0.2, 0.34)
			var g := _drawn_floor(at.x, at.y)
			if g.y == -INF or absf(g.y - prev.y) > 0.4:
				break
			var next := Vector3(at.x, g.y + 0.04, at.y)
			var side := Vector3(-dir.y, 0.0, dir.x) * width * 0.5
			for v in [prev - side, prev + side, next + side, prev - side, next + side, next - side]:
				st.set_color(Color(0.85, 0.24, 0.03).lerp(Color(0.45, 0.09, 0.03), clampf(1.0 - width / width0, 0.0, 1.0)))
				st.add_vertex(v)
			prev = next
			width *= 0.86
			made += 1
	if made == 0:
		return
	var cm := MeshInstance3D.new()
	cm.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cm.material_override = mat
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cm)


func _warm_light(at: Vector3, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.14)
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	light.add_to_group("light_sources")
	add_child(light)
	return light


## One triangle turned to face `outward` (Godot's front face winds the other way from the right-hand normal).
func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	if (b - a).cross(c - a).dot(outward) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## A basalt slab: an uneven outline (local xz around `centre`) pushed up from `bottom` to `top`, its sides broken into narrow column faces, the top
## edge chamfered. Returns the mesh's points for the collision hull.
func _basalt_slab(st: SurfaceTool, outline: Array, centre: Vector3, bottom: float, top: float) -> Array:
	var n := outline.size()
	var hull: Array = []
	var lo: Array = []
	var hi: Array = []
	var inner: Array = []
	for i in n:
		var q: Vector2 = outline[i]
		var col := 1.0 + (0.06 if i % 2 == 0 else -0.04)   # columns: every other face stands a little proud
		var w := Vector3(centre.x + q.x * col, 0.0, centre.z + q.y * col)
		var step := _rng.randf_range(-0.05, 0.05)
		lo.append(Vector3(w.x, bottom, w.z))
		hi.append(Vector3(w.x, top - 0.08 + step, w.z))
		inner.append(Vector3(centre.x + q.x * 0.9, top + step * 0.5, centre.z + q.y * 0.9))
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


## {"type":"terrace","at_xz":[x,z],"toward_xz":[x,z],"steps":4,"width":4.5,"depth":6,"rise":0.45,"fall":true,"eggs":3}: stepped basalt ledges climbing
## away from `toward` (the lava below), each step's top a little above the floor under it. With "fall", lava wells up on the top step and pours over
## every lip down to the floor, running on toward `toward`; "eggs" glowing clutches sit on the steps. Solid: one convex body, a slope the player can climb.
func _terrace(p: Dictionary) -> void:
	var base := _spot(p, "at")
	var to := _spot(p, "toward")
	if base.y == -INF:
		return
	var fwd := Vector3(to.x - base.x, 0.0, to.z - base.z).normalized() if to.y != -INF else _fwd
	var side := fwd.cross(Vector3.UP)
	var n := int(p.get("steps", 4))
	var width := float(p.get("width", 4.5))
	var depth := float(p.get("depth", 6.0))
	var rise := float(p.get("rise", 0.45))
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
		var w := width * (1.0 - 0.1 * float(i))
		# the top clears the floor along this step's own strip (the part not covered by the next step)
		var g_hi := -INF
		var g_lo := INF
		var g_sum := 0.0
		var g_n := 0
		var strip0 := f_front - depth / float(n)
		for a in 4:
			for b in 3:
				var q := base + fwd * lerpf(strip0, f_front, float(a) / 3.0) + side * (w * (float(b) / 2.0 - 0.5) * 0.9)
				var g := _drawn_floor(q.x, q.z, base.y + 4.0)
				if g.y != -INF:
					g_hi = maxf(g_hi, g.y)
					g_lo = minf(g_lo, g.y)
					g_sum += g.y
					g_n += 1
					lo_all = minf(lo_all, g.y)
		if g_n == 0:
			g_lo = base.y
			g_sum = base.y
			g_n = 1
		var g_mean := g_sum / float(g_n)
		if i == 0:
			g_ref = g_lo   # the steps rise from the floor at the foot; further back they stand out of the slope
		var top := maxf(maxf(g_ref + rise * float(i + 1), g_mean + 0.2), prev_top + rise * 0.6)
		prev_top = top
		# outline: a rounded box with a ragged front, in the frame (forward, side)
		var outline: Array = []
		var centre_f := (f_front + f_back) * 0.5
		var half_d := (f_front - f_back) * 0.5
		var pts := 14
		for k in pts:
			var a2 := TAU * float(k) / float(pts)
			var cx := cos(a2)
			var cz := sin(a2)
			var sq := Vector2(signf(cx) * pow(absf(cx), 0.45), signf(cz) * pow(absf(cz), 0.45))   # squarish
			var rough := _rng.randf_range(0.9, 1.05)
			var lf := centre_f + sq.x * half_d * rough
			var ls := sq.y * w * 0.5 * rough
			var wv := fwd * lf + side * ls
			outline.append(Vector2(wv.x, wv.z))
		tops.append(top)
		fronts.append(f_front)
		hull.append_array(_basalt_slab(st, outline, Vector3(base.x, 0.0, base.z), 0.0, top))
	if lo_all == INF:
		lo_all = base.y
	# the slabs were built down to y = 0: lift that bottom ring to just below the lowest floor
	st.generate_normals()
	var mesh := st.commit()
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in verts.size():
		if verts[k].y == 0.0:
			verts[k].y = lo_all - 0.5
	arrays[Mesh.ARRAY_VERTEX] = verts
	var fixed := ArrayMesh.new()
	fixed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_basalt_rock(fixed, Transform3D.IDENTITY)
	var shape_pts := PackedVector3Array()
	for v: Vector3 in hull:
		shape_pts.append(Vector3(v.x, lo_all - 0.5 if v.y == 0.0 else v.y, v.z))
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = shape_pts
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	# the lavafall: wells up on the top step, runs to its lip, drops to the next step, ... and on to the floor
	if bool(p.get("fall", true)):
		var lat := side * _rng.randf_range(-0.15, 0.15) * width
		var fw := float(p.get("fall_width", 0.7))
		var path: Array = []
		var top_i := n - 1
		path.append(base + fwd * (fronts[top_i] - depth / float(n) * 0.7) + lat + Vector3(0, tops[top_i] - base.y + 0.03, 0))
		for i in range(n - 1, -1, -1):
			var lip := base + fwd * (float(fronts[i]) + 0.05) + lat
			path.append(Vector3(lip.x, tops[i] + 0.03, lip.z))
			var below := lip + fwd * 0.18
			var land: float = (tops[i - 1] + 0.03) if i > 0 else -INF
			if i == 0:
				var g := _drawn_floor(below.x, below.z, tops[0])
				land = (g.y + 0.06) if g.y != -INF else lo_all + 0.06
			path.append(Vector3(below.x, land, below.z))
			if i == 0:
				_steam(Vector3(below.x, land + 0.1, below.z), 0.7)
				_motes(Vector3(below.x, land + 0.4, below.z), Vector3(0.4, 0.3, 0.4), Color(1.0, 0.5, 0.15), Vector3(0, 0.5, 0), 10, 0.025)
		var fs := SurfaceTool.new()
		fs.begin(Mesh.PRIMITIVE_TRIANGLES)
		var run := 0.0
		for k in path.size() - 1:
			var a3: Vector3 = path[k]
			var b3: Vector3 = path[k + 1]
			var half := side * fw * (0.5 if k % 2 == 0 else 0.42)
			var seg := a3.distance_to(b3)
			_ribbon_quad(fs, a3 + half, a3 - half, b3 + half, b3 - half, run, run + seg)
			run += seg
		var fm := MeshInstance3D.new()
		fm.mesh = fs.commit()
		fm.material_override = _lava_mat(true, 0.9, 0.15)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fm)
		var mid: Vector3 = path[path.size() / 2]
		var lamp := _warm_light(mid + fwd * 0.8 + Vector3(0, 0.6, 0), 2.2, 8.0)
		var flicker := create_tween().set_loops()
		flicker.tween_property(lamp, "light_energy", 2.7, 0.8).set_trans(Tween.TRANS_SINE)
		flicker.tween_property(lamp, "light_energy", 1.8, 1.1).set_trans(Tween.TRANS_SINE)
	# clutches on the steps, away from the fall
	for e in int(p.get("eggs", 0)):
		var i := _rng.randi_range(0, n - 1)
		var f_at := float(fronts[i]) - depth / float(n) * 0.5
		var s_at := (0.3 if e % 2 == 0 else -0.3) * width * (1.0 - 0.1 * i)
		var q := base + fwd * f_at + side * s_at
		_clutch_at(Vector3(q.x, tops[i], q.z), _rng.randi_range(3, 6), false)


## {"type":"vent","at_xz":[x,z],"radius":1.2,"height":0.9}: a little cone of ash and basalt with lava in its crater, steam rising and cracks glowing
## out from its foot. Solid.
func _vent(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	var r := float(p.get("radius", 1.2))
	var h := float(p.get("height", 0.9))
	var sides := 13
	var profile := [[1.0, -0.3], [0.95, 0.0], [0.7, 0.45], [0.45, 0.9], [0.38, 1.0], [0.3, 0.8], [0.22, 0.62]]   # [radius share, height share]
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 1.1
	var rings: Array = []
	for pr: Array in profile:
		var ring: Array = []
		for i in sides:
			var a := TAU * float(i) / float(sides)
			var k := 1.0 + 0.18 * noise.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0 + float(pr[1]) * 3.0)
			ring.append(Vector3(cos(a) * r * float(pr[0]) * k, h * float(pr[1]), sin(a) * r * float(pr[0]) * k))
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
			var out := (-radial + Vector3.UP * 0.3) if inside else radial
			_face(st, rings[j][i], rings[j + 1][i], rings[j + 1][n], out)
			_face(st, rings[j][i], rings[j + 1][n], rings[j][n], out)
	st.generate_normals()
	_basalt_rock(st.commit(), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f))
	# the crater: crusted lava a little below the rim
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lr := r * 0.3
	var ly := f.y + h * 0.7
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		for v in [[Vector3(f.x, ly, f.z), 1.0], [Vector3(f.x + cos(a0) * lr, ly, f.z + sin(a0) * lr), 0.4], [Vector3(f.x + cos(a1) * lr, ly, f.z + sin(a1) * lr), 0.4]]:
			ls.set_color(Color(v[1], 0, 0))
			ls.add_vertex(v[0])
	var lm := MeshInstance3D.new()
	lm.mesh = ls.commit()
	lm.material_override = _lava_mat(false, 0.0, 0.3)
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lm)
	_steam(Vector3(f.x, ly + 0.2, f.z), 1.0 + r * 0.3)
	_motes(Vector3(f.x, ly + 0.8, f.z), Vector3(0.25, 0.6, 0.25), Color(1.0, 0.5, 0.15), Vector3(0, 0.6, 0), 8, 0.025)
	_warm_light(Vector3(f.x, f.y + h + 0.5, f.z), 1.4, 6.0)
	_cracks(f, r * 0.95, int(p.get("cracks", 5)), 0.06)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 0.75
	cyl.height = h + 0.3
	cs.shape = cyl
	cs.position = f + Vector3(0, (h + 0.3) * 0.5 - 0.3, 0)
	body.add_child(cs)
	add_child(body)


## {"type":"clutch","at_xz":[x,z],"count":5}: magma gecko eggs, glowing orange in a hollow of ash and small stones.
func _clutch(p: Dictionary) -> void:
	var f := _spot(p, "at")
	if f.y == -INF:
		return
	_clutch_at(f, int(p.get("count", 5)), true)


var _egg_mat: StandardMaterial3D


func _clutch_at(f: Vector3, count: int, lit: bool) -> void:
	if _egg_mat == null:
		_egg_mat = StandardMaterial3D.new()
		_egg_mat.albedo_color = Color(0.8, 0.32, 0.1)
		_egg_mat.roughness = 0.45
		_egg_mat.emission_enabled = true
		_egg_mat.emission = Color(1.0, 0.38, 0.08)
		_egg_mat.emission_energy_multiplier = 0.55
		_egg_mat.rim_enabled = true
		_egg_mat.rim = 0.6
		var pulse := create_tween().set_loops()
		pulse.tween_property(_egg_mat, "emission_energy_multiplier", 0.8, 1.7).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(_egg_mat, "emission_energy_multiplier", 0.4, 1.9).set_trans(Tween.TRANS_SINE)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 10
	ball.rings = 6
	for e in count:
		var a := TAU * float(e) / float(count) + _rng.randf_range(-0.3, 0.3)
		var d := 0.0 if e == 0 and count > 4 else _rng.randf_range(0.12, 0.3)
		var s := _rng.randf_range(0.1, 0.14)
		var m := MeshInstance3D.new()
		m.mesh = ball
		m.material_override = _egg_mat
		m.scale = Vector3(s, s * 1.25, s)
		m.position = f + Vector3(cos(a) * d, s * 1.0 + (0.08 if d == 0.0 else 0.0), sin(a) * d)
		m.rotation = Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
		add_child(m)
	for i in 6:   # the hollow's rim of small dark stones
		var a2 := TAU * float(i) / 6.0 + _rng.randf_range(-0.2, 0.2)
		_rock(_rock_mesh(0.1, 0.07, 0.1, 0.8, 0.3, 6), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), f + Vector3(cos(a2) * 0.45, -0.04, sin(a2) * 0.45)))
	if lit:
		_warm_light(f + Vector3(0, 0.5, 0), 0.7, 3.0)


# --- silk and crystal ---------------------------------------------------------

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
## "hatch": {"species":"cave_spider","count":3,"tribe":"g1"}: each mound is a clutch that hatches when the player blunders by or the den is roused (world/brood_nest.gd).
func _eggs(p: Dictionary) -> void:
	var radius := float(p.get("radius", 3.0))
	var count := int(p.get("count", 5))
	var hatch: Dictionary = p.get("hatch", {})
	for i in count:
		var a := TAU * i / maxf(count, 1) + _rng.randf_range(-0.25, 0.25)
		var f := _floor([float(p["at"][0]) + cos(a) * radius, float(p["at"][1]) + sin(a) * radius])
		if f.y == -INF:
			continue
		var parts: Array = []
		_blob(Vector3(0.75, 0.2, 0.75), Color(0.3, 0.3, 0.3)).position = f + Vector3(0, 0.02, 0)
		for e in _rng.randi_range(4, 7):
			var off := Vector3(_rng.randf_range(-0.4, 0.4), 0.2, _rng.randf_range(-0.4, 0.4))
			var s := _rng.randf_range(0.13, 0.2)
			var egg := _blob(Vector3(s, s * 1.3, s), Color(0.55, 0.51, 0.41))
			egg.position = f + off
			parts.append(egg)
		if not hatch.is_empty():
			BroodNest.of(region).add_clutch(f, parts, str(hatch["species"]), int(hatch.get("count", 3)), str(hatch.get("tribe", "")))


## {"type":"trip_web","at_xz":[x,z],"y":floor level,"width":5,"height":2.2,"tribe":"g1"}: taut silk across a way into a brood chamber (world/brood_nest.gd). It spans across the
## frame's forward direction (turn swings it); at_xz is a world position, or "at":[f,r] a hall offset.
func _trip_web(p: Dictionary) -> void:
	var f := _drawn_floor(float(p["at_xz"][0]), float(p["at_xz"][1]), float(p.get("y", _centre.y))) if p.has("at_xz") else _floor(p["at"])
	if f.y == -INF:
		return
	var head := _headroom(f, 9.0)
	var half_w := float(p.get("width", 5.0)) * 0.5
	var half_h := minf(float(p.get("height", 2.2)), head - 0.3) * 0.5
	if half_h < 0.6:
		return
	var hub := f + Vector3(0, half_h + 0.1, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spokes := 17
	var rim: Array = []
	for i in spokes:
		var a := TAU * i / spokes + _rng.randf_range(-0.08, 0.08)
		var tip := hub + _right * cos(a) * half_w * _rng.randf_range(0.92, 1.08) + Vector3.UP * sin(a) * half_h * _rng.randf_range(0.92, 1.08)
		rim.append(tip)
		_thread_into(st, hub, tip, 0.022)
	for ring in [0.2, 0.36, 0.52, 0.68, 0.84, 1.0]:
		for i in spokes:
			var a: Vector3 = hub.lerp(rim[i], ring)
			var b: Vector3 = hub.lerp(rim[(i + 1) % spokes], ring)
			_thread_into(st, a, a.lerp(b, 0.5) + Vector3(0, -0.04, 0), 0.014)
			_thread_into(st, a.lerp(b, 0.5) + Vector3(0, -0.04, 0), b, 0.014)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _silk(0.7)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the node pivots at the floor so mending can grow it from there
	var holder := Node3D.new()
	holder.position = f
	m.position = -f
	holder.add_child(m)
	add_child(holder)
	BroodNest.of(region).add_trip(hub, _right, half_w, half_h, holder, str(p.get("tribe", "")))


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
