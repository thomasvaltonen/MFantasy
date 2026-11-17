extends SceneTree
## Generoi pelin UI-tyylin (nahka ja pergamentti): tekstuurit kansioon assets/ui/ ja Theme-resurssin ui/rpg_theme.tres.
## Käyttö: tools\godot.cmd --headless --path . -s tools/gen_ui_theme.gd
## Kaikki grafiikka tuotetaan proseduraalisesti (ei kolmannen osapuolen kuvia); fontit ovat OFL-lisensoituja (assets/fonts).

const GOLD := Color(0.86, 0.66, 0.28)
const GOLD_DARK := Color(0.5, 0.35, 0.12)
const CREAM := Color(0.93, 0.85, 0.68)
const INK := Color(0.2, 0.12, 0.06)


func _initialize() -> void:
	_save(_parchment(192, 30, false), "parchment_card")
	_save(_parchment(192, 30, true), "parchment_alert")
	_save(_leather_panel(192), "leather_panel")
	_save(_leather_button(64, Color(0.27, 0.17, 0.10), GOLD_DARK), "button_normal")
	_save(_leather_button(64, Color(0.36, 0.23, 0.12), GOLD), "button_hover")
	_save(_leather_button(64, Color(0.17, 0.105, 0.06), GOLD), "button_pressed")
	_save(_leather_button(64, Color(0.17, 0.14, 0.11), Color(0.3, 0.25, 0.18)), "button_disabled")
	_save(_slot(48), "slot")
	_build_theme()
	print("UI-tyyli generoitu")
	quit()


func _save(img: Image, name_v: String) -> void:
	img.save_png("res://assets/ui/%s.png" % name_v)


func _noise(seed_v: int, freq: float, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.noise_type = kind
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	return n


## Pergamenttikortti: vaalea, kuitumainen, tummuvat palaneet reunat ja himmeä kehys (9-slice, marginaali m).
func _parchment(sz: int, m: int, alert: bool) -> Image:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var big := _noise(11, 0.012)
	var fine := _noise(12, 0.18)
	var fiber := _noise(13, 0.03)
	for y in sz:
		for x in sz:
			var n := big.get_noise_2d(x, y) * 0.5 + 0.5
			var col := Color(0.76, 0.64, 0.43).lerp(Color(0.88, 0.78, 0.58), n)
			col = col.darkened(0.04 * absf(fine.get_noise_2d(x, y)) * 2.0)
			col = col.darkened(0.05 * (fiber.get_noise_2d(x * 3.0, y * 0.4) * 0.5 + 0.5))
			var edge := float(mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y)))
			var burn := 1.0 - smoothstep(0.0, float(m) * 0.9, edge)
			col = col.lerp(Color(0.32, 0.18, 0.07), burn * 0.55)
			img.set_pixel(x, y, col)
	# kehys: tumma ulkoviiva ja ohut sisäviiva
	var line_col := Color(0.45, 0.1, 0.07) if alert else Color(0.3, 0.17, 0.08)
	for i in sz:
		for t in 2:
			img.set_pixel(i, t, Color(0.12, 0.07, 0.03))
			img.set_pixel(i, sz - 1 - t, Color(0.12, 0.07, 0.03))
			img.set_pixel(t, i, Color(0.12, 0.07, 0.03))
			img.set_pixel(sz - 1 - t, i, Color(0.12, 0.07, 0.03))
		if i > 8 and i < sz - 9:
			var a := 7 if not alert else 6
			for w in (2 if alert else 1):
				img.set_pixel(i, a + w, line_col)
				img.set_pixel(i, sz - 1 - a - w, line_col)
				img.set_pixel(a + w, i, line_col)
				img.set_pixel(sz - 1 - a - w, i, line_col)
	return img


