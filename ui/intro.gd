class_name Intro
extends Node3D
## Intro uuden maailman alussa (~40 s): pelimoottorilla tehty, ei dialogia eikä kertojaa. Kamera lipuu pimeän luolan läpi,
## muutama järjestelmäviesti ilmestyy, ja goblin herää. Ohitus: pidä mitä tahansa näppäintä pohjassa. Päättyy häivytykseen peliin.

const GAME_SCENE := "res://world/world.tscn"
const SKIP_HOLD := 1.3
const LENGTH := 40.0

var _region: Region
var _warm: Thread
var _loading_label: Label
var _cam: Camera3D
var _goblin: Node3D
var _t := 0.0
var _hold := 0.0
var _label: Label
var _hint: Label
var _bar: ProgressBar
var _fade: ColorRect
var _path: Curve3D
var _end_pos := Vector3.ZERO
var _end_look := Vector3.ZERO
var _done := false
var _stage := 0

const LINES := [
	[3.0, 8.5, "[Tietoisuus palautuu.]", "info"],
	[12.0, 18.0, "[Havaittu: elämää. Havaittu: vaaraa.]", "warn"],
	[21.0, 27.0, "[Tila: heikoin kaikista.]", "info"],
	[31.0, 37.0, "[Selviydy.]", "highlight"],
]


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_region = Region.new()
	_region.allow_moon = false
	add_child(_region)
	_region.build(str(DataDB.regions["start_region"]), true)
	var ground := _region.spawn_point() - Vector3(0, 0.1, 0)
	_goblin = GoblinRig.create(Color.WHITE)
	_goblin.scale = Vector3.ONE * 0.62
	_goblin.position = ground
	_goblin.rotation.x = deg_to_rad(-85.0)  # makaa maassa
	_goblin.position.y += 0.15
	add_child(_goblin)
	var ap := GoblinRig.anim_player(_goblin)
	if ap != null:
		ap.play("Idle")
	_end_pos = ground + Vector3(0, 2.3, 4.4)  # sama kolmannen persoonan asento kuin pelissä
	_end_look = ground + Vector3(0, 1.0, 0)
	_make_path(ground)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 250.0
	add_child(_cam)
	_cam.current = true
	_build_ui()
	_place_camera(0.0)
	_start_warm()
	Sfx.set_mood("dark-ambient-2", 4.0)


## Kamera tulee pitkän käytävän kautta saliin ja laskeutuu goblinin luo.
func _make_path(ground: Vector3) -> void:
	_path = Curve3D.new()
	var pts := [Vector3(42, 8, 32), Vector3(40, 9.5, 20), Vector3(34, 11, 6), Vector3(18, 11, 2), Vector3(4, 13, -4), ground + Vector3(3.5, 3.5, 9), _end_pos]
	for p in pts:
		var v: Vector3 = p
		for _i in 40:
			if _region.cave.sdf.air(v) < -1.5:
				break
			v.y += 0.5
		_path.add_point(v)
	_path.set_point_position(_path.point_count - 1, _end_pos)
	for i in _path.point_count:
		var prev := _path.get_point_position(maxi(i - 1, 0))
		var nxt := _path.get_point_position(mini(i + 1, _path.point_count - 1))
		var tang := (nxt - prev) * 0.25
		_path.set_point_in(i, -tang)
		_path.set_point_out(i, tang)


