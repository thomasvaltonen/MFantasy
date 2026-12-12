class_name UiStyle
extends RefCounted
## Yhteiset värit, fontit ja apurit. Pohjat ja tyylit ovat teemassa (ui/theme_noir.tres), ei täällä.

## Vanhat nimet säilytetty (koodi viittaa niihin), arvot uudesta paletista (ui/noir.gd): väri vain merkityksellä.
const BG := Color(0.03, 0.025, 0.02, 0.96)
const CARD := Color(0.07, 0.055, 0.04, 1.0)
const CARD_BORDER := Noir.LINE_D
const BRONZE := Noir.MUTED
const GOLD := Noir.SEL            # otsikot ja nimet: vaalea; hiillosoranssi vain valinnassa ja tasoluvussa (Noir.ACCENT)
const TEXT := Noir.TEXT
const MUTED := Noir.MUTED
const BLOOD := Color("a3321f")
const MANA := Noir.MP_BAR
const GREEN := Color("8e9a4a")
const SP1 := 4
const SP2 := 8
const SP3 := 12
const SP4 := 16
const SP5 := 24
const SP6 := 32
## Typografia: kiinteä asteikko (pieni apuyksityiskohta, leipäteksti, väliotsikko/painike, otsikko).
const F_SMALL := 14
const F_BODY := 15
const F_SUB := 18
const F_TITLE := 26
const THEME_PATH := Noir.THEME_PATH


## Peli-ilmoituksissa ei käytetä pisteitä: poistaa lauseiden loppupisteet (ei desimaalipisteitä eikä kolmea pistettä).
static func no_stops(text: String) -> String:
	var re := RegEx.new()
	re.compile("(?<![.\\d])\\.(?![.\\d])")
	var mid := RegEx.new()
	mid.compile("(?<![.\\d])\\.\\s+(?=\\S)")   # lauseiden väli: ". " -> " – "
	return re.sub(mid.sub(text, " – ", true), "", true)


static func font() -> Font:
	return load(Noir.BODY_FONT)


## Yksi Theme-resurssi kaikille näkymille (noir). Generoi: tools/ui/compose_noir.py + tools/ui/gen_ui_theme_noir.gd
static func make_theme() -> Theme:
	return load(THEME_PATH) as Theme


## Tasopisteet: ◆◆◆◇◇◇
static func pips(level: int, max_level: int) -> String:
	return "◆".repeat(level) + "◇".repeat(max_level - level)


static func title_font() -> Font:
	return Noir.caps_font(3, 600)


## Keskiaikainen kultainen nuolikursori valikoihin.
static func make_cursor() -> ImageTexture:
	var pts := PackedVector2Array([Vector2(3, 2), Vector2(3, 25), Vector2(9, 19.5), Vector2(13.5, 29), Vector2(17.5, 27), Vector2(13, 17.8), Vector2(21, 17.8)])
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var inside := {}
	for y in 32:
		for x in 32:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				inside[Vector2i(x, y)] = true
	for y in 32:
		for x in 32:
			var p := Vector2i(x, y)
			if inside.has(p):
				img.set_pixelv(p, GOLD.lightened(0.1) if x + y < 30 else GOLD.darkened(0.15))
			else:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						if inside.has(Vector2i(x + dx, y + dy)):
							img.set_pixelv(p, Color(0.08, 0.05, 0.03, 1.0))
	return ImageTexture.create_from_image(img)


## Sääntö (docs/core/style.md): kahta tekstiä ei erotella pelkällä pallo- tai pistemerkillä; jokaisella tekstillä on oma tilansa.
## "a · b · c" -> erilliset tekstit omissa tiloissaan (rivittyvä rivi, 20 px väli, ei erotinmerkkiä).
static func parts_row(text: String, size: int, color: Color, wrap_width := 0.0, centered := false) -> Control:
	var flow := HFlowContainer.new()
	if centered:
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 20)
	flow.add_theme_constant_override("v_separation", 2)
	if wrap_width > 0.0:
		flow.custom_minimum_size.x = wrap_width
	for p in text.split("·"):
		var s := p.strip_edges()
		if s == "":
			continue
		var l := Label.new()
		l.text = s
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", color)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flow.add_child(l)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return flow


## Tekstirivi-painike, jossa vasen ja oikea teksti ovat omissa tiloissaan (esim. "Kehitä tasolle 2" vasemmalla, hinta oikealla).
static func split_button(left: String, right: String, disabled := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 40)
	b.disabled = disabled
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -16
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.modulate.a = 0.45 if disabled else 1.0
	var l := Label.new()
	l.text = left
	l.theme_type_variation = &"Caps"
	l.add_theme_color_override("font_color", Noir.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	var r := Label.new()
	r.text = right
	r.theme_type_variation = &"Caps"
	r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(r)
	b.add_child(row)
	return b
