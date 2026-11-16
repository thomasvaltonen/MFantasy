extends Control
## Kehittäjätyökalu: piirtää kolme UI-tyylivaihtoehtoa samasta paikkamerkkinäkymästä (HUD, järjestelmäviesti, hahmovalikko).
## Käyttö: godot --path . debug/ui_options.tscn   -> kuvat kansioon debug/ui_options/

const OUT := "res://debug/ui_options/"

const STYLES := [
	{
		"name": "1_kivi_ja_metalli", "title_font": "res://assets/fonts/Cinzel.ttf", "body_font": "res://assets/fonts/AlegreyaSans.ttf",
		"bg": Color(0.075, 0.085, 0.10, 0.94), "card": Color(0.11, 0.125, 0.145), "border": Color(0.47, 0.53, 0.6), "border_w": 3, "radius": 2,
		"accent": Color(0.62, 0.78, 0.95), "text": Color(0.9, 0.92, 0.95), "muted": Color(0.58, 0.63, 0.7), "btn": Color(0.16, 0.18, 0.21),
		"msg_bg": Color(0.05, 0.06, 0.08, 0.9), "msg_hi": Color(0.62, 0.78, 0.95), "text_on_card": Color(0.9, 0.92, 0.95),
	},
	{
		"name": "2_nahka_ja_pergamentti", "title_font": "res://assets/fonts/IMFellEnglish.ttf", "body_font": "res://assets/fonts/CrimsonPro.ttf",
		"bg": Color(0.16, 0.10, 0.065, 0.95), "card": Color(0.80, 0.70, 0.52), "border": Color(0.36, 0.22, 0.11), "border_w": 3, "radius": 5,
		"accent": Color(0.95, 0.78, 0.38), "text": Color(0.93, 0.85, 0.68), "muted": Color(0.62, 0.5, 0.36), "btn": Color(0.27, 0.17, 0.10),
		"msg_bg": Color(0.78, 0.68, 0.5, 0.92), "msg_hi": Color(0.5, 0.12, 0.08), "text_on_card": Color(0.2, 0.12, 0.06),
	},
	{
		"name": "3_minimalistinen_kulta", "title_font": "res://assets/fonts/Jost.ttf", "body_font": "res://assets/fonts/Jost.ttf",
		"bg": Color(0.035, 0.035, 0.045, 0.93), "card": Color(0.07, 0.07, 0.085), "border": Color(0.85, 0.68, 0.3), "border_w": 1, "radius": 0,
		"accent": Color(0.95, 0.78, 0.35), "text": Color(0.93, 0.93, 0.92), "muted": Color(0.55, 0.55, 0.55), "btn": Color(0.09, 0.09, 0.11),
		"msg_bg": Color(0.02, 0.02, 0.03, 0.85), "msg_hi": Color(0.95, 0.78, 0.35), "text_on_card": Color(0.93, 0.93, 0.92),
	},
]

var _s: Dictionary
var _root: Control


func _ready() -> void:
	get_window().size = Vector2i(1600, 900)
	for st in STYLES:
		_s = st
		if _root != null:
			_root.queue_free()
		_root = _build()
		add_child(_root)
		for _i in 6:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(OUT + str(st["name"]) + ".png"))
	get_tree().quit()


func _font(path: String) -> Font:
	return load(path) as Font


