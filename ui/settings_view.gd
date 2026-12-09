class_name SettingsView
extends VBoxContainer
## Pelin aikaiset asetukset (taukovalikko, Esc): äänet, hiiri, koko näyttö ja näppäimet.


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	for entry in Settings.SLIDER_OPTIONS:
		var key: String = entry[0]
		var per := 50.0 if key == "mouse_sens" else 100.0
		grid.add_child(_label(entry[1], UiStyle.F_BODY, UiStyle.TEXT))
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 2.0 if key == "mouse_sens" else 1.0
		sl.step = 0.05
		sl.value = Settings.get_value(key)
		sl.custom_minimum_size = Vector2(520, 26)
		sl.focus_mode = Control.FOCUS_NONE
		var val := _label("%d %%" % int(round(sl.value * per)), 15, UiStyle.GOLD)
		sl.value_changed.connect(func(v: float) -> void: val.text = "%d %%" % int(round(v * per)))
		sl.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
		var holder := HBoxContainer.new()
		holder.add_theme_constant_override("separation", 12)
		holder.add_child(sl)
		holder.add_child(val)
		grid.add_child(holder)
	var fs := CheckBox.new()
	fs.text = "Fullscreen (F11)"
	fs.button_pressed = Settings.get_value("fullscreen") >= 0.5
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", 1.0 if on else 0.0))
	add_child(fs)
	var captions := CheckBox.new()
	captions.text = "Sound captions"
	captions.button_pressed = Settings.get_value("sound_captions") >= 0.5
	captions.toggled.connect(func(on: bool) -> void: Settings.set_value("sound_captions", 1.0 if on else 0.0))
	add_child(captions)
	add_child(HSeparator.new())
	add_child(_label("Controls", UiStyle.F_SUB, UiStyle.GOLD))
	var ksc := ScrollContainer.new()
	ksc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ksc.custom_minimum_size = Vector2(0, 340)
	ksc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var kl := KeybindList.new(2)
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ksc.add_child(kl)
	add_child(ksc)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
