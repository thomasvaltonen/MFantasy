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
	var region_id := str(DataDB.regions["start_region"])
	var cave: Dictionary = DataDB.region_def(region_id)["cave"]
	var ready_now := CaveWorld.is_cached(cave, "region_" + region_id) or not GameState.warm_neighbors
	if ready_now:
		_build_background()
	_build_ui()
	if not ready_now:
		_warm_then_build(cave.duplicate(true), region_id)   # ensimmäinen käynnistys: luola lasketaan taustalla, valikko toimii heti
	Sfx.set_mood(str(DataDB.audio["moods"]["start"]), 4.0)
	Sfx.drips_enabled = false
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, 1.6)


func _build_background() -> void:
	_region = Region.new()
	_region.ambient_floor = 0.5   # aloitusruudun tausta näkyy selvästi (käyttäjä: liian pimeä)
	_region.allow_moon = false
	add_child(_region)
	_region.build(str(DataDB.regions["start_region"]), true)
	_make_camera_path()
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 250.0
	add_child(_cam)
	_cam.current = true
	var lamp := OmniLight3D.new()   # kameran mukana kulkeva valo: tausta näkyy selvästi
	lamp.light_color = Color(1.0, 0.86, 0.7)
	lamp.light_energy = 2.0
	lamp.omni_range = 20.0
	lamp.shadow_enabled = false
	_cam.add_child(lamp)
	_update_camera(0.0)


## Säie säilyy näkymän vaihdon yli (static): maailman lataus odottaa samaa lukkoa eikä pääsäie jumitu.
static var _warm: Thread


## Kun luolaa ei ole vielä välimuistissa, se lasketaan säikeessä ja taustakuva ilmestyy valmistuttuaan; siihen asti tumma tausta.
func _warm_then_build(cave: Dictionary, region_id: String) -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(Noir.backdrop(1.0))
	var note := Label.new()
	note.text = "Preparing the cave for the first time..."
	note.theme = Noir.make_theme()
	note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	note.offset_top = -60
	back.add_child(note)
	if _warm == null or not _warm.is_started():
		_warm = Thread.new()
		_warm.start(func() -> void: CaveWorld.warm(cave, "region_" + region_id))
	while _warm.is_alive():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_warm.wait_to_finish()
	if _busy:
		return   # pelaaja on jo lähdössä peliin
	_build_background()
	back.queue_free()


## Alkunäytön kameran reitti halleja ja niitä yhdistäviä tunneleita pitkin: reitti seuraa luolan omia tunnelien keskilinjoja ja salien keskipisteitä,
## joten se on auki koko matkalta (ei kulje seinien läpi). Edestakainen kierros: C-D-H-D-C-E (vain leveät yhteydet; pylväshalli jätetty pois, koska pylväät ahtauttavat sen reitin).
const CAMERA_ROUTE := ["C", "D", "H", "D", "C", "E"]


## Kameran reitin pisteet (maailmakoordinaatit) aluedatasta; julkinen testattavuutta varten.
static func camera_route_points(def: Dictionary) -> Array:
	var spaces: Dictionary = def["spaces"]
	var tubes: Array = def["cave"]["tubes"]
	var out: Array = []
	for i in CAMERA_ROUTE.size():
		var a := str(CAMERA_ROUTE[i])
		var b := str(CAMERA_ROUTE[(i + 1) % CAMERA_ROUTE.size()])
		var ha: Array = spaces[a]["hall"]
		var hb: Array = spaces[b]["hall"]
		var pa := Vector3(float(ha[0]), float(ha[1]), float(ha[2]))
		var pb := Vector3(float(hb[0]), float(hb[1]), float(hb[2]))
		out.append(pa)
		for tb in tubes:
			var pts: Array = tb["points"]
			if pts.size() < 3:
				continue
			var f := Vector3(float(pts[0][0]), float(pts[0][1]), float(pts[0][2]))
			var l := Vector3(float(pts[pts.size() - 1][0]), float(pts[pts.size() - 1][1]), float(pts[pts.size() - 1][2]))
			if f.distance_to(pa) < 0.5 and l.distance_to(pb) < 0.5:
				for k in range(1, pts.size() - 1):
					out.append(Vector3(float(pts[k][0]), float(pts[k][1]), float(pts[k][2])))
				break
			if f.distance_to(pb) < 0.5 and l.distance_to(pa) < 0.5:
				for k in range(pts.size() - 2, 0, -1):
					out.append(Vector3(float(pts[k][0]), float(pts[k][1]), float(pts[k][2])))
				break
	return out