## Nahkapaneeli: rakeinen nahka, kullattu sisäreunus, ompeleet ja kulmaniitit (9-slice, marginaali 40).
func _leather_panel(sz: int) -> Image:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var grain := _noise(21, 0.09, FastNoiseLite.TYPE_CELLULAR)
	grain.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var mottled := _noise(22, 0.02)
	for y in sz:
		for x in sz:
			var g := grain.get_noise_2d(x, y) * 0.5 + 0.5
			var mt := mottled.get_noise_2d(x, y) * 0.5 + 0.5
			var col := Color(0.15, 0.09, 0.055).lerp(Color(0.23, 0.14, 0.085), mt * 0.7 + g * 0.3)
			var edge := float(mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y)))
			col = col.darkened(0.45 * (1.0 - smoothstep(0.0, 18.0, edge)))
			img.set_pixel(x, y, col)
	var dark := Color(0.06, 0.035, 0.02)
	for i in sz:
		for t in 3:
			img.set_pixel(i, t, dark)
			img.set_pixel(i, sz - 1 - t, dark)
			img.set_pixel(t, i, dark)
			img.set_pixel(sz - 1 - t, i, dark)
		# kullattu viiva (kaksi pikseliä) ja varjoviiva sen sisäpuolella
		if i >= 10 and i < sz - 10:
			for off in [9, 10]:
				img.set_pixel(i, off, GOLD)
				img.set_pixel(i, sz - 1 - off, GOLD)
				img.set_pixel(off, i, GOLD)
				img.set_pixel(sz - 1 - off, i, GOLD)
			img.set_pixel(i, 11, GOLD_DARK)
			img.set_pixel(i, sz - 12, GOLD_DARK)
			img.set_pixel(11, i, GOLD_DARK)
			img.set_pixel(sz - 12, i, GOLD_DARK)
			# ompeleet (katkoviiva)
			if (i / 5) % 2 == 0:
				var st := Color(0.78, 0.66, 0.45)
				img.set_pixel(i, 17, st)
				img.set_pixel(i, sz - 18, st)
				img.set_pixel(17, i, st)
				img.set_pixel(sz - 18, i, st)
	# kulmaniitit
	for c in [Vector2(20, 20), Vector2(sz - 21, 20), Vector2(20, sz - 21), Vector2(sz - 21, sz - 21)]:
		for y in range(int(c.y) - 7, int(c.y) + 8):
			for x in range(int(c.x) - 7, int(c.x) + 8):
				var d := Vector2(x, y).distance_to(c)
				if d <= 6.5:
					var shade: float = 1.0 - (Vector2(x, y) - c + Vector2(2, 2)).length() / 9.0
					img.set_pixel(x, y, GOLD_DARK.lerp(Color(1.0, 0.88, 0.5), clampf(shade, 0.0, 1.0)))
				elif d <= 7.8:
					img.set_pixel(x, y, dark)
	return img


## Nahkapainike: pehmeä kaareva sävy, kultainen ohut reunus (9-slice, marginaali 14).
func _leather_button(sz: int, base: Color, rim: Color) -> Image:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var grain := _noise(31, 0.1, FastNoiseLite.TYPE_CELLULAR)
	grain.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	for y in sz:
		for x in sz:
			var g := grain.get_noise_2d(x, y) * 0.5 + 0.5
			var t := float(y) / float(sz)
			var col := base.lightened(0.12 * (1.0 - t)).darkened(0.18 * t).lerp(base.lightened(0.08), g * 0.25)
			img.set_pixel(x, y, col)
	var dark := Color(0.05, 0.03, 0.015)
	for i in sz:
		for t in 2:
			img.set_pixel(i, t, dark)
			img.set_pixel(i, sz - 1 - t, dark)
			img.set_pixel(t, i, dark)
			img.set_pixel(sz - 1 - t, i, dark)
		if i > 4 and i < sz - 5:
			img.set_pixel(i, 3, rim)
			img.set_pixel(i, sz - 4, rim)
			img.set_pixel(3, i, rim)
			img.set_pixel(sz - 4, i, rim)
	return img


## Esinepaikan kehys: upotettu tumma nahka ja kultainen viiva (9-slice, marginaali 10).
func _slot(sz: int) -> Image:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var edge := float(mini(mini(x, sz - 1 - x), mini(y, sz - 1 - y)))
			var col := Color(0.085, 0.055, 0.035).lightened(0.05 * smoothstep(0.0, 14.0, edge))
			img.set_pixel(x, y, col)
	for i in sz:
		img.set_pixel(i, 0, Color(0.03, 0.02, 0.01))
		img.set_pixel(i, sz - 1, Color(0.03, 0.02, 0.01))
		img.set_pixel(0, i, Color(0.03, 0.02, 0.01))
		img.set_pixel(sz - 1, i, Color(0.03, 0.02, 0.01))
		if i > 2 and i < sz - 3:
			img.set_pixel(i, 2, GOLD_DARK)
			img.set_pixel(i, sz - 3, GOLD_DARK)
			img.set_pixel(2, i, GOLD_DARK)
			img.set_pixel(sz - 3, i, GOLD_DARK)
	return img


