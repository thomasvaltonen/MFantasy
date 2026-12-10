shader_type spatial;
// Knee-deep standing water in dark rooms: the floor shows through, and ripple lines and a grazing sheen keep it readable
// where the swimming-pool shader turns into a black patch.
render_mode blend_mix, cull_disabled, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.035, 0.11, 0.15, 1.0);
uniform vec4 glint : source_color = vec4(0.45, 0.70, 0.80, 1.0);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 q = p + vec2(sin(p.y * 1.7 + TIME * 0.3), sin(p.x * 1.3 - TIME * 0.2)) * 0.9;
	float w = sin(q.x * 2.3 + TIME * 0.7) + sin(q.y * 5.9 - TIME * 0.5);
	float line = pow(max(0.0, 1.0 - abs(w - 0.9) * 2.2), 3.0);
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = tint.rgb;
	EMISSION = glint.rgb * (line * 0.03 + graze * 0.07 + 0.004);
	float shore = smoothstep(0.05, 0.95, COLOR.a);
	ALPHA = clamp(0.6 + graze * 0.3 + line * 0.08, 0.0, 0.92) * shore;
	EMISSION *= shore;
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
}
