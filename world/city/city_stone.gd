class_name CityStone
## The stone of the dwarf city: hand-cut block shapes (no two edges alike) and the two surfaces, one for those blocks and one for the
## carved models, which keep their own textures. Both weather the same way: moss near the floor, grit on ledges, grime and damp.

const VARIANTS := 7
const BASE := Color(0.37, 0.325, 0.28)   # the warm grey of the carved models

const NOISE := """
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 weathered(vec3 col, vec3 p, vec3 n) {
	col *= 0.80 + 0.40 * vn(p * 0.45);
	float low = smoothstep(1.9, 0.0, p.y + (vn(p * 1.9) - 0.5) * 1.8);
	col *= 1.0 - 0.30 * low;
	float moss = smoothstep(0.55, 0.72, vn(p * 0.9) * 0.65 + vn(p * 6.0) * 0.35) * max(low, 0.5 * smoothstep(0.62, 0.8, vn(p * 0.37 + 4.0)));
	col = mix(col, vec3(0.120, 0.135, 0.080) * (0.6 + vn(p * 14.0)), moss * 0.7);
	if (n.y > 0.65) {
		col = mix(col, vec3(0.30, 0.255, 0.20), 0.40 * smoothstep(0.35, 0.7, vn(p * 1.4 + 11.0)));
	} else {
		col *= 1.0 - 0.35 * smoothstep(0.58, 0.85, vn(vec3((p.x + p.z) * 2.2, p.y * 0.17, 3.0)));
	}
	return col;
}
"""

const BLOCK := """
shader_type spatial;
uniform vec3 tone : source_color;
uniform float carve = 0.0;
varying vec3 wp;
varying vec3 wn;
varying float edge;
//NOISE
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	edge = UV2.x;
}
void fragment() {
	// the same surface as the carved kit pieces: broad soft mottling, pale veins, worn bright arrises; no spots or hairline cracks,
	// which shimmered into dotted lines at a distance and made these stones read as a different material (F8 11.12.2026)
	// brought down to the kit pieces' value: their texture is darker and more contrasted than a flat tone (F8 11.12.: the stones read
	// as two materials side by side)
	vec3 col = tone * COLOR.rgb * 0.74;
	float grain = vn(wp * 7.0);
	float facet = vn(wp * 1.6);
	col *= 0.62 + 0.62 * facet;
	col *= 0.90 + 0.20 * grain;
	vec3 jag = wp + vec3(vn(wp * 2.0), vn(wp * 2.0 + 3.0), vn(wp * 2.0 + 9.0)) * 0.5;
	float vd = abs(vn(jag * 0.9) - 0.5);
	float vein = (1.0 - smoothstep(0.0, 0.025 + fwidth(vd) * 1.5, vd)) * smoothstep(0.5, 0.7, vn(wp * 0.6 + 7.0));
	col = mix(col, col * 1.2 + vec3(0.015), 0.35 * vein);
	col *= 1.0 + 0.22 * smoothstep(0.35, 0.95, edge);   // worn arrises catch the light
	float height = facet * 0.7 + vein * 0.25 + grain * 0.1;
	if ((carve > 0.5 || COLOR.a < 0.5) && abs(wn.y) < 0.6) {
		// interlaced diamonds, as on the carved models
		vec2 uv = vec2(abs(wn.x) > abs(wn.z) ? wp.z : wp.x, wp.y);
		vec2 c = fract(vec2(uv.x / 0.62, uv.y / 0.50)) - 0.5;
		float d = abs(abs(c.x) + abs(c.y) - 0.42);
		float groove = max(1.0 - smoothstep(0.035, 0.085, d), 1.0 - smoothstep(0.03, 0.07, abs(abs(c.x) + abs(c.y) - 0.16)));
		col *= 1.0 - 0.50 * groove;
		height -= groove * 0.8;
	}
	ALBEDO = weathered(col, wp, wn);
	ROUGHNESS = 0.93;
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL); vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(height) * r1 + dFdy(height) * r2) * 0.028);
}
"""

## `lo`/`hi` cut the model at a jagged line (in its own height), for pieces broken off a statue or never finished.
const MODEL := """
shader_type spatial;
//CULL
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color;
uniform float lo = -1000.0;
uniform float hi = 1000.0;
uniform float rough_edge = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
//NOISE
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float jag = (vn(lp * 9.0 / max(rough_edge, 0.01)) - 0.5) * rough_edge;
	if (lp.y + jag < lo || lp.y + jag > hi) {
		discard;
	}
	vec3 col = texture(tex, UV).rgb * tint * 1.25;
	col = weathered(col, wp, wn);
	if (!FRONT_FACING) {
		col *= 0.12;
	}
	ALBEDO = col;
	NORMAL_MAP = texture(nrm, UV).rgb;
	ROUGHNESS = 0.93;
}
"""

static var _blocks: Array[ArrayMesh] = []
static var _shaders := {}
static var _mats := {}


## Hand-cut block `i` filling a unit cube: rounded, chipped, every one different.
static func block(i: int, flag := false) -> ArrayMesh:
	if _blocks.is_empty():
		for v in VARIANTS * 2:
			_blocks.append(_cut(v, v >= VARIANTS))
	return _blocks[posmod(i, VARIANTS) + (VARIANTS if flag else 0)]


