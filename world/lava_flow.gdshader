shader_type spatial;
// Moving lava (12.12.2026, the magma gecko habitat after the user's reference sheet): dark crust plates drifting on a hot core, the seams between
// them glowing. Pools use world xz (slow drift); streams and falls use UV (x across 0..1, y along in metres) and run faster with less crust.
// COLOR.r darkens the rim (1 = hot middle, 0 = cooled edge).
render_mode unshaded, cull_disabled;

uniform bool along_uv = false;
uniform vec2 drift = vec2(0.03, 0.02);
uniform float speed = 0.0;        // along the stream, metres per second
uniform float crust = 0.55;       // how much of the surface is crusted over
uniform float scale = 1.5;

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

// distance to the nearest cell edge of a voronoi pattern: the seams between crust plates
float seams(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 17.3));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p;
	float edge = COLOR.r;
	if (along_uv) {
		p = vec2(UV.x * 1.4, UV.y * 0.8 - TIME * speed);
		edge *= 1.0 - pow(abs(UV.x - 0.5) * 2.0, 3.0);
	} else {
		p = wpos.xz * scale + TIME * drift;
	}
	p += vec2(noise(p * 0.7 + 3.1), noise(p * 0.7 - 5.7)) * 0.9;   // warp: plates of uneven size and shape
	float s = seams(p * 1.6);
	float churn = noise(p * 2.3 + vec2(TIME * 0.11, -TIME * 0.07));
	float t = (1.0 - crust) * 0.7;
	float c = smoothstep(0.02, 0.09, s) * smoothstep(t - 0.08, t + 0.08, churn * 0.7 + (1.0 - edge) * 0.6);   // plates where the churn is cool, seams always open
	c = clamp(c + (1.0 - edge) * 0.5, 0.0, 1.0);
	vec3 hot = mix(vec3(0.95, 0.24, 0.015), vec3(1.0, 0.55, 0.08), smoothstep(0.5, 1.0, churn) * edge);
	vec3 crust_col = mix(vec3(0.45, 0.1, 0.03), vec3(0.04, 0.025, 0.022), smoothstep(0.05, 0.35, s));   // plates cool from the seam inward
	ALBEDO = mix(hot, crust_col, c);
}