func _box(bg: Color, border: Color, bw: int, pad: int = 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.set_corner_radius_all(int(_s["radius"]))
	b.set_content_margin_all(pad)
	return b


func _label(text: String, size: int, color: Color, title := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font(_s["title_font"] if title else _s["body_font"]))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _bar(label: String, value: float, col: Color, w: int) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var l := _label(label, 16, _s["text"])
	l.custom_minimum_size.x = 64
	box.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(w, 18)
	bar.show_percentage = false
	bar.value = value * 100.0
	bar.add_theme_stylebox_override("background", _box(Color(0.02, 0.02, 0.02, 0.9), _s["border"], 1, 0))
	bar.add_theme_stylebox_override("fill", _box(col, Color(0, 0, 0, 0), 0, 0))
	box.add_child(bar)
	box.add_child(_label("%d / 100" % int(value * 100.0), 15, _s["muted"]))
	return box


func _build() -> Control:
	var r := Control.new()
	r.size = Vector2(1600, 900)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.025, 0.03)
	back.size = r.size
	r.add_child(back)
	var glow := ColorRect.new()
	glow.color = Color(0.12, 0.08, 0.05, 0.7)
	glow.position = Vector2(500, 380)
	glow.size = Vector2(700, 300)
	r.add_child(glow)
	var tag := _label("Tyylivaihtoehto: %s" % str(_s["name"]).substr(2).replace("_", " "), 15, _s["muted"])
	tag.position = Vector2(1180, 868)
	r.add_child(tag)
	# HUD: vasemmassa yläkulmassa tärkeät arvot
	var hud := PanelContainer.new()
	hud.position = Vector2(20, 20)
	hud.add_theme_stylebox_override("panel", _box(_s["bg"], _s["border"], int(_s["border_w"]), 12))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	hud.add_child(v)
	v.add_child(_label("Heikko olento   Taso 3", 18, _s["accent"], true))
	v.add_child(_bar("HP", 0.72, Color(0.78, 0.16, 0.14), 220))
	v.add_child(_bar("MP", 0.55, Color(0.25, 0.5, 0.95), 220))
	v.add_child(_bar("Stamina", 0.85, Color(0.45, 0.78, 0.3), 220))
	v.add_child(_bar("Nälkä", 0.4, Color(0.92, 0.6, 0.2), 220))
	r.add_child(hud)
	# Taitopalkki alhaalla
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	slots.position = Vector2(590, 790)
	for i in 4:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(96, 78)
		p.add_theme_stylebox_override("panel", _box(_s["bg"], _s["border"], int(_s["border_w"]), 6))
		var c := VBoxContainer.new()
		p.add_child(c)
		c.add_child(_label(str(i + 1), 15, _s["accent"], true))
		c.add_child(_label("Taito %s" % "ABCD"[i], 16, _s["text"]))
		slots.add_child(p)
	r.add_child(slots)
	# Järjestelmäviestit oikealla
	var log := VBoxContainer.new()
	log.position = Vector2(1150, 20)
	log.custom_minimum_size = Vector2(420, 0)
	log.add_theme_constant_override("separation", 6)
	for m in [["[Löysit esineen: Esine B.]", false], ["[Osaaminen saavutti rajan. Taito A nousi tasolle 3.]", false], ["[UUSI TAITO: Taito C]", true]]:
		var pc := PanelContainer.new()
		var hi: bool = m[1]
		pc.add_theme_stylebox_override("panel", _box(_s["msg_bg"], _s["msg_hi"] if hi else Color(0, 0, 0, 0), 2 if hi else 0, 8))
		var tc: Color = _s["text_on_card"] if _s["name"] == "2_nahka_ja_pergamentti" else _s["text"]
		pc.add_child(_label(str(m[0]), 17 if not hi else 19, _s["msg_hi"] if hi else tc, hi))
		log.add_child(pc)
	r.add_child(log)
	# Hahmovalikko keskellä
	var menu := PanelContainer.new()
	menu.position = Vector2(300, 190)
	menu.custom_minimum_size = Vector2(1000, 560)
	menu.add_theme_stylebox_override("panel", _box(_s["bg"], _s["border"], int(_s["border_w"]), 16))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	menu.add_child(mv)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	for i in 3:
		var b := PanelContainer.new()
		var active := i == 0
		b.add_theme_stylebox_override("panel", _box(_s["card"] if active else _s["btn"], _s["accent"] if active else _s["border"], 2 if active else 1, 8))
		var tc2: Color = _s["text_on_card"] if (active and _s["name"] == "2_nahka_ja_pergamentti") else (_s["accent"] if active else _s["muted"])
		b.add_child(_label(["Inventaario", "Taidot", "Asetukset"][i], 20, tc2, true))
		tabs.add_child(b)
	mv.add_child(tabs)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	mv.add_child(body)
	# varustepaikat
	var left := PanelContainer.new()
	left.custom_minimum_size = Vector2(300, 440)
	left.add_theme_stylebox_override("panel", _box(_s["card"], _s["border"], 1, 12))
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	var tcc: Color = _s["text_on_card"]
	lv.add_child(_label("Varusteet", 20, _s["accent"] if _s["name"] != "2_nahka_ja_pergamentti" else tcc, true))
	for slot in ["Pää", "Keho", "Kädet", "Jalat", "Amuletti"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ico := PanelContainer.new()
		ico.custom_minimum_size = Vector2(44, 44)
		ico.add_theme_stylebox_override("panel", _box(_s["btn"], _s["border"], 1, 4))
		row.add_child(ico)
		var col := VBoxContainer.new()
		col.add_child(_label(slot, 15, _s["muted"] if _s["name"] != "2_nahka_ja_pergamentti" else Color(0.4, 0.3, 0.2)))
		col.add_child(_label("Esine %s" % "ABCDE"[["Pää", "Keho", "Kädet", "Jalat", "Amuletti"].find(slot)], 17, tcc))
		row.add_child(col)
		lv.add_child(row)
	body.add_child(left)
	# reppu
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(620, 440)
	right.add_theme_stylebox_override("panel", _box(_s["card"], _s["border"], 1, 12))
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	rv.add_child(_label("Reppu", 20, _s["accent"] if _s["name"] != "2_nahka_ja_pergamentti" else tcc, true))
	for i in 5:
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 12)
		var ico2 := PanelContainer.new()
		ico2.custom_minimum_size = Vector2(44, 44)
		ico2.add_theme_stylebox_override("panel", _box(_s["btn"], _s["border"], 1, 4))
		row2.add_child(ico2)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(_label("Esine %s" % "FGHIJ"[i], 18, tcc))
		tv.add_child(_label("Puolustus +%d   ·   Nopeus -%d" % [i + 2, i % 2], 14, _s["muted"] if _s["name"] != "2_nahka_ja_pergamentti" else Color(0.4, 0.3, 0.2)))
		row2.add_child(tv)
		var btn := PanelContainer.new()
		btn.add_theme_stylebox_override("panel", _box(_s["btn"], _s["accent"], 1, 6))
		btn.add_child(_label("Pue", 16, _s["accent"]))
		row2.add_child(btn)
		rv.add_child(row2)
	body.add_child(right)
	r.add_child(menu)
	return r
