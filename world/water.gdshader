shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx;
// Uimaaltaan vesipinta: tumma sinivihreä, hennosti aaltoileva kirkkaus ja kiilto, läpikuultava.
uniform vec4 deep_color : source_color = vec4(0.05, 0.17, 0.24, 0.82);
uniform float ripple = 0.06;
uniform float roughness = 0.12;
uniform float specular = 0.9;
uniform float wave = 0.06;      // normal map tilt
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float w = sin(p.x * 2.1 + TIME * 0.8) + sin(p.y * 2.7 - TIME * 0.6) + sin((p.x + p.y) * 1.3 + TIME * 0.4);
	float calm = 1.0 - smoothstep(14.0, 60.0, distance(wpos, CAMERA_POSITION_WORLD));   // far off the pattern would read as a checkerboard
	w *= calm;
	float k = w * ripple;
	ALBEDO = deep_color.rgb * (1.0 + k * 1.5) + vec3(0.02, 0.06, 0.07) * (0.5 + 0.5 * w / 3.0);
	ALPHA = clamp(deep_color.a - k * 0.4, 0.5, 0.95);
	ROUGHNESS = roughness;
	SPECULAR = specular;
	NORMAL_MAP = vec3(0.5 + cos(p.x * 2.1 + TIME * 0.8) * wave * calm, 0.5 + cos(p.y * 2.7 - TIME * 0.6) * wave * calm, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