## Pienin etäisyys kiveen reitin varrella (metriä; positiivinen = ilmaa).
func camera_path_clearance() -> float:
	var worst := INF
	var len := _path.get_baked_length()
	var d := 0.0
	while d < len:
		worst = minf(worst, -float(_region.cave.sdf.air(_path.sample_baked(d, true))))
		d += 0.5
	return worst


func _make_camera_path() -> void:
	_path = make_curve(refine_points(camera_route_points(_region.def), _region.cave.sdf))


## Reitin pisteet pidetään tunnelien keskilinjalla ja salien keskipisteissä (siirrot kohti avointa tilaa osoittautuivat huonommiksi: murtoviiva leikkasi kiveä).
static func refine_points(points: Array, _sdf: CaveSdf) -> Array:
	return points


## Suljettu murtoviiva pisteiden läpi, kulmat pyöristetty Chaikin-leikkauksella (kaksi kierrosta): kamera ei leikkaa mutkia seinän läpi,
## koska pyöristys pysyy tunnelin keskilinjan lähellä.
static func make_curve(points: Array) -> Curve3D:
	var pts: Array = points.duplicate()
	for _r in 2:
		var nxt: Array = []
		for i in pts.size():
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[(i + 1) % pts.size()]
			nxt.append(p0.lerp(p1, 0.25))
			nxt.append(p0.lerp(p1, 0.75))
		pts = nxt
	var c := Curve3D.new()
	for p in pts:
		c.add_point(p)
	c.add_point(c.get_point_position(0))
	return c


func _update_camera(delta: float) -> void:
	if _path == null or _cam == null:
		return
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
	UiFx.watch(_ui)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)
	# Tausta: pelin oma luola pyörii näkyvissä (kameralento); vinjetti tummentaa reunat ja pitää logon ja valikon luettavina
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_STOP
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;
void fragment() { vec2 uv = UV - 0.5; float v = smoothstep(0.2, 0.85, length(uv * vec2(1.1, 1.0))); COLOR = vec4(0.0, 0.0, 0.0, 0.24 + v * 0.5); }"
	var sm := ShaderMaterial.new()
	sm.shader = sh
	vig.material = sm
	_ui.add_child(vig)

	var title := Label.new()
	title.text = str(DataDB.balance.get("ui", {}).get("title", "Gorbave"))
	title.add_theme_font_override("font", Noir.caps_font(18, 700))
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Noir.SEL)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title.offset_top = 90
	title.modulate.a = 0.0
	_ui.add_child(title)
	var tt := create_tween()
	tt.tween_interval(1.0)
	tt.tween_property(title, "modulate:a", 1.0, 2.4)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.offset_top = 90
	_menu.modulate.a = 0.0
	_ui.add_child(_menu)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 1.4).set_delay(2.0)

	_first_button = _add_button("Play", _show_play)
	if OS.is_debug_build():
		_add_button("Test", _on_test)   # vain kehitysversiossa (ei release-viennissä)
	_add_button("Settings", _show_settings)
	_add_button("Credits", _show_credits)
	_add_button("Quit", func() -> void: _quit())
	if _first_button == null:
		_first_button = _menu.get_child(0) as Button
	_first_button.grab_focus.call_deferred()


func _add_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 44)
	b.add_theme_font_size_override("font_size", 17)
	# näkyvä fokus (näppäimistö ja ohjain)
	b.pressed.connect(func() -> void:
		cb.call())
	b.mouse_entered.connect(b.grab_focus)
	_menu.add_child(b)
	return b


func _has_world() -> bool:
	return not Worlds.list().is_empty()