## `flag`: a floor stone, ragged in outline but dead level on top (a thin stone with an uneven face shades like a harlequin).
static func _cut(seed_value: int, flag := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + seed_value
	var marks := [-0.5, -0.4, 0.4, 0.5]
	var moved := {}
	var corner_cut := Vector3(1 if rng.randf() < 0.5 else -1, 1 if rng.randf() < 0.5 else -1, 1 if rng.randf() < 0.5 else -1) * 0.5
	var vertex := func(p: Vector3) -> Array:
		var key := Vector3i((p * 100.0).round())
		if not moved.has(key):
			var inner := p.clamp(Vector3.ONE * -0.42, Vector3.ONE * 0.42)
			var out := p - inner
			var q := inner + out.normalized() * 0.085 if out.length() > 0.001 else p
			q += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1) * (0.0 if flag else 1.0), rng.randf_range(-1, 1)) * 0.028
			var near := maxf(0.0, 1.0 - p.distance_to(corner_cut) / 0.55)   # one corner knocked off
			q = q.lerp(Vector3(0, q.y if flag else 0.0, 0), near * 0.22)
			var extreme := 0
			for a in 3:
				if absf(p[a]) > 0.45:
					extreme += 1
			moved[key] = [q, 1.0 if extreme >= 2 else 0.0]
		return moved[key]
	# a chamfered box: one face per side, one bevel per edge, one small facet per corner (44 triangles; the city lays tens of thousands)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var inner := float(marks[2])
	# the point of face (axis, side) nearest the corner/edge given by the signs of the other two axes
	var face_pt := func(axis: int, side: float, s1: float, s2: float) -> Vector3:
		var p := Vector3.ZERO
		p[axis] = side * 0.5
		p[(axis + 1) % 3] = s1 * inner
		p[(axis + 2) % 3] = s2 * inner
		return p
	var tri := func(a: Vector3, b: Vector3, c: Vector3, arris: float) -> void:
		var pa: Vector3 = vertex.call(a)[0]
		var pb: Vector3 = vertex.call(b)[0]
		var pc: Vector3 = vertex.call(c)[0]
		if (pb - pa).cross(pc - pa).dot(pa + pb + pc) > 0.0:   # front faces wind clockwise seen from outside (the block is convex around its middle)
			var t := pb
			pb = pc
			pc = t
		for q in [pa, pb, pc]:
			st.set_uv2(Vector2(arris, 0))
			st.add_vertex(q)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, arris: float) -> void:
		tri.call(a, b, c, arris)
		tri.call(a, c, d, arris)
	var signs := [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]
	for axis in 3:
		for side in [-1.0, 1.0]:
			var c: Array = []
			for s in signs:
				c.append(face_pt.call(axis, side, s[0], s[1]))
			quad.call(c[0], c[1], c[2], c[3], 0.0)
	# edges: faces a and b meet along axis e
	for e in 3:
		var a := (e + 1) % 3
		var b := (e + 2) % 3
		for sa in [-1.0, 1.0]:
			for sb in [-1.0, 1.0]:
				var pts: Array = []
				for se in [-1.0, 1.0]:
					var on_a := Vector3.ZERO
					on_a[a] = sa * 0.5
					on_a[b] = sb * inner
					on_a[e] = se * inner
					var on_b := Vector3.ZERO
					on_b[b] = sb * 0.5
					on_b[a] = sa * inner
					on_b[e] = se * inner
					pts.append(on_a)
					pts.append(on_b)
				quad.call(pts[0], pts[1], pts[3], pts[2], 1.0)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				tri.call(Vector3(sx * 0.5, sy * inner, sz * inner), Vector3(sx * inner, sy * 0.5, sz * inner), Vector3(sx * inner, sy * inner, sz * 0.5), 1.0)
	st.generate_normals()
	return st.commit()


static func _shader(key: String, code: String) -> Shader:
	if not _shaders.has(key):
		var s := Shader.new()
		s.code = code.replace("//NOISE", NOISE)
		_shaders[key] = s
	return _shaders[key]


static func block_material(tone: Color, carve := false) -> ShaderMaterial:
	var key := "b%s%s" % [tone, carve]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("block", BLOCK)
		m.set_shader_parameter("tone", tone)
		m.set_shader_parameter("carve", 1.0 if carve else 0.0)
		_mats[key] = m
	return _mats[key]


## The model's own textures, tinted into the city's one stone colour.
static func model_material(source: Material, tint: Color) -> Material:
	var std := source as StandardMaterial3D
	if std == null or std.albedo_texture == null:
		return source
	var key := "m%s%s" % [std.albedo_texture.get_rid(), tint]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader("model", MODEL.replace("//CULL", ""))
		m.set_shader_parameter("tex", std.albedo_texture)
		if std.normal_texture != null:
			m.set_shader_parameter("nrm", std.normal_texture)
		m.set_shader_parameter("tint", tint)
		_mats[key] = m
	return _mats[key]


## The same surface cut off below `lo` and above `hi` (mesh units).
static func cut_material(source: Material, tint: Color, lo: float, hi: float, rough_edge: float) -> ShaderMaterial:
	var base := model_material(source, tint) as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = _shader("cut", MODEL.replace("//CULL", "render_mode cull_disabled;"))
	for p in ["tex", "nrm", "tint"]:
		m.set_shader_parameter(p, base.get_shader_parameter(p))
	m.set_shader_parameter("lo", lo)
	m.set_shader_parameter("hi", hi)
	m.set_shader_parameter("rough_edge", rough_edge)
	return m