func _tex_box(path: String, margin: int, content: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(content)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


func _flat(bg: Color, border: Color, bw: int, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


func _build_theme() -> void:
	var t := Theme.new()
	var body: Font = load("res://assets/fonts/CrimsonPro.ttf")
	var title: Font = load("res://assets/fonts/IMFellEnglish.ttf")
	t.default_font = body
	t.default_font_size = 18

	# Teksti: vaalea kerma nahalla, tumma muste pergamentilla
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", Color(0.04, 0.02, 0.01, 0.95))
	t.set_constant("outline_size", "Label", 3)
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", title)
	t.set_font_size("font_size", "TitleLabel", 26)
	t.set_color("font_color", "TitleLabel", Color(0.95, 0.78, 0.38))
	t.set_constant("outline_size", "TitleLabel", 4)
	t.set_type_variation("InkLabel", "Label")
	t.set_color("font_color", "InkLabel", INK)
	t.set_constant("outline_size", "InkLabel", 0)
	t.set_type_variation("InkTitle", "Label")
	t.set_font("font", "InkTitle", title)
	t.set_font_size("font_size", "InkTitle", 24)
	t.set_color("font_color", "InkTitle", Color(0.3, 0.14, 0.05))
	t.set_constant("outline_size", "InkTitle", 0)
	t.set_type_variation("MutedLabel", "Label")
	t.set_color("font_color", "MutedLabel", Color(0.68, 0.58, 0.42))
	t.set_type_variation("InkMutedLabel", "Label")
	t.set_color("font_color", "InkMutedLabel", Color(0.4, 0.28, 0.16))
	t.set_constant("outline_size", "InkMutedLabel", 0)

	# Paneelit
	t.set_stylebox("panel", "PanelContainer", _tex_box("res://assets/ui/leather_panel.png", 40, 26))
	t.set_stylebox("panel", "Panel", _tex_box("res://assets/ui/leather_panel.png", 40, 26))
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", _tex_box("res://assets/ui/parchment_card.png", 30, 16))
	t.set_type_variation("Plaque", "PanelContainer")
	t.set_stylebox("panel", "Plaque", _tex_box("res://assets/ui/parchment_card.png", 30, 12))
	t.set_type_variation("PlaqueAlert", "PanelContainer")
	t.set_stylebox("panel", "PlaqueAlert", _tex_box("res://assets/ui/parchment_alert.png", 30, 12))
	t.set_type_variation("Slot", "PanelContainer")
	t.set_stylebox("panel", "Slot", _tex_box("res://assets/ui/slot.png", 10, 6))
	t.set_type_variation("HudPlate", "PanelContainer")
	var hp := _tex_box("res://assets/ui/leather_panel.png", 40, 18)
	hp.modulate_color = Color(1, 1, 1, 0.94)
	t.set_stylebox("panel", "HudPlate", hp)

	# Painikkeet
	t.set_stylebox("normal", "Button", _tex_box("res://assets/ui/button_normal.png", 14, 10))
	t.set_stylebox("hover", "Button", _tex_box("res://assets/ui/button_hover.png", 14, 10))
	t.set_stylebox("pressed", "Button", _tex_box("res://assets/ui/button_pressed.png", 14, 10))
	t.set_stylebox("disabled", "Button", _tex_box("res://assets/ui/button_disabled.png", 14, 10))
	t.set_stylebox("focus", "Button", _tex_box("res://assets/ui/button_hover.png", 14, 10))
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.88, 0.5))
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.88, 0.5))
	t.set_color("font_focus_color", "Button", Color(1.0, 0.88, 0.5))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.43, 0.32))
	t.set_color("font_outline_color", "Button", Color(0.04, 0.02, 0.01))
	t.set_constant("outline_size", "Button", 2)
	t.set_font_size("font_size", "Button", 19)

	# Palkit ja liukusäätimet
	t.set_stylebox("background", "ProgressBar", _flat(Color(0.03, 0.02, 0.012, 0.95), Color(0.5, 0.35, 0.12), 2, 3, 0))
	t.set_stylebox("fill", "ProgressBar", _flat(GOLD, Color(0, 0, 0, 0), 0, 2, 0))
	t.set_stylebox("slider", "HSlider", _flat(Color(0.03, 0.02, 0.012), Color(0.5, 0.35, 0.12), 2, 4, 4))
	t.set_stylebox("grabber_area", "HSlider", _flat(Color(0.7, 0.5, 0.18), Color(0, 0, 0, 0), 0, 4, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", _flat(GOLD, Color(0, 0, 0, 0), 0, 4, 4))
	var line := StyleBoxLine.new()
	line.color = GOLD_DARK
	line.thickness = 2
	t.set_stylebox("separator", "HSeparator", line)
	t.set_constant("separation", "HSeparator", 14)
	t.set_stylebox("scroll", "VScrollBar", _flat(Color(0.03, 0.02, 0.012), Color(0, 0, 0, 0), 0, 3, 0))
	t.set_stylebox("grabber", "VScrollBar", _flat(Color(0.6, 0.42, 0.16), Color(0, 0, 0, 0), 0, 3, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", _flat(GOLD, Color(0, 0, 0, 0), 0, 3, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", _flat(GOLD, Color(0, 0, 0, 0), 0, 3, 0))

	t.set_type_variation("BloodBar", "ProgressBar")
	t.set_stylebox("fill", "BloodBar", _flat(Color(0.7, 0.1, 0.08), Color(0, 0, 0, 0), 0, 2, 0))
	t.set_stylebox("background", "BloodBar", _flat(Color(0.03, 0.02, 0.012, 0.95), Color(0.5, 0.35, 0.12), 2, 3, 0))

	var err := ResourceSaver.save(t, "res://ui/rpg_theme.tres")
	if err != OK:
		push_error("Theme-resurssin tallennus epäonnistui: %d" % err)
