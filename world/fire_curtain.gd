class_name FireCurtain
extends Node3D
## A standing wall of fire along a line on the floor: one continuous sheet that roils upward, with a bed of coals at
## its foot. Only the look; the burning is done by the GroundPatches under it.

const HEIGHT := 2.3
const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float run = 4.0;    // length of the wall in metres
uniform float grow = 0.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x + seed;
	float h = UV.y;
	float roil = noise(vec2(x * 1.6, h * 2.2 - TIME * 2.4)) * 0.65 + noise(vec2(x * 4.2, h * 4.5 - TIME * 4.3)) * 0.35;
	float crest = (0.55 + 0.5 * noise(vec2(x * 2.1, TIME * 1.7))) * grow;   // an uneven, moving top
	float body = smoothstep(0.0, 0.5, crest - h + (roil - 0.5) * 0.75);
	float heat = clamp(body * (0.75 - h * 0.55) + (roil - 0.5) * 1.3, 0.0, 1.0);   // dark veins rise through it
	vec3 col = mix(vec3(0.16, 0.005, 0.0), vec3(0.62, 0.1, 0.0), smoothstep(0.05, 0.55, heat));
	col = mix(col, vec3(0.95, 0.38, 0.04), smoothstep(0.6, 0.95, heat));
	float ends = smoothstep(0.0, 0.35, UV.x) * smoothstep(0.0, 0.35, run - UV.x);
	ALBEDO = col;
	ALPHA = clamp(body * (0.25 + roil * 0.75) * ends * fade, 0.0, 0.88);
}
"""

static var _shader: Shader
var hold := 6.0
var _t := 0.0
var _mats: Array[ShaderMaterial] = []
var _lights: Array[OmniLight3D] = []


## `points` are floor positions along the line, in world space.
static func raise(parent: Node, points: PackedVector3Array, p_hold: float) -> FireCurtain:
	var c := FireCurtain.new()
	c.hold = p_hold
	c.top_level = true
	parent.add_child(c)
	c.global_transform = Transform3D(Basis.IDENTITY, points[0])
	c._build(points)
	return c


func _build(points: PackedVector3Array) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var origin := points[0]
	var side := points[points.size() - 1] - origin
	var across := Vector3(-side.z, 0, side.x).normalized()
	var run := 0.0
	for i in points.size() - 1:
		run += Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).length()
	for layer in 3:   # three sheets a little apart give the wall depth
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var along := 0.0
		var shift := across * 0.16 * (layer - 1) - origin
		var tall := HEIGHT * (1.0 if layer == 1 else 0.72)
		for i in points.size() - 1:
			var a := points[i] + shift
			var b := points[i + 1] + shift
			var step := Vector2(b.x - a.x, b.z - a.z).length()
			var quad := [[a, along, 0.0], [b, along + step, 0.0], [b, along + step, 1.0], [a, along, 0.0], [b, along + step, 1.0], [a, along, 1.0]]
			for v in quad:
				st.set_uv(Vector2(float(v[1]), float(v[2])))
				st.add_vertex((v[0] as Vector3) + Vector3(0, float(v[2]) * tall - 0.05, 0))
			along += step
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("run", run)
		mat.set_shader_parameter("seed", layer * 17.3 + randf() * 40.0)
		_mats.append(mat)
		add_child(Faceted.instance(st.commit(), mat))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var coal := Faceted.material(Color(1.0, 0.3, 0.04), 1.4)
	for p in points:
		for i in 3:
			var lump := Faceted.instance(Faceted.rock(rng.randf_range(0.05, 0.11), rng, 0.6), coal)
			lump.position = p - origin + across * rng.randf_range(-0.35, 0.35) + side.normalized() * rng.randf_range(-0.2, 0.2) + Vector3(0, 0.03, 0)
			add_child(lump)
	for k in [0.25, 0.75]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.48, 0.14)
		light.omni_range = 5.0
		light.position = origin.lerp(points[points.size() - 1], k) - origin + Vector3(0, 1.1, 0)
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	_t += delta
	var grow := clampf(_t / 0.3, 0.0, 1.0)
	var fade := clampf((hold - _t) / 0.7, 0.0, 1.0)
	for mat in _mats:
		mat.set_shader_parameter("grow", grow * (0.4 + 0.6 * fade))
		mat.set_shader_parameter("fade", fade)
	for i in _lights.size():
		_lights[i].light_energy = (1.2 + 0.3 * sin(_t * 11.0 + i * 2.0)) * grow * fade
