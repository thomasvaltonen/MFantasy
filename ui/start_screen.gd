class_name StartScreen
extends Node3D
## Aloitusnäyttö: elävä 3D-luola taustalla, logo ja valikko (Jatka, Uusi maailma, Asetukset, Tekijät, Lopeta).
## Toimii hiirellä, näppäimistöllä ja ohjaimella (Controlin fokus). Siirtymät häivytetään mustan kautta.

const GAME_SCENE := "res://world/world.tscn"
const TEST_SCENE := "res://testworld/test_world.tscn"
const INTRO_SCENE := "res://ui/intro.tscn"

var _region: Region
var _cam: Camera3D
var _path: Curve3D
var _t := 0.0
var _ui: Control
var _fade: ColorRect
var _menu: VBoxContainer
var _panel: PanelContainer
var _confirm: PanelContainer
var _first_button: Button
var _busy := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.set_custom_mouse_cursor(UiStyle.make_cursor(), Input.CURSOR_ARROW, Vector2(3, 2))
	_region = Region.new()
	_region.ambient_floor = 0.07
	_region.allow_moon = false
	add_child(_region)
	_region.build(str(DataDB.regions["start_region"]), true)
	_make_camera_path()
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 250.0
	add_child(_cam)
	_cam.current = true
	_build_ui()
	_update_camera(0.0)
	Sfx.set_mood(str(DataDB.audio["moods"]["start"]), 4.0)
	Sfx.drips_enabled = false
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 1.6)


## Hidas kamerareitti salin läpi. Pisteet nostetaan tarvittaessa ilmaan, ettei kamera jää kiven sisään.
func _make_camera_path() -> void:
	_path = Curve3D.new()
	var pts := [Vector3(-24, 11, -18), Vector3(-8, 10, -10), Vector3(6, 13, -6), Vector3(16, 11, 4), Vector3(4, 15, 14), Vector3(-12, 13, 10), Vector3(-22, 12, -2)]
	for p in pts:
		var v: Vector3 = p
		for _i in 40:
			if _region.cave.sdf.air(v) < -2.5:
				break
			v.y += 0.6
		_path.add_point(v)
	_path.add_point(_path.get_point_position(0))
	for i in _path.point_count:
		var prev := _path.get_point_position((i - 1 + _path.point_count) % _path.point_count)
		var nxt := _path.get_point_position((i + 1) % _path.point_count)
		var tang := (nxt - prev) * 0.25
		_path.set_point_in(i, -tang)
		_path.set_point_out(i, tang)


func _update_camera(delta: float) -> void:
	_t += delta * 1.1
	var len := _path.get_baked_length()
	var pos := _path.sample_baked(fposmod(_t, len), true)
	var ahead := _path.sample_baked(fposmod(_t + 6.0, len), true)
	_cam.global_position = pos + Vector3(0, sin(_t * 0.31) * 0.25, 0)
	_cam.look_at(ahead + Vector3(0, -0.8 + sin(_t * 0.17) * 0.5, 0))


func _process(delta: float) -> void:
	_update_camera(delta)


# --- Käyttöliittymä -------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = UiStyle.make_theme()
	layer.add_child(_ui)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)
	# Vinjetti: tummentaa reunat, jotta logo ja valikko erottuvat
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() { vec2 uv = UV - 0.5; float v = smoothstep(0.25, 0.85, length(uv * vec2(1.1, 1.0))); COLOR = vec4(0.0, 0.0, 0.0, v * 0.78); }"
	var sm := ShaderMaterial.new()
	sm.shader = sh
	vig.material = sm
	_ui.add_child(vig)

	var title := Label.new()
	title.text = str(DataDB.balance.get("ui", {}).get("title", "GOBLIN"))
	title.add_theme_font_override("font", UiStyle.title_font())
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_color_override("font_color", UiStyle.GOLD)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	title.add_theme_constant_override("outline_size", 10)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = 90
	title.modulate.a = 0.0
	_ui.add_child(title)
	var tt := create_tween()
	tt.tween_interval(1.0)
	tt.tween_property(title, "modulate:a", 1.0, 2.4)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 10)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.offset_top = 90
	_menu.modulate.a = 0.0
	_ui.add_child(_menu)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 1.4).set_delay(2.0)

	_first_button = _add_button("Pelaa", _show_play)
	if OS.is_debug_build():
		_add_button("Testaa", _on_test)   # vain kehitysversiossa (ei release-viennissä)
	_add_button("Asetukset", _show_settings)
	_add_button("Tekijät", _show_credits)
	_add_button("Lopeta", func() -> void: _quit())
	if _first_button == null:
		_first_button = _menu.get_child(0) as Button
	_first_button.grab_focus.call_deferred()


