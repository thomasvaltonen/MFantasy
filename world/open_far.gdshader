shader_type spatial;
render_mode cull_back, specular_disabled;
// Coarse distant terrain and canopy. Nearby fragments are discarded: the detailed tiles cover that ground.
uniform float hole_radius = 150.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (distance(wpos.xz, CAMERA_POSITION_WORLD.xz) < hole_radius) {
		discard;
	}
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
