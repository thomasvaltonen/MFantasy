shader_type spatial;
// Tyylitelty luola (docs/core/style.md): paletin värit, pehmeät laikut ja harvat halkeamat proseduraalisesti, ei valokuvatekstuureja.
// Kaltevuus valitsee materiaalin: lattia (lämmin), seinä (kylmempi, vaakaraidoin), katto (tumma, kylmä).
uniform vec3 floor_col : source_color = vec3(0.20, 0.17, 0.15);
uniform vec3 wall_col : source_color = vec3(0.17, 0.16, 0.17);
uniform vec3 ceil_col : source_color = vec3(0.10, 0.10, 0.13);
uniform vec3 accent_col : source_color = vec3(0.34, 0.30, 0.26);
uniform vec3 sand_col : source_color = vec3(0.6, 0.53, 0.38);   // ulkoalue: alavan maan lattia on hiekkaa
uniform float sand_y = -1000.0;     // alle tämän lattia on hiekkaa (-1000 = pois)
uniform float snow_y = 100000.0;   // open world: above this the ground is snow
uniform vec3 mud_area = vec3(0.0);  // open world marsh: centre x, z and radius (0 = none); low ground there is dark mud
uniform float rock_y = 1000.0;      // ulkoalue: tämän yläpuolella maa on paljasta kalliota (vuori; 1000 = pois)
uniform vec2 path_pts[8];           // ulkoalueen reitin keskilinja (xz), path_n = pisteiden määrä (0 = ei reittiä)
uniform int path_n = 0;
uniform float path_w = 1.6;         // kulutetun maan puolileveys (m)
uniform vec2 path_join;
uniform float path_join_length = 0.0;
uniform float heightfield_path_w = 3.0;
instance uniform bool heightfield_path = false;
uniform vec3 path_col : source_color = vec3(0.55, 0.47, 0.33);
uniform float pattern_scale = 0.11;   // kuvion koko (alueen geologia)
uniform float contrast = 0.55;
uniform float strata = 0.10;          // seinien vaakaraitojen voimakkuus
uniform float crack_amount = 0.5;
uniform float facet = 0.0;            // 0 = smooth normals, 1 = every triangle lit flat (sharp rock)
// Siirtymä: lähellä alueen rajaa värit sekoittuvat vähitellen naapurialueen geologiaan (edge_radius 0 = pois)
uniform vec2 edge_pos = vec2(0.0);
uniform float edge_radius = 0.0;
uniform vec3 edge_floor : source_color = vec3(0.2);
uniform vec3 edge_wall : source_color = vec3(0.2);
uniform vec3 edge_ceil : source_color = vec3(0.1);

// Passage darkness (transitions, 5.12.2026): past the bend of a way on, the rock itself turns black toward the far end, so the opening reads as a
// passage into the dark even without volumetric fog (off in the game). Segment a -> b (xyz, w = radius); the dark deepens from a to b and stays black past b.
uniform vec4 dark_a[4];
uniform vec4 dark_b[4];
uniform int dark_n = 0;

// Open world biomes (data/openworld_biomes.json): the terrain tiles carry their own tones per vertex.
uniform float biome_ground = 0.0;

// Magma habitat ground (13.12.2026, the user's art direction): broad flat facets of dark rock, no cracks or blotches. Zones are set by
// world/magma_habitat.gd: centre and radius, and the rock colour.
uniform vec4 magma_zone[6];
uniform vec4 magma_tone[6];
uniform int magma_n = 0;
uniform float magma_facet_m = 2.6;   // size of one facet (m)

varying vec3 wpos;
varying vec3 wnorm;
varying vec4 tone_a;      // first ground tone (sRGB), how far from the plain look
varying vec4 tone_b;      // second tone, fissures
varying vec4 tone_path;   // way tone; a > 0 paving, a < 0 dry ground (no shore sand in a low place)

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone_a = COLOR;
	tone_b = CUSTOM0;
	tone_path = CUSTOM1;
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.07) * 0.3 + vnoise(p * 4.1) * 0.15;
}

// Pehmeästi porrastettu sävy: käsinmaalatun näköiset laikut
float soft_steps(float v) {
	float s = v * 4.0;
	float f = fract(s);
	return (floor(s) + smoothstep(0.35, 0.65, f)) / 4.0;
}

vec3 paint(vec3 base, vec3 p, float seed) {
	float n = fbm(p * pattern_scale + seed);
	float m = soft_steps(n);
	vec3 col = base * (1.0 + (m - 0.5) * contrast);
	// vaalea laikku (reunavalo) harvoin
	col = mix(col, accent_col * (base / max(base.r + base.g + base.b, 0.01)) * 1.6, smoothstep(0.66, 0.8, n) * 0.35);
	// harvat tummat halkeamat
	float c = abs(fbm(p * pattern_scale * 2.3 + seed + 7.0) - 0.5);
	col *= 1.0 - smoothstep(0.016, 0.0, c) * crack_amount;
	return col;
}