func _add_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 46)
	b.add_theme_font_size_override("font_size", 22)
	# näkyvä fokus (näppäimistö ja ohjain)
	b.pressed.connect(func() -> void:
		cb.call())
	b.mouse_entered.connect(b.grab_focus)
	_menu.add_child(b)
	return b


func _has_world() -> bool:
	return not Worlds.list().is_empty()


func _close_panels() -> void:
	for p in [_panel, _confirm]:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_panel = null
	_confirm = null
	_menu.visible = true
	if _first_button != null:
		_first_button.grab_focus.call_deferred()


func _new_panel(width: float = 640.0) -> VBoxContainer:
	_menu.visible = false
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 70
	_panel.custom_minimum_size = Vector2(width, 0)
	_ui.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	return v


func _back_button(v: Control) -> void:
	var b := Button.new()
	b.text = "Takaisin"
	b.pressed.connect(_close_panels)
	v.add_child(b)
	b.grab_focus.call_deferred()


func _show_settings() -> void:
	var v := _new_panel()
	var title := Label.new()
	title.text = "Asetukset"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UiStyle.GOLD)
	v.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for entry in [["master", "Äänenvoimakkuus"], ["sfx", "Tehosteet"], ["ambient", "Tunnelma"], ["mouse_sens", "Hiiren herkkyys"]]:
		var key: String = entry[0]
		var l := Label.new()
		l.text = entry[1]
		grid.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 2.0 if key == "mouse_sens" else 1.0
		sl.step = 0.05
		sl.value = Settings.get_value(key)
		sl.custom_minimum_size = Vector2(260, 26)
		UiStyle.style_slider(sl)
		sl.value_changed.connect(func(val: float) -> void: Settings.set_value(key, val))
		grid.add_child(sl)
	var fs := CheckButton.new()
	fs.text = "Koko näyttö (F11)"
	fs.button_pressed = Settings.get_value("fullscreen") >= 0.5
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", 1.0 if on else 0.0))
	v.add_child(fs)
	_back_button(v)
	(grid.get_child(1) as Control).grab_focus.call_deferred()


func _show_credits() -> void:
	var v := _new_panel(760.0)
	var title := Label.new()
	title.text = "Tekijät"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UiStyle.GOLD)
	v.add_child(title)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(700, 340)
	v.add_child(sc)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 680
	l.add_theme_font_size_override("font_size", 14)
	var f := FileAccess.open("res://assets/CREDITS_GAME.md", FileAccess.READ)
	l.text = f.get_as_text() if f != null else "Tekijätiedot puuttuvat."
	sc.add_child(l)
	_back_button(v)


## Testaa: erillinen testimaailma (ei WorldStatea, maailmatallennusta tai ekosysteemiä). Näkyy vain kehitysversiossa.
func _on_test() -> void:
	GameState.world = null
	_go(TEST_SCENE)