func _place_camera(_dt: float) -> void:
	var len := _path.get_baked_length()
	# hidas alku, tasainen etenemä, pehmeä pysähdys lopussa
	var k := smoothstep(0.0, 1.0, clampf(_t / (LENGTH - 6.0), 0.0, 1.0))
	var pos := _path.sample_baked(k * len, true)
	var ahead := _path.sample_baked(minf(k * len + 6.0, len), true)
	_cam.global_position = pos + Vector3(0, sin(_t * 0.7) * 0.06, 0)
	var final_k := smoothstep(0.75, 1.0, k)
	var look := ahead.lerp(_end_look, final_k)
	_cam.look_at(look)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiStyle.make_theme()
	layer.add_child(root)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.offset_bottom = -150
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", UiStyle.GOLD)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_label.add_theme_constant_override("outline_size", 6)
	_label.modulate.a = 0.0
	root.add_child(_label)
	_hint = Label.new()
	_hint.text = "Pidä mitä tahansa näppäintä pohjassa ohittaaksesi"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -24
	_hint.offset_bottom = -40
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.modulate = Color(1, 1, 1, 0.55)
	root.add_child(_hint)
	_bar = ProgressBar.new()
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_right = -24
	_bar.offset_bottom = -22
	_bar.custom_minimum_size = Vector2(240, 8)
	_bar.show_percentage = false
	_bar.max_value = SKIP_HOLD
	_bar.modulate.a = 0.0
	root.add_child(_bar)
	var fl := CanvasLayer.new()
	fl.layer = 100
	add_child(fl)
	_loading_label = Label.new()
	_loading_label.set_anchors_preset(Control.PRESET_CENTER)
	_loading_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_loading_label.add_theme_font_size_override("font_size", 26)
	_loading_label.add_theme_color_override("font_color", UiStyle.GOLD)
	_loading_label.modulate.a = 0.0
	fl.add_child(_loading_label)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 3.0)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_place_camera(delta)
	_update_text()
	_update_goblin()
	_update_skip(delta)
	if _t >= LENGTH:
		_finish()


func _update_text() -> void:
	var shown := false
	for i in LINES.size():
		var l: Array = LINES[i]
		if _t >= float(l[0]) and _t <= float(l[1]):
			if _stage != i + 1:
				_stage = i + 1
				_label.text = str(l[2])
			var fin := smoothstep(0.0, 1.0, (_t - float(l[0])) / 1.0)
			var fout := smoothstep(0.0, 1.0, (float(l[1]) - _t) / 1.0)
			_label.modulate.a = minf(fin, fout)
			shown = true
	if not shown:
		_label.modulate.a = 0.0


## Goblin herää: nousee makuulta pystyyn viimeisen kolmanneksen aikana.
func _update_goblin() -> void:
	var k := smoothstep(0.0, 1.0, clampf((_t - 26.0) / 8.0, 0.0, 1.0))
	_goblin.rotation.x = lerpf(deg_to_rad(-85.0), 0.0, k)


func _update_skip(delta: float) -> void:
	if not _held.is_empty():
		_hold += delta
	else:
		_hold = maxf(0.0, _hold - delta * 2.0)
	_bar.value = _hold
	_bar.modulate.a = clampf(_hold / 0.25, 0.0, 1.0)
	if _hold >= SKIP_HOLD:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.2)
	await tw.finished
	# Jos maailman generointi on kesken, näytetään tunnelmallinen odotus (ei edistymispalkkia)
	if _warm != null and _warm.is_alive():
		_loading_label.text = "Silmät tottuvat pimeään..."
		_loading_label.modulate.a = 0.0
		var lt := create_tween().set_loops()
		lt.tween_property(_loading_label, "modulate:a", 0.9, 1.4)
		lt.tween_property(_loading_label, "modulate:a", 0.25, 1.4)
		while _warm.is_alive():
			await get_tree().process_frame
	if _warm != null:
		_warm.wait_to_finish()
		_warm = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().change_scene_to_file(GAME_SCENE)


var _held := {}  # tällä hetkellä pohjassa olevat näppäimet, hiiren ja ohjaimen napit


func _input(event: InputEvent) -> void:
	var key := ""
	if event is InputEventKey and not (event as InputEventKey).echo:
		key = "k%d" % (event as InputEventKey).physical_keycode
	elif event is InputEventMouseButton:
		key = "m%d" % (event as InputEventMouseButton).button_index
	elif event is InputEventJoypadButton:
		key = "j%d_%d" % [(event as InputEventJoypadButton).device, (event as InputEventJoypadButton).button_index]
	if key == "":
		return
	if event.is_pressed():
		_held[key] = true
	else:
		_held.erase(key)


## Maailman ensimmäinen alue generoidaan taustasäikeessä intron aikana (valmiit tulokset haetaan pääsäikeessä).
func _start_warm() -> void:
	var rid := str(DataDB.regions["start_region"])
	var cave: Dictionary = DataDB.region_def(rid)["cave"]
	if CaveWorld.is_cached(cave, "region_" + rid):
		return
	_warm = Thread.new()
	_warm.start(func() -> void: CaveWorld.warm(cave, "region_" + rid))

