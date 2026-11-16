shader_type spatial;
// Triplanar-kivi: lattialle sora, seinille kallio, katolle kostea tumma kallio. Valinta pinnan kaltevuuden mukaan.
uniform sampler2D floor_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ceil_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ceil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float sand_y = -1000.0;   // alle tämän lattia on hiekkaa (ulkoalue)
uniform float sand_soft = 1.2;
uniform float tex_scale = 0.22;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 ceiling_tint : source_color = vec3(0.55, 0.62, 0.75);

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tri_color(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy * tex_scale).rgb * w.x + texture(t, p.xz * tex_scale).rgb * w.y + texture(t, p.xy * tex_scale).rgb * w.z;
}

vec3 tri_normal(sampler2D t, vec3 p, vec3 n, vec3 w) {
	vec3 tx = texture(t, p.zy * tex_scale).xyz * 2.0 - 1.0;
	vec3 ty = texture(t, p.xz * tex_scale).xyz * 2.0 - 1.0;
	vec3 tz = texture(t, p.xy * tex_scale).xyz * 2.0 - 1.0;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float up = smoothstep(0.35, 0.75, n.y);
	float down = smoothstep(0.35, 0.75, -n.y);
	vec3 fc = tri_color(floor_color, wpos, w);
	float sand = smoothstep(sand_y + sand_soft, sand_y - sand_soft, wpos.y);
	if (sand > 0.001) {
		fc = mix(fc, tri_color(sand_color, wpos, w), sand);
	}
	vec3 wc = tri_color(wall_color, wpos, w);
	vec3 col = mix(wc, fc, up);
	if (down > 0.01) {
		col = mix(col, tri_color(ceil_color, wpos, w) * ceiling_tint * 1.6, down);
	}
	ALBEDO = col * tint;
	vec3 fn = tri_normal(floor_normal, wpos, n, w);
	if (sand > 0.001) {
		fn = normalize(mix(fn, tri_normal(sand_normal, wpos, n, w), sand));
	}
	vec3 wn = tri_normal(wall_normal, wpos, n, w);
	vec3 world_n = normalize(mix(wn, fn, up));
	if (down > 0.01) {
		world_n = normalize(mix(world_n, tri_normal(ceil_normal, wpos, n, w), down));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	ROUGHNESS = mix(0.92, 0.62, down);
}