## Pelaa: maailmalista (nimi, sukupolvi, viimeksi pelattu) sekä Jatka, Poista ja Uusi maailma.
func _show_play() -> void:
	var v := _new_panel(780.0)
	var title := Label.new()
	title.text = "Pelaa"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UiStyle.GOLD)
	v.add_child(title)
	var worlds := Worlds.list()
	if worlds.is_empty():
		var empty := Label.new()
		empty.text = "Ei tallennettuja maailmoja."
		empty.add_theme_color_override("font_color", UiStyle.MUTED)
		v.add_child(empty)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(720, minf(60.0 * worlds.size() + 10.0, 300.0))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	var first: Button = null
	for w in worlds:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var info := Label.new()
		info.text = "%s   ·   %s" % [str(w["name"]), _date(int(w["last_played"]))]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(info)
		var wid: String = w["id"]
		var edit := LineEdit.new()   # nimeäminen: "Nimeä" vaihtaa rivin nimikentäksi, Enter tallentaa, Esc peruu
		edit.text = str(w["name"])
		edit.max_length = 40
		edit.visible = false
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size = Vector2(0, 40)
		row.add_child(edit)
		var ren := Button.new()
		ren.text = "Nimeä"
		ren.custom_minimum_size = Vector2(110, 40)
		row.add_child(ren)
		var finish := func(save: bool) -> void:
			if save and Worlds.rename(wid, edit.text):
				info.text = "%s   ·   %s" % [edit.text.strip_edges().left(40), _date(int(w["last_played"]))]
			edit.visible = false
			info.visible = true
			ren.text = "Nimeä"
		ren.pressed.connect(func() -> void:
			if edit.visible:
				finish.call(true)
			else:
				edit.visible = true
				info.visible = false
				ren.text = "Tallenna"
				edit.grab_focus()
				edit.select_all())
		edit.text_submitted.connect(func(_t: String) -> void: finish.call(true))
		edit.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
				edit.text = str(w["name"])
				finish.call(false)
				edit.accept_event())
		var cont := Button.new()
		cont.text = "Jatka"
		cont.custom_minimum_size = Vector2(110, 40)
		cont.pressed.connect(func() -> void: _on_continue(wid))
		row.add_child(cont)
		if first == null:
			first = cont
		var del := Button.new()
		del.text = "Poista"
		del.custom_minimum_size = Vector2(110, 40)
		var wname: String = w["name"]
		del.pressed.connect(func() -> void: _confirm_delete(wid, wname))
		row.add_child(del)
	var nw := Button.new()
	nw.text = "Uusi maailma"
	nw.custom_minimum_size = Vector2(300, 44)
	nw.pressed.connect(_start_new_world)
	v.add_child(nw)
	_back_button(v)
	if first != null:
		first.grab_focus.call_deferred()
	else:
		nw.grab_focus.call_deferred()


func _date(unix: int) -> String:
	if unix <= 0:
		return "ei vielä pelattu"
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%d.%d.%d %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]


func _on_continue(id: String) -> void:
	Worlds.select(id)
	GameState.world = null  # ladataan levyltä maailma-kohtauksessa
	_go(GAME_SCENE)


## Poiston varmistus: maailma poistetaan lopullisesti.
func _confirm_delete(id: String, world_name: String) -> void:
	_close_panels()
	_menu.visible = false
	_confirm = PanelContainer.new()
	_confirm.set_anchors_preset(Control.PRESET_CENTER)
	_confirm.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_confirm.grow_vertical = Control.GROW_DIRECTION_BOTH
	_confirm.offset_top = 70
	_ui.add_child(_confirm)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_confirm.add_child(v)
	var l := Label.new()
	l.text = "Poistetaanko maailma \"%s\"?
Tätä ei voi perua." % world_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 20)
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var cancel := Button.new()
	cancel.text = "Peruuta"
	cancel.custom_minimum_size = Vector2(140, 40)
	cancel.pressed.connect(func() -> void:
		_close_panels()
		_show_play())
	row.add_child(cancel)
	var ok := Button.new()
	ok.text = "Poista"
	ok.custom_minimum_size = Vector2(140, 40)
	ok.pressed.connect(func() -> void:
		Worlds.delete(id)
		_close_panels()
		_show_play())
	row.add_child(ok)
	cancel.grab_focus.call_deferred()


func _start_new_world() -> void:
	Worlds.create()
	GameState.new_world()
	_go(INTRO_SCENE)


func _go(scene: String) -> void:
	if _busy:
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.9)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(scene))


func _quit() -> void:
	if _busy:
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.7)
	tw.tween_callback(func() -> void: get_tree().quit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_panel != null or _confirm != null):
		get_viewport().set_input_as_handled()
		_close_panels()
