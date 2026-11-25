class_name MapView
extends Control
## Alueen kartta ylhäältä (noir): luolan muodot `CaveMapArt`-kuvana (sävy = korkeus), siirtymät nimineen ja pelaajan nuoli, kun pelaaja on tällä alueella.
## Sama näkymä toimii kaikille alueille; yleiskartta (MapOverview) avaa alueen oman kartan.

var def: Dictionary = {}
var region_id := ""   # kartta piirtyy vain tutkitulta alueelta (Exploration), jos tunnus on annettu
var player_pos := Vector3.ZERO
var player_dir := Vector2(0, -1)   # pelaajan katsomissuunta kartalla (x, z); Player.forward()
var show_player := true
var gates: Array = []   # {pos: Vector2, open: bool, label: String}
var _art: CaveMapArt
var _marks: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_art = CaveMapArt.new()
	add_child(_art)
	_art.setup(def)
	if region_id != "":
		_art.set_explored(region_id)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	for g in gates:
		var l := Label.new()
		l.text = str(g.get("label", ""))
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Noir.TEXT)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_meta("gate", g)
		_marks.add_child(l)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if _art == null:
		return
	_art.fit(size, 28.0)
	for l in _marks.get_children():
		var g: Dictionary = l.get_meta("gate")
		var p := _art.world_to_local(g["pos"])
		(l as Label).reset_size()
		(l as Label).position = p + Vector2(-(l as Label).size.x * 0.5, 10.0)
	_marks.queue_redraw()


func _draw_marks() -> void:
	for g in gates:
		var gp := _art.world_to_local(g["pos"])
		var open: bool = g.get("open", true)
		_marks.draw_circle(gp, 6.0, Color(0.85, 0.62, 0.2) if open else Color(0.6, 0.16, 0.1))
		_marks.draw_arc(gp, 9.0, 0.0, TAU, 20, Color(0, 0, 0, 0.75), 1.5)
	if not show_player:
		return
	var pp := _art.world_to_local(Vector2(player_pos.x, player_pos.z))
	var dir := player_dir.normalized() if player_dir.length() > 0.001 else Vector2(0, -1)
	var tri := PackedVector2Array([pp + dir * 11.0, pp + dir.rotated(2.5) * 8.0, pp + dir.rotated(-2.5) * 8.0])
	_marks.draw_colored_polygon(tri, Noir.ACCENT)
	_marks.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0, 0, 0, 0.8), 1.5)
