class_name Noir
extends RefCounted
## Uuden UI-suunnan (synkkä, hillitty PC-RPG) paletti, fontit ja mitat. Mittapuu: docs/ui_reference/ui_v3b_tausta.html, variaatio B; periaatteet docs/style.md.
## Teema: ui/theme_noir.tres (tools/compose_noir.py + tools/gen_ui_theme_noir.gd). Väri vain merkityksellä: hiillosoranssi (ACCENT) vain valinnassa, fokuksessa ja tasoluvussa.

const ACCENT := Color("c8682e")
const ACCENT_D := Color("7a3a16")
const TEXT := Color("cfc2a6")
const SEL := Color("ead9b8")     # valitun rivin vaalea teksti
const MUTED := Color("7a6d59")
const DIM := Color("4f4536")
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
