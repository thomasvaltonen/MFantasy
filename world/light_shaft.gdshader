shader_type spatial;
// A soft beam of light through a crack: additive, brightest near the top, faded at its silhouette and at the floor.
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.6, 0.72, 1.0, 1.0);
uniform float strength = 0.16;
uniform float height = 8.0;

varying float up;

void vertex() {
	up = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float streak = 0.85 + 0.15 * sin(UV.x * 40.0 + TIME * 0.25) * sin(UV.x * 17.0 - TIME * 0.15);
	ALBEDO = tint.rgb;
	ALPHA = strength * pow(facing, 2.5) * smoothstep(0.0, 0.18, up) * (1.0 - smoothstep(0.7, 1.0, up)) * mix(0.55, 1.0, up) * streak;
}
