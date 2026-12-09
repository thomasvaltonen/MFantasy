class_name SettingsView
extends VBoxContainer
## Pää- ja taukovalikon asetukset: äänet, hiiri, koko näyttö ja näppäimet.

var _control_pairs: int
var _first_slider: HSlider


func _init(control_pairs := 2) -> void:
	_control_pairs = control_pairs


func focus_first_slider() -> void:
	_first_slider.grab_focus.call_deferred()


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
		grid.add_child(_label(entry[1], &"SettingsText"))
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 2.0 if key == "mouse_sens" else 1.0
		sl.step = 0.05
		sl.value = Settings.get_value(key)
		sl.custom_minimum_size = Vector2(200, 26)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _first_slider == null:
			_first_slider = sl
		var val := _label("%d %%" % int(round(sl.value * per)), &"SettingsText")
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.custom_minimum_size.x = 62.0
		sl.value_changed.connect(func(v: float) -> void: val.text = "%d %%" % int(round(v * per)))
		sl.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
		var holder := HBoxContainer.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.add_theme_constant_override("separation", 12)
		holder.add_child(sl)
		holder.add_child(val)
		grid.add_child(holder)
	var options := GridContainer.new()
	options.columns = 2
	options.add_theme_constant_override("h_separation", 24)
	add_child(options)
	for entry in Settings.TOGGLE_OPTIONS:
		var key: String = entry[0]
		var toggle := CheckBox.new()
		toggle.text = entry[1]
		toggle.theme_type_variation = &"SettingsToggle"
		toggle.button_pressed = Settings.get_value(key) >= 0.5
		toggle.toggled.connect(func(on: bool) -> void: Settings.set_value(key, 1.0 if on else 0.0))
		options.add_child(toggle)
	add_child(HSeparator.new())
	add_child(_label("Controls", &"SettingsHeading"))
	var ksc := ScrollContainer.new()
	ksc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ksc.custom_minimum_size = Vector2(0, 220 if _control_pairs == 1 else 340)
	ksc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var kl := KeybindList.new(_control_pairs)
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ksc.add_child(kl)
	add_child(ksc)


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	return l
