class_name DwarfMasonry
extends Node3D
## Dwarf stonework built from the stone kit (docs/plans/world/Ruins/suunnitelma_rauniokaupunki.md). A node of this kind is placed and turned
## where a site stands; its builders work in the node's own space. Where the masonry meets the cave it is broken back around the rock,
## measured from the real cave shape. `world/city/dwarf_city.gd` places these.

const HEIGHT := 0.78   # the buildings are drawn tall and pressed down to this share, footprint unchanged
const SLICES := 20
var _noise := FastNoiseLite.new()
var whole := false     # walls that stand against rock on purpose are not broken back
var _mats := {}
var _meshes := {}
const SHADE := Color(0.55, 0.52, 0.48)   # the new pieces are delivered light grey; darkened to the mood of the ruins

const STONE := Color(0.30, 0.29, 0.28)

const TRIM := Color(0.37, 0.35, 0.32)

const FLOOR := Color(0.23, 0.22, 0.215)

const ROCK := Color(0.11, 0.105, 0.115)

const DARK := Color(0.02, 0.02, 0.025)

const CARVED := Color(0.371, 0.351, 0.321)   # trim tone that gets the zigzag band

const KIT := "res://assets/props_meshy/dwarf_%s.glb"

const SHADE_OLD := Color(0.85, 0.82, 0.78)   # the earlier pieces are darker to begin with

