class_name Noir
extends RefCounted
## Uuden UI-suunnan (synkkä, hillitty PC-RPG) paletti, fontit ja mitat. Mittapuu: docs/plans/ui/reference/ui_v3b_tausta.html, variaatio B; periaatteet docs/core/style.md.
## Teema: ui/theme_noir.tres (tools/ui/compose_noir.py + tools/ui/gen_ui_theme_noir.gd). Väri vain merkityksellä: hiillosoranssi (ACCENT) vain valinnassa, fokuksessa ja tasoluvussa.

const ACCENT := Color("c8682e")
const ACCENT_D := Color("7a3a16")
const TEXT := Color("cfc2a6")
const SEL := Color("ead9b8")     # valitun rivin vaalea teksti
const MUTED := Color("a5967a")
const DIM := Color("776a54")
const LINE := Color("5a4630")
const LINE_D := Color("2e2318")
const TRACK := Color("050403")
## Palkkien tunnisteet ja täytöt (tunniste, täyttö ylhäältä; alareuna himmenee 0,43-kertaiseksi)
const HP_LABEL := Color("c9594a")
const MP_LABEL := Color("5a9a96")
const XP_LABEL := Color("c89a4a")
const ST_LABEL := Color("8e9a4a")
const HP_BAR := Color("8a2216")
const MP_BAR := Color("245450")
const ST_BAR := Color("565c26")
const XP_BAR := Color("8a6a24")
const FOOD_BAR := Color("7a5a2a")
const WARN := Color("c9594a")

const THEME_PATH := "res://ui/theme_noir.tres"
const BODY_FONT := "res://assets/fonts/EBGaramond.ttf"
const CAPS_FONT := "res://assets/fonts/Cinzel.ttf"

const F_NUM := 14       # pieni apuyksityiskohta, luvut (HUD:n arvot, tasorivi)
const F_HINT := 13      # vihjerivit
const F_BODY := 15      # leipäteksti
const F_CAPS := 14      # valikkorivit, tunnisteet (Cinzel, versaali)
const F_TITLE := 16     # otsikko (Cinzel, lihavoitu)


static func make_theme() -> Theme:
	return load(THEME_PATH) as Theme


## Pieni koristerivi (viiva - salmiakki - viiva) otsikon alle.
static func ornament() -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/noir_ornament.png")
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.custom_minimum_size = Vector2(0, 11)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static var _caps_cache := {}


## Cinzel-versaalifontti väljällä välistyksellä (spacing px) ja painolla.
static func caps_font(spacing := 3, weight := 500) -> FontVariation:
	var key := "%d_%d" % [spacing, weight]
	if not _caps_cache.has(key):
		var f := FontVariation.new()
		f.base_font = load(CAPS_FONT)
		f.spacing_glyph = spacing
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_caps_cache[key] = f
	return _caps_cache[key]


const BACKDROP_SHADER := """
shader_type canvas_item;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float opacity = 0.9;
void fragment() {
	float n = texture(noise_tex, UV * vec2(1.8, 1.0)).r;
	vec3 base = vec3(0.028, 0.021, 0.016) + vec3(0.016, 0.012, 0.009) * smoothstep(0.38, 0.78, n);   // hento laikukas kohina
	float g = smoothstep(0.62, 0.0, length((UV - vec2(0.86, 1.04)) * vec2(1.0, 0.62)));               // lämmin kajo alakulmasta
	COLOR = vec4(base + vec3(0.78, 0.41, 0.18) * g * 0.05, opacity);
}
"""


## Valikkojen tausta (aloitus, tauko, kuolema): lähes musta, hento matalataajuinen kohina ja lämmin kajo oikeasta alakulmasta.
static func backdrop(opacity := 0.9) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	noise.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	var sh := Shader.new()
	sh.code = BACKDROP_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", tex)
	m.set_shader_parameter("opacity", opacity)
	r.material = m
	return r