## Esc tai Tab sulkee avoimen ikkunan myös aloitusnäytöllä (ei kesken näppäimen uudelleenmäärityksen).
func _input(event: InputEvent) -> void:
	if KeybindList.capturing or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var open := (_panel != null and is_instance_valid(_panel)) or (_confirm != null and is_instance_valid(_confirm))
	if open and ((event as InputEventKey).keycode == KEY_ESCAPE or event.is_action_pressed("menu")):
		get_viewport().set_input_as_handled()
		_close_panels()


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
	UiFx.open_safe.call_deferred(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_panel.add_child(v)
	return v


func _back_button(v: Control) -> void:
	var b := Button.new()
	b.text = "Back"
	b.pressed.connect(_close_panels)
	v.add_child(b)
	b.grab_focus.call_deferred()


func _show_settings() -> void:
	var v := _new_panel(720.0)
	var title := Label.new()
	title.text = "Settings"
	title.theme_type_variation = &"Title"
	v.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for entry in Settings.SLIDER_OPTIONS:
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
		sl.value_changed.connect(func(val: float) -> void: Settings.set_value(key, val))
		grid.add_child(sl)
	var fs := CheckBox.new()
	fs.text = "Fullscreen (F11)"
	fs.button_pressed = Settings.get_value("fullscreen") >= 0.5
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", 1.0 if on else 0.0))
	v.add_child(fs)
	var captions := CheckBox.new()
	captions.text = "Sound captions"
	captions.button_pressed = Settings.get_value("sound_captions") >= 0.5
	captions.toggled.connect(func(on: bool) -> void: Settings.set_value("sound_captions", 1.0 if on else 0.0))
	v.add_child(captions)
	var kh := Label.new()
	kh.text = "Controls"
	kh.theme_type_variation = &"Caps"
	v.add_child(kh)
	var ksc := ScrollContainer.new()
	ksc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ksc.custom_minimum_size = Vector2(0, 220)
	var kl := KeybindList.new(1)
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ksc.add_child(kl)
	v.add_child(ksc)
	_back_button(v)
	(grid.get_child(1) as Control).grab_focus.call_deferred()


func _show_credits() -> void:
	var v := _new_panel(760.0)
	var title := Label.new()
	title.text = "Credits"
	title.theme_type_variation = &"Title"
	v.add_child(title)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(700, 420)
	v.add_child(sc)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 680
	l.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
	var f := FileAccess.open("res://assets/CREDITS_GAME.md", FileAccess.READ)
	l.text = f.get_as_text().replace("", "") if f != null else "Credits are missing."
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
	title.text = "Play"
	title.theme_type_variation = &"Title"
	v.add_child(title)
	var worlds := Worlds.list()
	if worlds.is_empty():
		var empty := Label.new()
		empty.text = "No saved worlds."
		empty.add_theme_color_override("font_color", UiStyle.MUTED)
		v.add_child(empty)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(720, minf(66.0 * worlds.size() + 10.0, 300.0))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	var first: Button = null
	for w in worlds:
		var wr := WorldRow.new()
		wr.world_id = str(w["id"])
		wr.world_name = str(w["name"])
		wr.last_played = _date(int(w["last_played"]))
		wr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(wr)
		var wid: String = w["id"]
		wr.continue_pressed.connect(func() -> void: _on_continue(wid))
		wr.delete_pressed.connect(func() -> void: _confirm_delete(wid, wr.world_name))
		if first == null:
			first = wr.continue_button()
	var nw := Button.new()
	nw.text = "New world"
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
		return "not yet played"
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
	l.add_theme_font_size_override("font_size", UiStyle.F_SUB)
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(140, 40)
	cancel.pressed.connect(func() -> void:
		_close_panels()
		_show_play())
	row.add_child(cancel)
	var ok := Button.new()
	ok.text = "Delete"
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
	GameState.intro_pending = true   # intro pelataan pelin maailmassa ja jatkuu suoraan peliksi (ei erillistä latausruutua)
	_go(GAME_SCENE)


func _go(scene: String) -> void:
	if _busy:
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.9)
	await tw.finished
	# Latausnäyttö näytetään ennen raskasta scenen latausta ja lisätään juureen, jotta se säilyy scenen vaihdon yli (ei harmaata väliruutua)
	var ls := LoadingScreen.show_on(get_tree().root)
	if ls != null:
		await get_tree().create_timer(0.5).timeout   # kuva ehtii tulla kokonaan näkyviin ennen kuin pääsäie jumittuu lataukseen
	get_tree().change_scene_to_file(scene)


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