## Worn stone drawn in world space: block courses, pitting, cracks, damp streaks, grime and optional zigzag carving.
const SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tone : source_color;
uniform float joints = 1.0;
uniform float carve = 0.0;
varying vec3 wp;
varying vec3 wn;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = abs(wn);
	bool flat_top = n.y > 0.6;
	vec2 uv = flat_top ? wp.xz : (n.x > n.z ? wp.zy : wp.xy);
	vec2 size = flat_top ? vec2(1.7, 1.7) : vec2(1.9, 0.95);
	float row = floor(uv.y / size.y);
	vec2 q = vec2(uv.x / size.x + mod(row, 2.0) * 0.5, uv.y / size.y);
	vec2 cell = floor(q);
	vec2 e = (0.5 - abs(fract(q) - 0.5)) * size;
	float chip = (vn(wp * 4.0) - 0.4) * 0.14;
	float joint = mix(1.0, smoothstep(0.015, 0.075, min(e.x, e.y) - chip), joints);
	float grime = vn(wp * 0.35) * 0.65 + vn(wp * 1.4) * 0.35;
	float pits = smoothstep(0.60, 0.78, vn(wp * 6.0));
	vec3 jag = wp + vec3(vn(wp * 5.0), vn(wp * 5.0 + 3.0), vn(wp * 5.0 + 9.0)) * 0.35;
	float crack = (1.0 - smoothstep(0.003, 0.011, abs(vn(jag * 1.1) - 0.5))) * smoothstep(0.64, 0.76, vn(wp * 0.45 + 7.0));
	float streak = flat_top ? 0.0 : smoothstep(0.55, 0.85, vn(vec3(uv.x * 2.6, uv.y * 0.18, 3.0)));
	float v = h3(vec3(cell, 1.0));
	vec3 col = tone * (0.72 + 0.5 * v) * mix(0.35, 1.0, joint);
	col = mix(col, col * vec3(0.55, 0.60, 0.45), smoothstep(0.52, 0.75, grime));
	col *= (1.0 - 0.35 * pits) * (1.0 - 0.7 * crack) * (1.0 - 0.45 * streak);
	float height = joint * 0.8 - pits * 0.35 - crack * 0.6 + vn(wp * 2.5) * 0.35;
	if (carve > 0.5 && !flat_top) {
		float zig = abs(fract(uv.x / 0.8) - 0.5) * 2.0;
		float band = fract(uv.y / 0.45);
		float groove = 1.0 - smoothstep(0.08, 0.16, abs(band - 0.25 - zig * 0.5));
		col *= 1.0 - 0.55 * groove;
		height -= groove * 0.9;
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.55, streak);
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(height) * r1 + dFdy(height) * r2) * (flat_top ? 0.018 : 0.03));
}
"""

var _shader: Shader

func _mat(tone: Color, joints := true) -> ShaderMaterial:
	var key := str(tone) + str(joints)
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("joints", 1.0 if joints else 0.0)
	m.set_shader_parameter("carve", 1.0 if tone == CARVED else 0.0)
	_mats[key] = m
	return m


func _shaded(source: Material, tint := SHADE_OLD) -> Material:
	var m := source.duplicate() as StandardMaterial3D
	m.albedo_color = tint
	return m


## A kit mesh stretched to `size` (width, height, depth) with its bottom centre on `at`; its front faces local +Z.
func _piece(id: String, part: String, at: Vector3, size: Vector3, yaw := 0.0) -> MeshInstance3D:
	if id.ends_with("floor_tile") or id == "ruined_floor":
		if _into_rock(at + Vector3(0, size.y, 0), true) < 1.15:
			return null
	elif (id == "ruined_wall" or id == "ruined_pillar" or id == "ruined_arch") and _into_rock(at + Vector3(0, size.y * 0.5, 0)) < 1.1:
		return null
	var kit := _kit_mesh(id, part)
	var mi := MeshInstance3D.new()
	mi.mesh = kit[0]
	for i in (kit[1] as Array).size():
		mi.set_surface_override_material(i, kit[1][i])
	var b: AABB = mi.mesh.get_aabb()
	var k := Vector3(size.x / b.size.x, size.y / b.size.y, size.z / b.size.z)
	var turned := Basis(Vector3.UP, yaw) * Basis.from_scale(k)
	mi.transform = Transform3D(turned, at - turned * Vector3(b.get_center().x, b.position.y, b.get_center().z))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the plain boxes behind already cast it
	add_child(mi)
	return mi


## The kit's wall pieces are facings, open behind and on top. Where one stands on its own it gets a core and a capstone.
func _filled(at: Vector3, size: Vector3, yaw: float) -> void:
	_whole_box(at + Vector3(0, size.y * 0.45, 0), Vector3(size.x, size.y * 0.9, size.z * 0.55), STONE.darkened(0.35), false, yaw)
	_whole_box(at + Vector3(0, size.y - 0.07, 0), Vector3(size.x, 0.12, size.z * 1.1), STONE, false, yaw)


## Masonry over one wall face, centred on `at` (floor level on the face): plain courses with a carved band on top.
## `gaps` = [offset along the face, width, height] left bare for doorways.
func _clad(at: Vector3, width: float, height: float, yaw := 0.0, gaps := []) -> void:
	var courses := maxi(roundi(height / 4.0), 1)
	var rise := height / courses
	for r in courses:
		var part := "Band" if r == courses - 1 else "Plain"
		var wide := rise * (0.685 if part == "Band" else 0.93)
		var n := maxi(roundi(width / wide), 1)
		for i in n:
			var x := -width * 0.5 + (i + 0.5) * width / n
			var open := false
			for g in gaps:
				open = open or (absf(x - g[0]) < g[1] * 0.5 + width / n * 0.35 and r * rise < g[2])
			if open:
				continue
			var turn := Basis(Vector3.UP, yaw)
			var foot := at + turn * Vector3(x, r * rise, 0)
			if not _near_rock(foot + Vector3(0, rise * 0.5, 0), Vector3(width / n, rise, width / n) * 0.5):
				_piece("ruined_wall", part, foot, Vector3(width / n + 0.04, rise, 0.5), yaw)
				continue
			_loose_facing(foot, width / n, rise, yaw)


## Facing next to the rock: single stones of the same size as the kit's, each one either standing, loosened or gone.
func _loose_facing(foot: Vector3, width: float, rise: float, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var courses := maxi(roundi(rise / 0.8), 1)
	var high := rise / courses
	for c in courses:
		var n := maxi(roundi(width / 1.2), 1)
		var wide := width / n
		var shift := wide * 0.4 * (c % 2)
		for i in n:
			var at := foot + turn * Vector3(-width * 0.5 + (i + 0.5) * wide + shift - wide * 0.2, c * high + high * 0.5, 0.05)
			var depth := _into_rock(at)
			if depth < 1.08:
				continue
			var shake := _noise.get_noise_3dv(at * 70.0)
			var loose := depth < 1.45
			_whole_box(at + turn * Vector3(0, 0, shake * (0.5 if loose else 0.12)), Vector3(wide - 0.07, high - 0.07, 0.42), STONE.darkened(0.3) if loose else STONE, false, yaw + (shake * 0.3 if loose else 0.0))


## The carved arch around a doorway `w` wide and `h` high to its crown, on the wall face at `at`.
func _surround(at: Vector3, w: float, h: float, yaw := 0.0) -> void:
	_piece("ruined_arch", "", at, Vector3(w * 2.06, h / 0.74, clampf(w * 0.24, 0.85, 1.7)), yaw)


## A collapsed stretch of wall standing on its own.
func _stub(at: Vector3, height: float, yaw: float) -> void:
	if _piece("ruined_wall", "Broken", at, Vector3(height * 1.07, height, height * 0.18), yaw) != null:
		_whole_box(at + Vector3(0, height * 0.22, 0), Vector3(height * 0.8, height * 0.44, height * 0.11), STONE.darkened(0.35), false, yaw)
	_collider(at + Vector3(0, height * 0.4, 0), Vector3(height * 0.85, height * 0.8, height * 0.16), Vector3(0, yaw, 0))


## Fallen stone from the kit: one heap and a few smaller falls around it (walked through).
func _rubble(at: Vector3, spread: float, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var big := count >= 9
	_piece("stone_rubble", "", at - Vector3(0, 0.08, 0), Vector3(spread * 1.5, spread * (0.75 if big else 0.55), spread * 1.2), rng.randf() * TAU)
	for i in (3 if big else 1):
		var side := rng.randf_range(0.5, 1.1) * minf(spread, 1.6) * 0.6
		var off := Vector3(rng.randf_range(-spread, spread) * 1.2, -0.06, rng.randf_range(-spread, spread) * 0.8)
		_piece("stone_rubble", "", at + off, Vector3(side, side * 0.4, side * 0.8), rng.randf() * TAU)


## Nobody lives here: braziers, torch brackets and bowls are all cold. The extra arguments are unused.
func _fire(at: Vector3, _range_m := 11.0, _energy := 2.4) -> void:
	_model("stone_brazier", at, 1.25)


func _box(at: Vector3, size: Vector3, tone := STONE, solid := true, yaw := 0.0) -> void:
	if (tone == STONE or tone == TRIM or tone == CARVED) and _near_rock(at, Vector3.ONE * maxf(size.x, size.z) * 0.5 + Vector3(0, size.y * 0.5 - maxf(size.x, size.z) * 0.5, 0)):
		_broken_box(at, size, tone, solid, yaw)
		return
	_whole_box(at, size, tone, solid, yaw)


## Splits a piece of masonry into blocks and leaves out those the rock has taken.
func _broken_box(at: Vector3, size: Vector3, tone: Color, solid: bool, yaw: float) -> void:
	var over := Vector3(size.x / 1.4, size.y / 0.95, size.z / 1.4)
	var axis := over.max_axis_index()
	if over[axis] > 1.0:
		var share := 0.5 + _noise.get_noise_3dv(at * 40.0) * 0.2
		var first := size
		var second := size
		first[axis] = size[axis] * share
		second[axis] = size[axis] - first[axis]
		var turn := Basis(Vector3.UP, yaw)
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		a[axis] = (first[axis] - size[axis]) * 0.5
		b[axis] = (size[axis] - second[axis]) * 0.5
		_box(at + turn * a, first, tone, solid, yaw)
		_box(at + turn * b, second, tone, solid, yaw)
		return
	var depth := _into_rock(at)
	if depth < 1.0:
		return
	if depth > 1.4:
		_whole_box(at, size, tone, solid, yaw)
		return
	# the broken edge: darker, worked loose
	var shake := Vector3(_noise.get_noise_3dv(at * 90.0), _noise.get_noise_3dv(at * 90.0 + Vector3.ONE * 7.0) * 0.4, _noise.get_noise_3dv(at * 90.0 + Vector3.ONE * 17.0))
	_whole_box(at + shake * 0.35, size * 0.93, tone.darkened(0.35), solid, yaw + shake.x * 0.25)


func _whole_box(at: Vector3, size: Vector3, tone: Color, solid: bool, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(tone, tone != DARK and tone != ROCK)
	mi.position = at
	mi.rotation.y = yaw
	add_child(mi)
	if solid:
		_collider(at, size, Vector3(0, yaw, 0))


func _collider(at: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = at
	body.rotation = rot
	add_child(body)


## Floor slab whose top surface is at `top`.
func _floor(x0: float, x1: float, z0: float, z1: float, top := 0.0, tone := FLOOR, tile := "ruined_floor") -> void:
	_box(Vector3((x0 + x1) * 0.5, top - 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, 1.0, z1 - z0), tone)
	if tone != FLOOR:
		return
	var nx := maxi(roundi((x1 - x0) / 4.2), 1)
	var nz := maxi(roundi((z1 - z0) / 4.2), 1)
	for i in nx:
		for j in nz:
			var spot := Vector3(x0 + (i + 0.5) * (x1 - x0) / nx, top - 0.42 + 0.004 * ((i + j) % 2), z0 + (j + 0.5) * (z1 - z0) / nz)
			_piece(tile, "", spot, Vector3((x1 - x0) / nx, 0.5, (z1 - z0) / nz), PI * ((i * 3 + j) % 2))


## Height of an arch above its springing line at offset dx from the middle of a span `w`.
func _rise(dx: float, w: float, pointed: bool) -> float:
	if pointed:
		return sqrt(maxf(w * w - pow(absf(dx) + w * 0.5, 2.0), 0.0))
	return clampf(w * 0.5 - absf(dx), 0.0, w * 0.3)   # dwarven: 45 degree shoulders and a flat head


## The wall above an arched opening, in the local XY plane of `xf`: from the arch curve up to `top`, `depth` thick.
func _arch(xf: Transform3D, w: float, spring: float, top: float, depth: float, pointed := false, tone := STONE) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var h := depth * 0.5
	for i in SLICES:
		var a := -w * 0.5 + w * i / SLICES
		var b := -w * 0.5 + w * (i + 1) / SLICES
		var ya := spring + _rise(a, w, pointed)
		var yb := spring + _rise(b, w, pointed)
		for z in [h, -h]:
			_quad(st, Vector3(a, ya, z), Vector3(b, yb, z), Vector3(b, top, z), Vector3(a, top, z))
		_quad(st, Vector3(a, ya, -h), Vector3(b, yb, -h), Vector3(b, yb, h), Vector3(a, ya, h))
	_quad(st, Vector3(-w * 0.5, top, -h), Vector3(w * 0.5, top, -h), Vector3(w * 0.5, top, h), Vector3(-w * 0.5, top, h))
	_commit(st, xf, tone)


## Vaulted ceiling over the span `w` (local X), running `length` along local Z, springing at height `spring`.
func _vault(xf: Transform3D, w: float, spring: float, length: float, pointed := false, ribs := 6) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in SLICES:
		var a := -w * 0.5 + w * i / SLICES
		var b := -w * 0.5 + w * (i + 1) / SLICES
		var pa := Vector3(a, spring + _rise(a, w, pointed), -length * 0.5)
		var pb := Vector3(b, spring + _rise(b, w, pointed), -length * 0.5)
		var l := Vector3(0, 0, length)
		_quad(st, pa, pb, pb + l, pa + l)
	_commit(st, xf, STONE)
	for r in ribs + 1:
		var z := -length * 0.5 + length * r / ribs
		var spot := xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
		for i in SLICES:
			var a := -w * 0.5 + w * (i + 0.5) / SLICES
			var da := w / SLICES
			var y0 := spring + _rise(a - da * 0.5, w, pointed)
			var y1 := spring + _rise(a + da * 0.5, w, pointed)
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(Vector2(da, y1 - y0).length() + 0.05, 0.35, 0.5)
			mi.mesh = bm
			mi.material_override = _mat(TRIM)
			mi.transform = spot * Transform3D(Basis(Vector3.BACK, atan2(y1 - y0, da)), Vector3(a, (y0 + y1) * 0.5 - 0.18, 0))
			add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.add_vertex(p)


func _commit(st: SurfaceTool, xf: Transform3D, tone: Color) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(tone)
	mi.transform = xf
	add_child(mi)


## A wall across X (facing +-Z) from x0 to x1 with one arched doorway centred on `door_x`.
func _door_wall_z(z: float, x0: float, x1: float, height: float, door_x: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var left := door_x - w * 0.5
	var right := door_x + w * 0.5
	_box(Vector3((x0 + left) * 0.5, base + height * 0.5, z), Vector3(left - x0, height, depth))
	_box(Vector3((right + x1) * 0.5, base + height * 0.5, z), Vector3(x1 - right, height, depth))
	_arch(Transform3D(Basis.IDENTITY, Vector3(door_x, base, z)), w, spring, height, depth, pointed)
	if pointed:
		for side in [left - 0.35, right + 0.35]:
			_box(Vector3(side, base + spring * 0.5, z), Vector3(0.7, spring, depth + 0.6), TRIM)


## The same across Z (facing +-X).
func _door_wall_x(x: float, z0: float, z1: float, height: float, door_z: float, w: float, spring: float, base := 0.0, depth := 1.4, pointed := false) -> void:
	var near := door_z - w * 0.5
	var far := door_z + w * 0.5
	_box(Vector3(x, base + height * 0.5, (z0 + near) * 0.5), Vector3(depth, height, near - z0))
	_box(Vector3(x, base + height * 0.5, (far + z1) * 0.5), Vector3(depth, height, z1 - far))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, base, door_z)), w, spring, height, depth, pointed)
	if pointed:
		for side in [near - 0.35, far + 0.35]:
			_box(Vector3(x, base + spring * 0.5, side), Vector3(depth + 0.6, spring, 0.7), TRIM)


## Massive square pillar: plinth, carved bands, stepped capital.
func _column(at: Vector3, height: float, radius := 0.6) -> void:
	var w := radius * 1.7
	_box(at + Vector3(0, height * 0.5, 0), Vector3(w, height, w))
	if w >= 0.9:   # the heavy pillars are faced with the same masonry as the walls
		var courses := maxi(roundi(height / 2.6), 1)
		for r in courses:
			for q in 4:
				var yaw := q * PI * 0.5
				_piece("ruined_wall", "Plain", at + Vector3(0, r * height / courses, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, w * 0.5), Vector3(w + 0.1, height / courses, 0.2), yaw)
	_box(at + Vector3(0, 0.35, 0), Vector3(w * 1.55, 0.7, w * 1.55), TRIM)
	_box(at + Vector3(0, height * 0.3, 0), Vector3(w * 1.12, minf(0.9, height * 0.12), w * 1.12), CARVED, false)
	_box(at + Vector3(0, height - 0.85, 0), Vector3(w * 1.2, 0.5, w * 1.2), CARVED, false)
	_box(at + Vector3(0, height - 0.45, 0), Vector3(w * 1.45, 0.35, w * 1.45), TRIM, false)
	_box(at + Vector3(0, height - 0.13, 0), Vector3(w * 1.7, 0.3, w * 1.7), TRIM, false)


## Low stone parapet with a post every few metres.
func _railing(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(roundi(d.length() / 1.3), 1)
	for i in n:
		var foot := from.lerp(to, (i + 0.5) / n)
		var size := Vector3(d.length() / n + 0.03, 0.95, 0.32)
		if _piece("ruined_wall", "Plain", foot, size, yaw) != null:
			_filled(foot, size, yaw)
	var posts := maxi(roundi(d.length() / 3.9), 1)
	for i in posts + 1:
		_piece("ruined_pillar", "", from.lerp(to, float(i) / posts), Vector3(0.55, 1.35, 0.55), yaw)
	_collider((from + to) * 0.5 + Vector3(0, 0.55, 0), Vector3(d.length(), 1.1, 0.3), Vector3(0, yaw, 0))


## A block of masonry standing on `at`: solid core faced with stone courses on all four sides.
func _stone(at: Vector3, size: Vector3, yaw := 0.0, solid := true) -> void:
	_box(at + Vector3(0, size.y * 0.5, 0), size - Vector3(0.1, 0, 0.1), STONE, solid, yaw)
	var turn := Basis(Vector3.UP, yaw)
	for q in 4:
		var face := size.z * 0.5 if q % 2 == 0 else size.x * 0.5
		var wide := size.x if q % 2 == 0 else size.z
		var side := turn * Basis(Vector3.UP, q * PI * 0.5)
		_clad(at + side * Vector3(0, 0, face - 0.1), wide, size.y, yaw + q * PI * 0.5)


## The square pillar from the kit; tall ones are stacked drums so the stones keep their shape.
func _pillar(at: Vector3, height: float, width := 1.1) -> void:
	var drums := maxi(roundi(height / (width * 3.0)), 1)
	for i in drums:
		_piece("ruined_pillar", "", at + Vector3(0, i * height / drums, 0), Vector3(width, height / drums + 0.02, width), PI * 0.5 * (i % 4))
	_collider(at + Vector3(0, height * 0.5, 0), Vector3(width * 0.85, height, width * 0.85))


## Torn dark cloth with a pale stripe, hanging from a rod; `at` is the rod's middle on the wall.
func _banner(at: Vector3, yaw: float, width := 1.6, drop := 4.5) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_box(at, Vector3(width + 0.4, 0.12, 0.2), TRIM, false, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	for strip in 4:
		var h := drop * rng.randf_range(0.72, 1.0)
		var x := -width * 0.5 + (strip + 0.5) * width / 4.0
		for layer in [[h, 0.0, Color(0.17, 0.035, 0.03)], [0.28, drop * 0.2, Color(0.36, 0.27, 0.12)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(width / 4.0, layer[0], 0.05)
			mi.mesh = bm
			var m := StandardMaterial3D.new()
			m.albedo_color = layer[2]
			m.roughness = 1.0
			mi.material_override = m
			mi.position = at + turn * Vector3(x, -layer[1] - layer[0] * 0.5, 0.35 + layer[1] * 0.004)
			mi.rotation.y = yaw
			add_child(mi)


## Wall torch from the kit; `at` is on the wall face, `yaw` points out of the wall.
func _torch(at: Vector3, yaw: float, _range_m := 8.0, _energy := 1.6) -> void:
	var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	_piece("stone_torch_bracket", "", at + out * 0.45, Vector3(0.5, 1.4, 0.6), yaw)


## A guardian that has toppled off its plinth.
func _fallen_statue(at: Vector3, yaw: float, debris := Vector2(2.6, 3.0)) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_piece("stone_pedestal", "", at, Vector3(2.4, 1.6, 2.4), yaw)
	_collider(at + Vector3(0, 0.8, 0), Vector3(2.2, 1.6, 2.2), Vector3(0, yaw, 0))
	var kit := _kit_mesh("guardian_statue")
	var mi := MeshInstance3D.new()
	mi.mesh = kit[0]
	for i in (kit[1] as Array).size():
		mi.set_surface_override_material(i, kit[1][i])
	var b: AABB = mi.mesh.get_aabb()
	var k := 6.5 / b.size.y
	var lying := turn * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(k, k, k))
	mi.set_meta("lying", true)
	mi.transform = Transform3D(lying, at + turn * Vector3(0, b.size.z * k * 0.45, 1.6) - lying * Vector3(b.get_center().x, b.position.y, b.get_center().z))
	add_child(mi)
	_collider(at + turn * Vector3(0, 0.8, 4.8), Vector3(2.8, 1.6, 6.0), Vector3(0, yaw, 0))
	_piece("fallen_ruins", "", at + turn * Vector3(debris.x, 0, debris.y), Vector3(2.4, 1.2, 2.0), yaw + 1.0)


## Arched window slit with a sill, on a wall face.
func _window(at: Vector3, yaw: float, w := 1.2, h := 2.2) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), at)
	_box(xf * Vector3(0, h * 0.5, 0.2), Vector3(w, h, 0.2), DARK, false, yaw)
	_arch(xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.35)), w, h, h + 0.9, 0.3, false, TRIM)
	for x in [-w * 0.5 - 0.2, w * 0.5 + 0.2]:
		_box(xf * Vector3(x, h * 0.5, 0.35), Vector3(0.4, h, 0.35), TRIM, false, yaw)
	_box(xf * Vector3(0, -0.12, 0.4), Vector3(w + 1.0, 0.24, 0.6), TRIM, false, yaw)


func _lower() -> void:
	var squash := Transform3D(Basis.from_scale(Vector3(1, HEIGHT, 1)), Vector3.ZERO)
	for node in get_children():
		if node is StaticBody3D:
			var shape := node.get_child(0) as CollisionShape3D
			var half: Vector3 = (shape.shape as BoxShape3D).size * 0.5
			var xf: Transform3D = squash * (node as StaticBody3D).transform
			var points := PackedVector3Array()
			for i in 8:
				points.append(xf * Vector3(half.x if i & 1 else -half.x, half.y if i & 2 else -half.y, half.z if i & 4 else -half.z))
			var hull := ConvexPolygonShape3D.new()
			hull.points = points
			shape.shape = hull
			(node as StaticBody3D).transform = Transform3D.IDENTITY
		elif node is OmniLight3D or node is SpotLight3D:
			node.position.y *= HEIGHT
		elif node is Node3D and not node is DirectionalLight3D:
			if node.has_meta("floor"):
				node.position.y += float(node.get_meta("floor")) * (HEIGHT - 1.0)
			else:
				node.transform = squash * node.transform


var cave: CaveWorld

## The kit pieces come with 6 000 to 40 000 triangles and hundreds of them stand in view, so their shapes are taken
## from lighter copies (city_lite/make_lite.py) while the materials stay those of the originals.
const LITE := "res://assets/city_lite/dwarf_%s.glb"

static var _lite_meshes := {}

## The light shape of one mesh of a kit file, by node name ("" = the first).
static func _lite(id: String, part: String) -> Mesh:
	var key := id + "/" + part
	if not _lite_meshes.has(key):
		var scene := (load(LITE % id) as PackedScene).instantiate()
		for found in scene.find_children("*", "MeshInstance3D", true, false):
			if part == "" or found.name == part:
				_lite_meshes[key] = (found as MeshInstance3D).mesh
				break
		scene.free()
	return _lite_meshes[key]


## [mesh, tinted materials] of a kit file; `part` picks one mesh by node name. The shape is the light copy, the materials the original's.
func _kit_mesh(id: String, part := "") -> Array:
	var key := id + "/" + part
	if not _meshes.has(key):
		var scene := (load(KIT % id) as PackedScene).instantiate()
		for found in scene.find_children("*", "MeshInstance3D", true, false):
			if part == "" or found.name == part:
				var mesh: Mesh = (found as MeshInstance3D).mesh
				var mats := []
				for i in mesh.get_surface_count():
					mats.append(_shaded(mesh.surface_get_material(i), SHADE if id.begins_with("ruined") or id == "stone_rubble" else SHADE_OLD))
				_meshes[key] = [_lite(id, part), mats]
				break
		scene.free()
	return _meshes[key]


## Open space around a drawn point in metres (negative = inside the rock). Ground level and below is always built on.
func _room_at(p: Vector3) -> float:
	var world: Vector3 = global_transform * (p * Vector3(1.0, HEIGHT, 1.0))
	if world.y < 0.4:
		return 99.0
	return -cave.sdf.air(world)


## Same scale as in the mock-up: below 1 the stone is gone, up to about 1.45 it has come loose.
func _into_rock(p: Vector3, bare := false) -> float:
	if bare or whole:
		return 99.0
	return 1.0 + (_room_at(p) - 0.2) * 0.5 + _noise.get_noise_3dv(p * 14.0) * 0.45


func _near_rock(at: Vector3, half: Vector3) -> bool:
	if whole:
		return false
	if _room_at(at) < 1.4:
		return true
	for i in 8:
		if _room_at(at + half * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)) < 1.4:
			return true
	return false


## The mock-up measured models in world space, which only works at the origin; here the node is moved and turned.
func _model(id: String, at: Vector3, height: float, yaw := 0.0, solid := true) -> void:
	var node := (load(KIT % id) as PackedScene).instantiate() as Node3D
	add_child(node)
	var box := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var full := mesh.mesh
		mesh.mesh = _lite(id, str(mesh.name))
		var b: AABB = (node.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _shaded(full.surface_get_material(mini(i, full.get_surface_count() - 1))))
	var k := height / maxf(box.size.y, 0.01)
	var mid := box.get_center()
	node.scale = Vector3(k, k, k)
	node.rotation.y = yaw
	node.position = at - Basis(Vector3.UP, yaw) * Vector3(mid.x, box.position.y, mid.z) * k
	if height < 3.0:
		node.set_meta("floor", at.y)
	if solid:
		_collider(at + Vector3(0, height * 0.5, 0), Vector3(box.size.x * k * 0.8, height, box.size.z * k * 0.8), Basis(Vector3.UP, yaw).get_euler())


## A bracket is only kept where the wall it carries still stands, so none is left floating.
func _corbels(from: Vector3, to: Vector3, spacing := 2.2) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(int(d.length() / spacing), 1)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		if _room_at(p) < 2.0:
			continue
		_whole_box(p, Vector3(0.45, 0.35, 0.9), TRIM, false, yaw)
		_whole_box(p - Vector3(0, 0.34, 0), Vector3(0.38, 0.34, 0.55), TRIM, false, yaw)


## The gate over the chasm. Local +Z points back the way the player comes; the wall stands at z = 7 and the chasm
## spans z = 14 to 26.
func build_gate() -> void:
	_floor(-3.5, 3.5, 8.0, 32.0, 0.03)
	for x in [-3.3, 3.3]:
		_railing(Vector3(x, 0, 31.0), Vector3(x, 0, 9.0))
	for z in [15.0, 25.0]:
		_box(Vector3(0, -11.0, z), Vector3(5.0, 20.0, 1.6))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -6.0, 20.0)), 8.4, 0.0, 5.0, 5.0)
	_pillar(Vector3(-3.2, 0, 31.4), 4.2, 1.0)
	_pillar(Vector3(3.2, 0, 31.4), 1.9, 1.0)
	_rubble(Vector3(3.9, 0, 30.4), 0.9, 9)
	_fire(Vector3(-2.2, 0, 29.8))
	# the gate: a high tower on one side, a broken stump on the other
	_door_wall_z(7.0, -16, 16, 14.0, 0.0, 7.0, 8.0, 0.0, 2.4)
	_box(Vector3(-5.5, 16.5, 7.0), Vector3(12, 5, 2.4))
	_clad(Vector3(-5.5, 14.0, 8.2), 12.0, 5.0)
	_box(Vector3(-5.5, 19.3, 7.0), Vector3(13, 0.7, 3.4), TRIM, false)
	_corbels(Vector3(-11.0, 18.7, 8.5), Vector3(0.0, 18.7, 8.5), 1.8)
	_stone(Vector3(-11.5, 0, 7.8), Vector3(7.0, 22.0, 5.0))
	_box(Vector3(-11.5, 22.4, 7.8), Vector3(8.2, 0.8, 6.2), TRIM, false)
	_corbels(Vector3(-14.5, 21.7, 10.5), Vector3(-8.5, 21.7, 10.5), 1.4)
	for y in [12.0, 17.0]:
		_window(Vector3(-11.5, y, 10.2), 0.0, 1.0, 2.4)
	_stone(Vector3(10.5, 0, 7.6), Vector3(5.0, 9.5, 4.2))
	_stub(Vector3(11.8, 9.5, 8.6), 4.0, 3.0)
	_rubble(Vector3(9.0, 9.4, 8.0), 1.6, 9)
	_stub(Vector3(5.5, 14.0, 7.0), 3.4, 0.0)
	_clad(Vector3(-2.0, 0, 8.2), 15.0, 13.0, 0.0, [[2.0, 7.0, 11.0]])
	_clad(Vector3(10.0, 0, 8.2), 9.0, 13.0)
	_clad(Vector3(0, 0, 5.8), 32.0, 13.0, PI, [[0.0, 7.0, 11.0]])
	_surround(Vector3(0, 0, 8.2), 7.0, 10.1)
	_surround(Vector3(0, 0, 5.8), 7.0, 10.1, PI)
	_banner(Vector3(-5.0, 17.5, 8.3), 0.0, 2.4, 7.0)
	_torch(Vector3(-5.2, 3.0, 8.6), 0.0)
	_torch(Vector3(5.2, 3.0, 8.6), 0.0)
	_model("guardian_statue", Vector3(-6.8, 0, 10.8), 8.5, 0.0)
	_fallen_statue(Vector3(7.4, 0, 11.2), 1.45, Vector2(-2.2, 1.6))   # along the wall: the chasm is just behind it
	_lower()


## A height given as it should end up; the builders draw taller and _lower() presses the result down.
func _t(h: float) -> float:
	return h / HEIGHT


## A roofed building with masonry inside and out. `doors`: {"w"|"e"|"n"|"s": [offset from the middle of that side, width]}.
func _hall(x0: float, x1: float, z0: float, z1: float, height: float, doors: Dictionary, pointed := false, sealed := false) -> void:
	var h := _t(height)
	var head := _t(minf(height * 0.62, 5.6))
	_floor(x0, x1, z0, z1, 0.03)
	# the cave floor must not show between the flags indoors
	_whole_box(Vector3((x0 + x1) * 0.5, 0.05, (z0 + z1) * 0.5), Vector3(x1 - x0 - 1.0, 0.06, z1 - z0 - 1.0), FLOOR, false, 0.0)
	for side in ["w", "e", "n", "s"]:
		var along_z: bool = side == "w" or side == "e"
		var a := z0 if along_z else x0
		var b := z1 if along_z else x1
		var line: float = {"w": x0, "e": x1, "n": z0, "s": z1}[side]
		var mid := (a + b) * 0.5
		var gaps_out := []
		var gaps_in := []
		whole = sealed   # a sealed hall keeps its walls entire against the rock; only the facing stones give way
		var out_yaw: float = {"s": 0.0, "n": PI, "e": PI * 0.5, "w": -PI * 0.5}[side]
		var flip: float = {"s": 1.0, "n": -1.0, "e": -1.0, "w": 1.0}[side]   # sign of the offset along the outer face
		if doors.has(side):
			var at: float = mid + doors[side][0]
			var w: float = doors[side][1]
			var spring := head - (w * 0.5 if pointed else w * 0.3)
			if along_z:
				_door_wall_x(line, a, b, h, at, w, spring, 0.0, 1.0, pointed)
			else:
				_door_wall_z(line, a, b, h, at, w, spring, 0.0, 1.0, pointed)
			gaps_out = [[(at - mid) * flip, w, head]]
			gaps_in = [[-(at - mid) * flip, w, head]]
			for face in [[0.55, out_yaw], [-0.55, out_yaw + PI]]:
				var o: Vector3 = Basis(Vector3.UP, out_yaw) * Vector3(0, 0, face[0])
				var p := Vector3(line, 0, at) if along_z else Vector3(at, 0, line)
				if not pointed:
					_surround(p + o, w, head, face[1])
		else:
			if along_z:
				_box(Vector3(line, h * 0.5, mid), Vector3(1.0, h, b - a))
			else:
				_box(Vector3(mid, h * 0.5, line), Vector3(b - a, h, 1.0))
		var base := Vector3(line, 0, mid) if along_z else Vector3(mid, 0, line)
		var out := Basis(Vector3.UP, out_yaw) * Vector3(0, 0, 0.5)
		whole = false
		_clad(base + out, b - a, h, out_yaw, gaps_out)
		_clad(base - out, b - a - 1.0, h, out_yaw + PI, gaps_in)
		# cornice and brackets outside
		_box(base + out + Vector3(0, h + 0.25, 0), Vector3(b - a + 1.4, 0.6, 1.0), TRIM, false, out_yaw)
		var run := Basis(Vector3.UP, out_yaw) * Vector3((b - a) * 0.5 - 0.6, 0, 0)
		_corbels(base + out * 1.5 - run + Vector3(0, h - 0.3, 0), base + out * 1.5 + run + Vector3(0, h - 0.3, 0), 2.2)
	whole = sealed
	_box(Vector3((x0 + x1) * 0.5, h + 0.55, (z0 + z1) * 0.5), Vector3(x1 - x0 + 1.0, 0.7, z1 - z0 + 1.0), STONE, false)
	whole = false
	var beams := maxi(int((x1 - x0) / 5.0), 1)
	for i in beams:
		var x := x0 + (i + 0.5) * (x1 - x0) / beams
		_box(Vector3(x, h - 0.15, (z0 + z1) * 0.5), Vector3(0.7, 0.7, z1 - z0 - 1.0), TRIM, false)


func build_courtyard() -> void:
	# a dry basin off the middle
	_piece("stone_bowl", "", Vector3(0, 0, 6.0), Vector3(6.0, _t(1.5), 6.0))
	_collider(Vector3(0, _t(0.75), 6.0), Vector3(4.4, _t(1.5), 4.4))
	_pillar(Vector3(0, 0.4, 6.0), _t(3.6), 1.1)
	for p in [[-15, -9, 6.0], [-13, 11, 4.5], [4, -13, 6.0], [9, 13, 6.0]]:
		_pillar(Vector3(p[0], 0, p[1]), _t(p[2]), 1.5)
	for p in [[-12, -2, 2.0], [11, -11, 3.5], [-3, 15, 1.4]]:
		_model("broken_stone_pillar", Vector3(p[0], 0, p[1]), _t(maxf(p[2], 1.8)), p[0] * 0.4)
	# what is left of the side buildings
	_stone(Vector3(-10.0, 0, 17.0), Vector3(1.8, _t(4.0), 6.0))
	_stub(Vector3(-14.5, 0, 19.0), _t(3.2), 0.0)
	_stub(Vector3(-10.0, _t(4.0), 15.5), 2.6, PI * 0.5)
	_stone(Vector3(3.0, 0, -18.0), Vector3(9.0, _t(5.0), 1.8))
	_stub(Vector3(-3.0, 0, -18.0), _t(3.0), 0.0)
	_window(Vector3(1.0, _t(2.2), -17.0), 0.0)
	_window(Vector3(5.0, _t(2.2), -17.0), 0.0)
	_banner(Vector3(3.0, _t(4.8), -17.0), 0.0, 1.6, 3.6)
	# three guardians on plinths, one of them down
	for z in [-3.5, 12.0]:
		var x: float = 16.0 + absf(z - 5.5) * 0.25
		_piece("stone_pedestal", "", Vector3(x, 0, z), Vector3(2.2, _t(1.2), 2.2))
		_collider(Vector3(x, _t(0.6), z), Vector3(2.0, _t(1.2), 2.0))
		_model("guardian_statue", Vector3(x, _t(1.2), z), _t(3.6), -PI * 0.5)
	_fallen_statue(Vector3(16.0, 0, 5.5), -PI * 0.5)
	_rubble(Vector3(-9.0, 0, 13.0), 1.6, 9)
	_rubble(Vector3(8.0, 0, -15.0), 1.2, 7)
	_lower()


func build_throne_hall() -> void:
	_hall(43.0, 69.0, -11.0, 11.0, 11.0, {"w": [0.0, 7.0], "e": [0.0, 3.5], "n": [-6.0, 3.0], "s": [6.0, 3.0]})
	for x in [49.0, 56.0, 63.0]:
		for z in [-6.0, 6.0]:
			_column(Vector3(x, 0, z), _t(11.0), 0.85)
	_floor(63.5, 68.5, -9.0, -2.5, _t(0.4), TRIM)
	_floor(64.5, 68.5, -8.0, -3.5, _t(0.8), TRIM)
	for x in [47.0, 54.0, 61.0]:
		_banner(Vector3(x, _t(9.0), -10.4), 0.0, 1.8, 5.5)
		_torch(Vector3(x + 3.0, _t(2.6), -10.4), 0.0)
	_model("guardian_statue", Vector3(46.0, 0, -8.6), _t(5.5), 0.0)
	_model("guardian_statue", Vector3(46.0, 0, 8.6), _t(5.5), PI)
	_rubble(Vector3(52.0, 0, 7.8), 1.0, 7)
	_lower()


func _throne(at: Vector3) -> void:
	_piece("stone_altar", "", at, Vector3(2.8, 1.3, 1.9))
	_collider(at + Vector3(0, 0.65, 0), Vector3(2.8, 1.3, 1.9))
	_piece("stone_wall", "", at + Vector3(0, 0, -0.85), Vector3(3.2, 6.2, 0.6))
	_piece("stone_wall", "", at + Vector3(0, 6.1, -0.85), Vector3(2.0, 1.6, 0.55))
	for x in [-1.9, 1.9]:
		_piece("ruined_pillar", "", at + Vector3(x, 0, 0.1), Vector3(0.9, 2.3, 1.7))
		_piece("ruined_pillar", "", at + Vector3(x, 0, -0.85), Vector3(0.75, 7.0, 0.75))
		_piece("stone_bowl", "", at + Vector3(x, 7.0, -0.85), Vector3(0.9, 0.55, 0.9))


## The seat itself, built along its own axis so that it can face down the hall.
func build_throne() -> void:
	_throne(Vector3(0, _t(0.8), 0))
	_lower()


## The building in front of the vault: its east side opens onto the vault's own front (world/ruin_vault.gd), set against solid rock.
func build_treasure_room() -> void:
	whole = true
	_hall(87.0, 100.0, -6.0, 6.0, 6.0, {"w": [0.0, 3.0], "n": [0.5, 3.0], "e": [0.0, 8.0]})
	_whole_box(Vector3(100.0, _t(3.3), 0.0), Vector3(1.0, _t(1.4), 8.2), STONE, false, 0.0)   # over the vault's front
	_model("stone_pedestal", Vector3(93.0, 0, 4.4), 1.4)
	_model("stone_jar", Vector3(88.4, 0, 4.6), 1.5)
	_model("stone_urn", Vector3(98.6, 0, -5.0), 1.4)
	_torch(Vector3(99.4, _t(2.4), -4.8), -PI * 0.5)
	_lower()


## The one building in the pointed style.
func build_sanctuary() -> void:
	_hall(-11.0, 11.0, -61.0, -43.0, 12.0, {"s": [0.0, 5.0], "w": [0.0, 3.0], "e": [0.0, 3.0]}, true)
	_vault(Transform3D(Basis.IDENTITY, Vector3(0, 0, -52.0)), 20.8, _t(12.0) - 6.4, 17.0, true, 4)
	# one spire, seen from far off
	_stone(Vector3(-11.0, 0, -43.0), Vector3(4.0, _t(17.0), 4.0))
	_box(Vector3(-11.0, _t(17.0) + 0.4, -43.0), Vector3(5.2, 0.8, 5.2), TRIM, false)
	for y in [8.0, 14.0]:
		_window(Vector3(-11.0, y, -41.0), 0.0, 1.2, 2.6)
	for x in [-5.5, 5.5]:
		for z in [-48.0, -54.0]:
			_pillar(Vector3(x, 0, z), _t(8.0), 1.1)
	_floor(-2.5, 2.5, -59.5, -56.5, _t(0.5), TRIM)
	_piece("stone_altar", "", Vector3(0, _t(0.5), -58.0), Vector3(2.6, 1.4, 1.6))
	_collider(Vector3(0, _t(0.5) + 0.7, -58.0), Vector3(2.6, 1.4, 1.6))
	for x in [-6.5, 6.5]:
		_piece("stone_sarcophagus", "", Vector3(x, 0, -58.8), Vector3(3.0, 1.8, 1.6))
		_collider(Vector3(x, 0.9, -58.8), Vector3(3.0, 1.8, 1.6))
		_torch(Vector3(x, _t(2.6), -60.4), 0.0)
	_model("guardian_statue", Vector3(-3.6, 0, -41.4), _t(4.6), 0.0)
	_model("guardian_statue", Vector3(3.6, 0, -41.4), _t(4.6), 0.0)
	_lower()


## An eight-sided tower in diminishing stages, each with its own cornice. `heights` and `radii` run from the ground up.
func _tower(x: float, z: float, heights: Array, radii: Array, windows := true) -> void:
	var y := 0.0
	for stage in heights.size():
		var r: float = radii[stage]
		var h: float = _t(heights[stage])
		var face := 2.0 * r * tan(PI / 8.0)
		for i in 8:
			var yaw := i * PI * 0.25
			var turn := Basis(Vector3.UP, yaw)
			var mid := Vector3(x, y, z) + turn * Vector3(0, 0, r - 0.4)
			_box(mid + Vector3(0, h * 0.5, 0), Vector3(face + 0.1, h, 0.8), STONE, stage == 0, yaw)
			_clad(Vector3(x, y, z) + turn * Vector3(0, 0, r + 0.02), face, h, yaw)
			_box(Vector3(x, y + h, z) + turn * Vector3(0, 0, r), Vector3(face + 0.45, 0.45, 0.7), TRIM, false, yaw)
			if windows and stage > 0 and i % 2 == 0:
				_window(Vector3(x, y + h * 0.3, z) + turn * Vector3(0, 0, r - 0.05), yaw, 0.6, 1.5)
		_whole_box(Vector3(x, y + h - 0.2, z), Vector3(r * 1.7, 0.3, r * 1.7), STONE, false, PI * 0.25)
		y += h


## A buttress stepping back as it climbs; `at` is its foot on the wall face, `yaw` points out of the wall.
func _buttress(at: Vector3, yaw: float, height: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var tiers := [[0.0, 0.45, 1.5, 1.5], [0.45, 0.75, 1.2, 1.0], [0.75, 1.0, 0.95, 0.55]]   # [from, to (share of height), width, depth]
	for t in tiers:
		var h: float = (t[1] - t[0]) * _t(height)
		var foot := at + Vector3(0, t[0] * _t(height), 0) + turn * Vector3(0, 0, t[3] * 0.5)
		_box(foot + Vector3(0, h * 0.5, 0), Vector3(t[2], h, t[3]), STONE, t[0] == 0.0, yaw)
		_clad(foot + turn * Vector3(0, 0, t[3] * 0.5), t[2], h, yaw)
		_box(foot + Vector3(0, h, 0), Vector3(t[2] + 0.3, 0.3, t[3] + 0.25), TRIM, false, yaw)


## The workshop's front: an arcade of heavy piers, a gallery over it, and a stepped crown above the way in.
func _forge_front() -> void:
	var piers := [-11.6, -7.0, -2.2, 6.2, 10.6]
	var face := 39.6
	for x in piers:
		_column(Vector3(x, 0, face), _t(4.6), 0.62)
	for i in piers.size() - 1:
		var a: float = piers[i]
		var b: float = piers[i + 1]
		var span := b - a - 1.05
		_arch(Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, 0, face)), span, _t(4.6) - minf(span * 0.3, 1.9), _t(4.6), 1.1)
		_box(Vector3((a + b) * 0.5, _t(4.6) + 0.15, face - 0.5), Vector3(b - a, 0.45, 0.5), CARVED, false)
	# the gallery floor and its parapet
	_whole_box(Vector3(-0.5, _t(4.6) + 0.35, 41.0), Vector3(23.6, 0.45, 4.0), STONE, false, 0.0)
	_railing(Vector3(-12.2, _t(4.6) + 0.55, 39.2), Vector3(11.2, _t(4.6) + 0.55, 39.2))
	_corbels(Vector3(-11.6, _t(4.6) - 0.2, 38.9), Vector3(10.6, _t(4.6) - 0.2, 38.9), 2.3)
	# upper storey set back behind the gallery: deep windows between pilasters
	for x in [-10.5, -6.0, -1.5, 7.5]:
		_window(Vector3(x, _t(5.6), 42.45), PI, 1.1, 1.5)
		_pillar(Vector3(x + 2.1, _t(4.6) + 0.55, 42.2), _t(2.5), 0.55)
	# the stepped crown, centred on the way in, climbing above the roof line
	var y := _t(7.5) + 0.9
	for step in [[9.0, 1.2], [6.4, 1.1], [3.8, 1.0], [1.6, 1.2]]:
		_whole_box(Vector3(2.0, y + step[1] * 0.5, 43.0), Vector3(step[0], step[1], 1.3), STONE, false, 0.0)
		_clad(Vector3(2.0, y, 42.35), step[0], step[1], PI)
		_whole_box(Vector3(2.0, y + step[1], 43.0), Vector3(step[0] + 0.7, 0.28, 1.8), TRIM, false, 0.0)
		y += step[1] + 0.12
	_model("guardian_statue", Vector3(2.0, _t(4.6) + 0.58, 40.4), _t(2.6), PI, false)


func build_workshop() -> void:
	_hall(-14.0, 12.0, 43.0, 60.0, 7.5, {"n": [3.0, 6.0], "w": [0.0, 3.0], "e": [0.0, 3.0]}, false, true)
	_forge_front()
	# the great chimney climbs into the cave roof; a lower turret holds the other front corner
	whole = true
	_tower(12.6, 58.6, [7.5, 4.5, 4.5], [2.9, 2.3, 1.8])
	whole = false
	_tower(-14.4, 42.6, [6.0, 3.4], [2.3, 1.7])
	_stub(Vector3(-14.4, _t(9.4), 42.6), 2.2, 0.8)
	for z in [46.0, 56.0]:
		_buttress(Vector3(12.5, 0, z), PI * 0.5, 6.4)
	for z in [47.4, 55.0]:
		_buttress(Vector3(-14.5, 0, z), -PI * 0.5, 5.6)
	for x in [-9.0, -2.0, 5.0]:
		_buttress(Vector3(x, 0, 60.5), 0.0, 6.8)
	# the forge and its chimney
	_piece("stone_fire_pit", "", Vector3(6.5, 0, 54.5), Vector3(4.6, _t(1.3), 4.6))
	_collider(Vector3(6.5, _t(0.65), 54.5), Vector3(4.0, _t(1.3), 4.0))
	_stone(Vector3(6.5, _t(4.6), 54.5), Vector3(3.0, _t(2.9), 3.0), 0.0, false)
	_model("stone_workbench_anvil", Vector3(1.0, 0, 56.5), 1.6, 0.3)
	_model("stone_workbench_anvil", Vector3(-8.0, 0, 45.8), 1.6, 2.9)
	# half-made figures on their stands
	for x in [-11.0, -7.0, -3.0]:
		_piece("stone_pedestal", "", Vector3(x, 0, 56.8), Vector3(2.4, _t(0.5), 2.4))
		_collider(Vector3(x, _t(0.25), 56.8), Vector3(2.2, _t(0.5), 2.2))
	_model("guardian_statue", Vector3(-7.0, _t(0.5), 56.8), _t(3.0), PI)
	_stone(Vector3(-11.0, _t(0.5), 56.8), Vector3(1.4, _t(1.1), 1.2), 0.2)
	_stone(Vector3(-3.0, _t(0.5), 56.8), Vector3(1.5, _t(1.9), 1.3), -0.15)
	for p in [Vector3(10.6, 0, 45.0), Vector3(10.6, 0, 46.6), Vector3(9.2, 0, 44.6)]:
		_model("stone_barrel", p, 1.3, p.x)
	_torch(Vector3(-1.0, _t(2.6), 59.4), PI)
	_rubble(Vector3(-12.0, 0, 45.6), 1.0, 7)
	_lower()


## A bridge `length` long, running along local Z with its middle at the origin.
func build_bridge(length: float) -> void:
	_floor(-2.1, 2.1, -length * 0.5, length * 0.5, 0.05)
	for x in [-1.9, 1.9]:
		_railing(Vector3(x, 0, -length * 0.5 + 0.6), Vector3(x, 0, length * 0.5 - 0.6))
	_box(Vector3(0, -3.4, 0), Vector3(3.4, 5.4, 1.6))
	for z in [-3.0, 3.0]:
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -4.0, z)), 4.4, 1.2, 3.4, 4.0)


## A carved panel in a stone frame, `width` along local X, facing local +Z.
func build_panel(width: float) -> void:
	_whole_box(Vector3(0, 2.1, 0), Vector3(width, 2.8, 0.35), CARVED, true, 0.0)
	for x in [-width * 0.5 - 0.3, width * 0.5 + 0.3]:
		_piece("ruined_pillar", "", Vector3(x, 0, 0), Vector3(0.7, 3.9, 0.7))
	_whole_box(Vector3(0, 3.9, 0), Vector3(width + 1.4, 0.5, 0.8), TRIM, false, 0.0)
	_whole_box(Vector3(0, 0.35, 0), Vector3(width + 0.4, 0.7, 0.7), TRIM, false, 0.0)


## One paving stone lying flat on the ground at height `at.y`. It has no collision, so it must not stand above the cave floor.
func pave(at: Vector3, size: Vector2, yaw: float) -> void:
	var mi := _piece("ruined_floor", "", at - Vector3(0, 0.22, 0), Vector3(size.x, 0.25, size.y), yaw)
	if mi != null:
		mi.set_meta("paving", true)


## A low kerb or a loose block of dressed stone.
func block(at: Vector3, size: Vector3, yaw: float) -> void:
	if _piece("ruined_wall", "Plain", at, size, yaw) != null:
		_filled(at, size, yaw)


## A support over a passage: two pillars and a lintel across local X; a broken one has lost a side and the lintel.
func build_support(half: float, broken: bool) -> void:
	_pillar(Vector3(-half, 0, 0), 4.4, 1.0)
	_pillar(Vector3(half, 0, 0), 1.8 if broken else 4.4, 1.0)
	if broken:
		_whole_box(Vector3(half - 0.5, 0.35, 2.0), Vector3(4.2, 0.7, 0.9), TRIM, true, 0.35)
	else:
		_whole_box(Vector3(0, 4.75, 0), Vector3(half * 2.0 + 1.4, 0.8, 1.1), TRIM, false, 0.0)
		_whole_box(Vector3(0, 4.2, 0), Vector3(half * 2.0 - 0.8, 0.35, 0.9), CARVED, false, 0.0)


func heap(at: Vector3, size: float, yaw: float) -> void:
	_piece("stone_rubble", "", at, Vector3(size, size * 0.45, size * 0.8), yaw)



func _init() -> void:
	_noise.seed = 11
	_noise.frequency = 0.04
