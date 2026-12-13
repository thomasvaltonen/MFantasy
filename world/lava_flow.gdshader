shader_type spatial;
// Molten lava, broad and solid (13.12.2026, the user's art direction): flat gold and orange shapes sliding over each other, a deeper rim,
// no crust seams or speckle. Pools use world xz; streams and falls use UV (x across 0..1, y along in metres).
// COLOR.r: 1 in the hot middle, 0 at the edge.
render_mode unshaded, cull_disabled;

uniform bool along_uv = false;
uniform vec2 drift = vec2(0.03, 0.02);
uniform float speed = 0.0;        // along the stream, metres per second

varying vec3 wpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 2.3 + TIME * 0.9) * sin(wpos.z * 1.9 - TIME * 0.7) * 0.025 * COLOR.r;
}

void fragment() {
	vec2 p;
	if (along_uv) {
		p = vec2(UV.x * 2.0, UV.y * 0.3 - TIME * speed * 0.3);
	} else {
		p = wpos.xz * 0.38 + TIME * drift;
	}
	p += vec2(noise(p * 0.8 + 3.1), noise(p * 0.8 - 5.7)) * 1.1;
	float n = noise(p) * 0.7 + noise(p * 1.9 + vec2(TIME * 0.06, -TIME * 0.04)) * 0.3;
	float edge = COLOR.r;
	float heat = edge * 0.75 + (n - 0.5) * 0.9;
	vec3 rim = vec3(0.045, 0.012, 0.008);
	vec3 deep = vec3(0.24, 0.022, 0.002);
	vec3 orange = vec3(0.62, 0.1, 0.002);
	vec3 gold = vec3(0.9, 0.3, 0.012);
	vec3 col = mix(rim, deep, smoothstep(0.06, 0.2, heat));
	col = mix(col, orange, smoothstep(0.3, 0.44, heat));
	col = mix(col, gold, smoothstep(0.78, 0.86, heat));
	float plate = noise(p * 1.35 + 21.0);
	col = mix(col, rim, smoothstep(0.6, 0.68, plate) * 0.85);
	ALBEDO = col * (1.0 + 0.04 * sin(TIME * 1.4 + wpos.x * 0.5));
}