vec3 linear_of(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

// Rows of rough flagstones: per-stone tone and dark joints, fading out in the distance.
vec3 paving(vec3 base, vec3 p, float dist) {
	vec2 q = p.xz + vec2(vnoise(p * 0.9), vnoise(p * 0.9 + 31.0)) * 0.22;
	float row = floor(q.y / 0.62);
	float along = q.x / 0.9 + hash13(vec3(row, 1.0, 2.0));
	vec2 cell = vec2(floor(along), row);
	float edge = min(min(fract(along), 1.0 - fract(along)) * 0.9, min(fract(q.y / 0.62), 1.0 - fract(q.y / 0.62)) * 0.62);
	float near = 1.0 - smoothstep(18.0, 55.0, dist);
	vec3 col = base * (1.0 + (hash13(vec3(cell, 7.0)) - 0.5) * 0.45 * near);
	return col * (1.0 - (1.0 - smoothstep(0.015, 0.06, edge)) * 0.5 * near);
}

// The ground of one biome: two broad patches, mid mottling, fine grain and (where the biome has them) fissures.
vec3 biome_floor(vec3 p, float dist) {
	float broad = smoothstep(0.42, 0.6, fbm(p * 0.055 + 11.0));
	vec3 col = mix(linear_of(tone_a.rgb), linear_of(tone_b.rgb), broad);
	col *= 0.84 + 0.32 * soft_steps(fbm(p * 0.42 + 4.0));
	col *= 1.0 + (vnoise(p * 3.3) - 0.5) * 0.28 * (1.0 - smoothstep(14.0, 40.0, dist));
	float c = abs(fbm(p * 0.5 + 17.0) - 0.5);
	col *= 1.0 - smoothstep(0.02, 0.0, c) * tone_b.a * 0.32 * smoothstep(0.45, 0.68, vnoise(p * 0.23 + 5.0));
	if (tone_path.a > 0.01) {
		col = mix(col, paving(linear_of(tone_a.rgb), p, dist), tone_path.a);
	}
	return col;
}

float path_segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return distance(p, a + ab * t);
}

// The nearest of the jittered cell points around p: one broad facet. Returns its random numbers.
vec3 facet_cell(vec3 p) {
	vec3 q = p / magma_facet_m;
	vec3 b = floor(q - 0.5);
	float best = 8.0;
	vec3 id = b;
	for (int i = 0; i < 8; i++) {
		vec3 c = b + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
		vec3 o = c + 0.2 + 0.6 * vec3(hash13(c + 1.7), hash13(c + 9.2), hash13(c + 4.4));
		float d = dot(q - o, q - o);
		if (d < best) {
			best = d;
			id = c;
		}
	}
	return vec3(hash13(id + 2.3), hash13(id + 5.9), hash13(id + 8.1));
}

