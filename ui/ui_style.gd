class_name UiStyle
extends RefCounted
## Yhteinen tumma, pronssinen ja pergamenttinen tyyli kaikille valikoille.

const BG := Color(0.055, 0.043, 0.04, 0.96)
const CARD := Color(0.10, 0.08, 0.07, 1.0)
const CARD_BORDER := Color(0.27, 0.20, 0.14)
const BRONZE := Color(0.62, 0.45, 0.22)
const GOLD := Color(0.92, 0.72, 0.32)
const TEXT := Color(0.91, 0.86, 0.75)
const MUTED := Color(0.58, 0.52, 0.44)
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
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Garamond", "Book Antiqua", "Times New Roman"])
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return f


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.9))
	t.set_constant("outline_size", "Label", 2)

	t.set_stylebox("panel", "PanelContainer", box(BG, BRONZE, 2, 4, 14))
	t.set_stylebox("panel", "Panel", box(CARD, CARD_BORDER, 1, 3))

	# Napit
	t.set_stylebox("normal", "Button", box(Color(0.20, 0.14, 0.09), BRONZE, 1, 3, 8))
	t.set_stylebox("hover", "Button", box(Color(0.32, 0.22, 0.12), GOLD, 1, 3, 8))
	t.set_stylebox("pressed", "Button", box(Color(0.14, 0.10, 0.07), GOLD, 1, 3, 8))
	t.set_stylebox("disabled", "Button", box(Color(0.10, 0.09, 0.08), CARD_BORDER, 1, 3, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.36, 0.3))

	# Palkit
	t.set_stylebox("background", "ProgressBar", box(Color(0.03, 0.025, 0.02), CARD_BORDER, 1, 2))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, Color(0, 0, 0, 0), 0, 2))

	t.set_stylebox("slider", "HSlider", box(Color(0.03, 0.025, 0.02), CARD_BORDER, 1, 2))
	t.set_stylebox("grabber_area", "HSlider", box(BRONZE, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, Color(0, 0, 0, 0), 0, 2))
	# Erotin ja vierityspalkki
	var line := StyleBoxLine.new()
	line.color = CARD_BORDER
	line.thickness = 1
	t.set_stylebox("separator", "HSeparator", line)
	t.set_constant("separation", "HSeparator", 14)
	t.set_stylebox("scroll", "VScrollBar", box(Color(0.03, 0.025, 0.02), Color(0, 0, 0, 0), 0, 3))
	t.set_stylebox("grabber", "VScrollBar", box(BRONZE, Color(0, 0, 0, 0), 0, 3))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(GOLD, Color(0, 0, 0, 0), 0, 3))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(GOLD, Color(0, 0, 0, 0), 0, 3))
	return t


## Tasopisteet: ◆◆◆◇◇◇
static func pips(level: int, max_level: int) -> String:
	return "◆".repeat(level) + "◇".repeat(max_level - level)


static func title_font() -> Font:
	var fv := FontVariation.new()
	fv.base_font = font()
	fv.variation_embolden = 0.6
	fv.spacing_glyph = 4
	return fv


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
	sl.add_theme_stylebox_override("slider", box(Color(0.10, 0.08, 0.06), BRONZE, 2, 5, 5))
	sl.add_theme_stylebox_override("grabber_area", box(Color(0.78, 0.55, 0.2), Color(0, 0, 0, 0), 0, 5, 5))
	sl.add_theme_stylebox_override("grabber_area_highlight", box(GOLD, Color(0, 0, 0, 0), 0, 5, 5))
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
