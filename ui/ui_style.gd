class_name UiStyle
extends RefCounted
## Yhteinen tumma, pronssinen ja pergamenttinen tyyli kaikille valikoille.

const BG := Color(0.055, 0.043, 0.04, 0.96)
const CARD := Color(0.10, 0.08, 0.07, 1.0)
const CARD_BORDER := Color(0.27, 0.20, 0.14)
const BRONZE := Color(0.62, 0.45, 0.22)
const GOLD := Color(0.95, 0.78, 0.38)
const TEXT := Color(0.93, 0.85, 0.68)       # kerma: teksti nahalla
const MUTED := Color(0.68, 0.58, 0.42)
const INK := Color(0.2, 0.12, 0.06)         # muste: teksti pergamentilla
const INK_MUTED := Color(0.4, 0.28, 0.16)
const INK_ACCENT := Color(0.45, 0.2, 0.05)
const THEME_PATH := "res://ui/rpg_theme.tres"
const BLOOD := Color(0.65, 0.12, 0.1)
const MANA := Color(0.28, 0.45, 0.85)
const GREEN := Color(0.35, 0.7, 0.3)


static func box(bg: Color, border: Color = Color(0, 0, 0, 0), border_w: int = 0, radius: int = 3, pad: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func font() -> Font:
	return load("res://assets/fonts/CrimsonPro.ttf")


## Yksi Theme-resurssi kaikille näkymille (nahka ja pergamentti). Generoi: tools/gen_ui_theme.gd
static func make_theme() -> Theme:
	return load(THEME_PATH) as Theme


## Tasopisteet: ◆◆◆◇◇◇
static func pips(level: int, max_level: int) -> String:
	return "◆".repeat(level) + "◇".repeat(max_level - level)


static func title_font() -> Font:
	return load("res://assets/fonts/IMFellEnglish.ttf")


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


## Selkeä liukusäädin: tumma rata pronssireunalla, kullanvärinen täyttö ja pyöreä kahva.
static func style_slider(sl: HSlider) -> void:
	var knob := _knob(Color(0.95, 0.8, 0.45))
	var knob_hl := _knob(Color(1.0, 0.92, 0.65))
	sl.add_theme_icon_override("grabber", knob)
	sl.add_theme_icon_override("grabber_highlight", knob_hl)
	sl.add_theme_icon_override("grabber_disabled", knob)
	sl.add_theme_constant_override("center_grabber", 0)
	sl.custom_minimum_size.y = maxf(sl.custom_minimum_size.y, 26.0)


static func _knob(color: Color) -> ImageTexture:
	var size := 22
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			if d <= 10.0:
				img.set_pixel(x, y, color if d <= 8.0 else Color(0.2, 0.12, 0.05))
	return ImageTexture.create_from_image(img)


## Pergamenttikorteilla (teeman "Card"/"Plaque") teksti on tummaa mustetta: kääntää nahalle tarkoitetut värit luettaviksi.
static func ink(c: Color) -> Color:
	if c.is_equal_approx(TEXT) or c.is_equal_approx(Color.WHITE):
		return INK
	if c.is_equal_approx(GOLD):
		return INK_ACCENT
	if c.is_equal_approx(MUTED):
		return INK_MUTED
	return c.darkened(0.5)


## Käy läpi kaikki pergamenttikortit ja plakaatit solmun alla ja sovittaa tekstien värit.
static func inkify(root: Node) -> void:
	for pc in root.find_children("*", "PanelContainer", true, false):
		var v := (pc as PanelContainer).theme_type_variation
		if v != &"Card" and v != &"Plaque" and v != &"PlaqueAlert":
			continue
		for l in pc.find_children("*", "Label", true, false):
			var lab := l as Label
			lab.add_theme_color_override("font_color", ink(lab.get_theme_color("font_color")))
			lab.add_theme_constant_override("outline_size", 0)
			lab.remove_theme_color_override("font_shadow_color")
