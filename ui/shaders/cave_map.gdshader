shader_type canvas_item;
// Luolan kartta ylhäältä: salit, käytävät ja huoneet pehmeänä yhdistelmänä, sävy kertoo korkeuden (tumma = alhaalla, vaalea = ylhäällä).
// Muodot annetaan uniformeina (ui/cave_map_art.gd), joten mikä tahansa aluemääritys piirtyy ilman valmiiksi leivottuja kuvia.

uniform vec4 world_rect = vec4(-50.0, -50.0, 100.0, 100.0);   // minx, minz, leveys, korkeus metreinä
uniform float m_per_px = 0.2;
uniform float y_min = 0.0;
uniform float y_max = 30.0;
uniform int n_ell = 0;
uniform vec4 ell[48];       // cx, cz, rx, rz
uniform float ell_y[48];
uniform int n_seg = 0;
uniform vec4 seg_a[256];     // x, z, säde, y
uniform vec4 seg_b[256];
uniform int n_box = 0;
uniform vec4 box[8];        // cx, cz, puolileveys x, puolileveys z
uniform float box_y[8];
uniform int n_pit = 0;
uniform vec4 pit[8];
uniform int n_sol = 0;
uniform vec4 sol[128];
uniform vec4 col_lo : source_color = vec4(0.18, 0.11, 0.07, 1.0);
uniform vec4 col_mid : source_color = vec4(0.48, 0.31, 0.16, 1.0);
uniform vec4 col_hi : source_color = vec4(0.84, 0.74, 0.58, 1.0);
uniform vec4 col_line : source_color = vec4(0.35, 0.27, 0.17, 1.0);
uniform bool use_explore = false;   // kartta vain kerää tietoa: piirto vain tutkitulla alueella (core/exploration.gd)
uniform sampler2D explore_tex : filter_linear, repeat_disable;
uniform vec4 explore_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float soft = 1.6;   // pehmeän liitoksen koko metreinä

void merge(inout float d, inout float y, float d2, float y2) {
	float k = soft;
	float h = clamp(0.5 + 0.5 * (d2 - d) / k, 0.0, 1.0);
	float nd = mix(d2, d, h) - k * h * (1.0 - h);
	y = mix(y2, y, h);
	d = nd;
}

float ell_d(vec2 p, vec4 e) {
	vec2 q = (p - e.xy) / max(e.zw, vec2(0.01));
	return (length(q) - 1.0) * min(e.z, e.w);
}

void fragment() {
	vec2 p = world_rect.xy + UV * world_rect.zw;
	float d = 1.0e4;
	float y = y_min;
	for (int i = 0; i < 48; i++) {
		if (i >= n_ell) break;
		merge(d, y, ell_d(p, ell[i]), ell_y[i]);
	}
	for (int i = 0; i < 256; i++) {
		if (i >= n_seg) break;
		vec2 a = seg_a[i].xy;
		vec2 b = seg_b[i].xy;
		vec2 pa = p - a;
		vec2 ba = b - a;
		float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
		float r = mix(seg_a[i].z, seg_b[i].z, h);
		merge(d, y, length(pa - ba * h) - r, mix(seg_a[i].w, seg_b[i].w, h));
	}
	for (int i = 0; i < 8; i++) {
		if (i >= n_box) break;
		vec2 q = abs(p - box[i].xy) - box[i].zw + vec2(2.4);
		float bd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 2.4;
		merge(d, y, bd, box_y[i]);
	}
	float px = m_per_px;
	float fill = 1.0 - smoothstep(-px, px, d);
	float t = clamp((y - y_min) / max(y_max - y_min, 0.001), 0.0, 1.0);
	float tq = floor(t * 4.0 + 0.5) / 4.0;
	t = mix(t, tq, 0.55);
	vec3 c = t < 0.5 ? mix(col_lo.rgb, col_mid.rgb, t / 0.5) : mix(col_mid.rgb, col_hi.rgb, (t - 0.5) / 0.5);
	c *= 0.86 + 0.14 * smoothstep(0.0, 6.0 * px + 2.0, -d);   // reunat hieman tummemmat, keskusta kirkkaampi
	// kuilut: tumma aukko hehkuvalla reunalla; kiviröykkiöt ja pylväät tummina
	for (int i = 0; i < 8; i++) {
		if (i >= n_pit) break;
		float pd = ell_d(p, pit[i]);
		float inside = 1.0 - smoothstep(-px, px, pd);
		c = mix(c, vec3(0.03, 0.02, 0.02), inside);
		float rim = 1.0 - smoothstep(0.0, 3.0 * px, abs(pd));
		c = mix(c, vec3(0.78, 0.41, 0.18), rim * 0.8);
		fill = max(fill, inside);
	}
	for (int i = 0; i < 128; i++) {
		if (i >= n_sol) break;
		float sd = ell_d(p, sol[i]);
		c = mix(c, col_lo.rgb * 0.7, (1.0 - smoothstep(-px, px, sd)) * fill);
	}
	float line = 1.0 - smoothstep(0.8 * px, 2.4 * px, abs(d));
	c = mix(c, col_line.rgb, line);
	float ex = 1.0;
	if (use_explore) {
		ex = smoothstep(0.3, 0.7, texture(explore_tex, (p - explore_rect.xy) / explore_rect.zw).r);
	}
	COLOR = vec4(c, max(fill, line * 0.9) * ex);
}