void fragment() {
	vec3 n = normalize(wnorm);
	if (facet > 0.0) {
		NORMAL = normalize(mix(NORMAL, normalize(cross(dFdy(VERTEX), dFdx(VERTEX))), facet));
	}
	float up = smoothstep(0.35, 0.75, n.y);
	float down = smoothstep(0.35, 0.75, -n.y);
	float ef = edge_radius > 0.0 ? (1.0 - smoothstep(0.0, edge_radius, distance(wpos.xz, edge_pos))) * 0.9 : 0.0;
	vec3 col_f = paint(mix(floor_col, edge_floor, ef), wpos, 1.0);
	float biome_w = biome_ground > 0.5 ? tone_a.a : 0.0;
	float cam_dist = distance(wpos, CAMERA_POSITION_WORLD);
	if (biome_w > 0.002) {
		col_f = mix(col_f, biome_floor(wpos, cam_dist), biome_w);
	}
	if (sand_y > -999.0) {
		float sand = smoothstep(sand_y + 0.6, sand_y - 0.6, wpos.y + (fbm(wpos * 0.35) - 0.5) * 0.8);   // reuna laikukas, ei suora viiva
		vec3 shore = sand_col;
		if (mud_area.z > 0.0) {
			float mud = smoothstep(mud_area.z + 25.0, mud_area.z - 20.0, distance(wpos.xz, mud_area.xy));
			shore = mix(sand_col, vec3(0.11, 0.12, 0.06), mud);
		}
		if (biome_ground > 0.5) {
			sand *= 1.0 - clamp(-tone_path.a, 0.0, 1.0);
		}
		col_f = mix(col_f, paint(shore, wpos, 3.0), sand);
	}
	if (rock_y < 999.0) {
		float rock = smoothstep(rock_y - 2.0, rock_y + 3.0, wpos.y + (fbm(wpos * 0.12) - 0.5) * 6.0);   // rajaton kasvuraja: laikukas, ei vaakaviivaa
		vec3 crag = paint(mix(wall_col, accent_col, 0.25), wpos, 5.0);
		if (biome_ground > 0.5) {   // the open country's bare mountain: grey stone, leaning to the local ground
			crag = mix(linear_of(vec3(0.38, 0.37, 0.37)), linear_of(tone_a.rgb), biome_w * 0.55) * (0.82 + 0.36 * soft_steps(fbm(wpos * 0.13)));
		}
		col_f = mix(col_f, crag, rock);
	}
	if (path_n > 1 || heightfield_path) {
		float wob = (fbm(wpos * 0.45) - 0.5) * 1.0;
		float wear = 0.0;
		if (heightfield_path) {
			float width = mix(path_w, heightfield_path_w,
				smoothstep(path_join.x, path_join.x + max(path_join_length, 0.01), wpos.x));
			wear = 1.0 - smoothstep(width * 0.4 + wob, width + wob, abs(UV.x));
			wear = max(wear, 1.0 - smoothstep(0.9 + wob, 2.2 + wob, UV.y));
		} else {
			float dmin = 1e9;
			for (int i = 0; i < 7; i++) {
				if (i >= path_n - 1) break;
				dmin = min(dmin, path_segment_distance(wpos.xz, path_pts[i], path_pts[i + 1]));
			}
			if (path_join_length > 0.0) {
				dmin = min(dmin, path_segment_distance(wpos.xz, path_pts[path_n - 1], path_join));
			}
			wear = 1.0 - smoothstep(path_w * 0.4 + wob, path_w + wob, dmin);
		}
		vec3 way = paint(path_col, wpos, 6.0);
		if (biome_w > 0.002) {
			vec3 own = linear_of(tone_path.rgb) * (0.86 + 0.28 * soft_steps(fbm(wpos * 0.7)));
			own *= 1.0 + (vnoise(wpos * 4.5) - 0.5) * 0.3 * (1.0 - smoothstep(12.0, 35.0, cam_dist));
			if (tone_path.a > 0.01) {
				own = mix(own, paving(linear_of(tone_path.rgb), wpos, cam_dist), tone_path.a);
			}
			way = mix(way, own, biome_w);
		}
		col_f = mix(col_f, way, wear * 0.9);
	}
	vec3 col_w = paint(mix(wall_col, edge_wall, ef), wpos * vec3(1.0, 1.6, 1.0), 5.0);
	// seinien vaakaraidat (kerroksellinen kallio)
	col_w *= 1.0 + strata * (sin(wpos.y * 2.2 + fbm(wpos * 0.15) * 4.0) * 0.5);
	if (biome_w > 0.002) {   // slopes belong to the same country as the floor
		vec3 bank = mix(linear_of(tone_a.rgb), linear_of(tone_b.rgb), 0.6) * 0.7 * (0.82 + 0.36 * soft_steps(fbm(wpos * vec3(0.2, 0.5, 0.2))));
		col_w = mix(col_w, bank, biome_w);
	}
	vec3 col_c = paint(mix(ceil_col, edge_ceil, ef), wpos, 9.0);
	vec3 col = mix(col_w, col_f, up);
	if (snow_y < 99999.0) {
		float snow = smoothstep(snow_y - 4.0, snow_y + 9.0, wpos.y + (fbm(wpos * 0.07) - 0.5) * 18.0);
		col = mix(col, vec3(0.62, 0.66, 0.72) * (0.9 + 0.2 * fbm(wpos * 0.3)), snow * smoothstep(0.35, 0.8, n.y));
	}
	col = mix(col, col_c, down);
	for (int i = 0; i < 4; i++) {
		if (i >= dark_n) break;
		vec3 a = dark_a[i].xyz;
		vec3 ab = dark_b[i].xyz - a;
		float t = dot(wpos - a, ab) / max(dot(ab, ab), 0.0001);
		vec3 q = a + ab * clamp(t, 0.0, 1.0);
		float r = mix(dark_a[i].w, dark_b[i].w, clamp(t, 0.0, 1.0));
		float k = smoothstep(0.0, 1.0, t) * (1.0 - smoothstep(r * 0.75, r, distance(wpos, q)));
		col *= 1.0 - 0.97 * k;
	}
	float magma = 0.0;
	vec3 rock = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		if (i >= magma_n) break;
		float w = (1.0 - smoothstep(magma_zone[i].w * 0.8, magma_zone[i].w, distance(wpos.xz, magma_zone[i].xz))) * (1.0 - smoothstep(14.0, 20.0, abs(wpos.y - magma_zone[i].y)));
		if (w > magma) {
			magma = w;
			rock = magma_tone[i].rgb;
		}
	}
	if (magma > 0.001) {
		vec3 r = facet_cell(wpos);
		vec3 flat_col = linear_of(rock) * (0.72 + 0.56 * r.x);
		flat_col *= mix(0.7, 1.0, up);   // walls and roof stand darker than the ground
		col = mix(col, flat_col, magma);
		vec3 hard = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
		vec3 tilt = (VIEW_MATRIX * vec4(r - 0.5, 0.0)).xyz;
		NORMAL = normalize(mix(NORMAL, hard + tilt * 0.75, magma));
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.15;
}
