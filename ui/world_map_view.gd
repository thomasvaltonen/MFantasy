class_name WorldMapView
extends Control
## Map of the open world (data/openworld.json), turned so that it matches the original sketch. Terrain is drawn from
## the layout data; ground the character has not seen stays covered, and place names appear once visited.

const NORTH := Vector2(-0.8, -0.6)   ## world direction that points up on the map
const LAND := Color(0.19, 0.2, 0.16)
const FOREST := Color(0.12, 0.17, 0.11)
const ROCK := Color(0.3, 0.29, 0.27)
const SNOW := Color(0.62, 0.64, 0.68)
const WATER := Color(0.14, 0.24, 0.31)
const FEN := Color(0.15, 0.22, 0.2)
const ROAD := Color(0.62, 0.52, 0.34)
const COVER := Color(0.07, 0.065, 0.06)

var player_pos := Vector3.ZERO
var player_dir := Vector2(0, -1)
var show_player := true

var _data: Dictionary
var _turn := 0.0
var _scale := 1.0
var _offset := Vector2.ZERO
var _cover: ImageTexture
var _marks: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_data = DataDB.openworld
	_turn = Vector2.UP.angle() - NORTH.angle()
	_cover = _cover_texture()
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_marks)
	for a in visible_areas():
		var l := Label.new()
		l.text = str(a["name"])
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Noir.TEXT)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_meta("at", Vector2(float(a["c"][0]), float(a["c"][1])))
		add_child(l)
	_marks.draw.connect(_draw_player)
	move_child(_marks, -1)
	resized.connect(_layout)
	_layout()


func visible_areas() -> Array:
	var seen: Dictionary = GameState.world.flags.get("open_areas", {}) if GameState.world != null else {}
	return (DataDB.openworld["areas"] as Array).filter(func(a: Dictionary) -> bool: return seen.has(a["id"]))


## Covered where unseen: one pixel per exploration cell.
func _cover_texture() -> ImageTexture:
	var g := Exploration.grid(Exploration.OPEN)
	var data: PackedByteArray = g["data"]
	var img := Image.create_empty(int(g["w"]), int(g["h"]), false, Image.FORMAT_RGBA8)
	img.fill(COVER)
	for i in data.size():
		if data[i] > 0:
			img.set_pixel(i % int(g["w"]), i / int(g["w"]), Color(COVER, 0.0))
	return ImageTexture.create_from_image(img)


## The frame holds every named place and road, not the empty rim of the world.
func _layout() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var marks: Array = []
	for a in _data["areas"]:
		marks.append(_v(a["c"]))
	for road in _data["roads"]:
		marks.append_array(Array(_road_points(road)))
	for c in marks:
		var p: Vector2 = (c as Vector2).rotated(_turn)
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector2.ONE * 70.0
	hi += Vector2.ONE * 70.0
	var span := hi - lo
	_scale = maxf(0.01, minf((size.x - 20.0) / span.x, (size.y - 20.0) / span.y))
	_offset = size * 0.5 - (lo + hi) * 0.5 * _scale
	var taken: Array[Rect2] = []
	for l in get_children():
		if l is Label:
			var label := l as Label
			label.reset_size()
			var rect := Rect2(world_to_local(label.get_meta("at")) - label.size * 0.5, label.size)
			rect.position = rect.position.clamp(Vector2.ZERO, (size - rect.size).max(Vector2.ZERO))
			var home := rect.position
			var step := 0
			while step < 12 and taken.any(func(t: Rect2) -> bool: return t.intersects(rect)):
				step += 1
				rect.position = home + Vector2(0, (step + 1) / 2 * label.size.y * (1.0 if step % 2 == 1 else -1.0))
			label.position = rect.position
			taken.append(rect)
	queue_redraw()
	_marks.queue_redraw()


func world_to_local(p: Vector2) -> Vector2:
	return p.rotated(_turn) * _scale + _offset


func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Road points in world coordinates: from the live surface when it is loaded, otherwise estimated from the data.
func _road_points(road: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if OpenSurface.active != null:
		for p in OpenSurface.active.layout.road(str(road["id"]))["points"]:
			out.append(Vector2(p.x, p.z))
		return out
	for p in road["points"]:
		if p is Dictionary:
			out.append(Vector2(86.8 + float(p["strip"][0]), 14.0 + float(p["strip"][1])))
		else:
			out.append(_v(p))
	return out


## The original forest road and the village at its end (they live in the region data, not in openworld.json).
func _forest_road() -> PackedVector2Array:
	var out := PackedVector2Array()
	var def := DataDB.region_def(str(_data["region"]))
	if not def.has("strip"):
		return out
	var x := 0.0
	while x <= float(def["strip"]["village_x"]):
		if OpenSurface.active != null:
			var strip := OpenSurface.active.layout.strip
			var w := strip.road_world(x, 0.0)
			out.append(Vector2(w.x, w.z))
		else:
			out.append(Vector2(86.8 + x, 14.0))
		x += 17.0
	return out


func _draw() -> void:
	if _data.is_empty():
		return
	var b: Array = _data["bounds"]
	draw_set_transform(_offset, _turn, Vector2.ONE * _scale)
	draw_rect(Rect2(b[0], b[1], float(b[2]) - float(b[0]), float(b[3]) - float(b[1])), LAND)
	for f in _data["forests"]:
		draw_circle(_v(f["c"]), float(f["r"]) * 0.9, FOREST)
	draw_circle(_v(_data["fen"]["c"]), float(_data["fen"]["r"]) * 0.85, FEN)
	for r in _data["rough"]:
		draw_circle(_v(r["c"]), float(r["r"]) * 0.55, Color(ROCK, 0.45))
	for m in _data["mountains"]:
		var c := _v(m["c"])
		var r := float(m["r"])
		var h := float(m["h"])
		draw_circle(c, r * 0.62, Color(ROCK, clampf(h / 130.0, 0.2, 0.8)))
		if h > 70.0:
			draw_circle(c, r * 0.24, Color(SNOW, 0.8))
	var coast := PackedVector2Array()
	for c in _data["coast"]:
		coast.append(Vector2(float(c[1]), clampf(float(c[0]), float(b[1]), float(b[3]))))
	coast.append(Vector2(float(b[2]), float(b[3])))
	coast.append(Vector2(float(b[2]), float(b[1])))
	draw_colored_polygon(coast, WATER)
	for l in _data["lakes"]:
		draw_circle(_v(l["c"]), float(l["r"]), WATER)
	for r in _data["rivers"]:
		var pts := PackedVector2Array()
		for p in r["points"]:
			pts.append(_v(p))
		draw_polyline(pts, WATER, float(r["width"]) * 2.2)
	for road in _data["roads"]:
		var pts := _road_points(road)
		if pts.size() > 1:
			draw_polyline(pts, ROAD, 7.0 if str(road["kind"]) == "road" else 4.5)
	var main := _forest_road()
	if main.size() > 1:
		draw_polyline(main, ROAD, 7.0)
		draw_arc(main[main.size() - 1], 24.0, 0.0, TAU, 24, Noir.TEXT, 5.0)
	for s in _data["structures"]:
		var c := _v(s["at"])
		match str(s["kind"]):
			"capital", "stronghold":
				draw_arc(c, float(s["radius"]), 0.0, TAU, 32, Noir.TEXT, 5.0)
			"watchtower", "ruined_tower", "citadel":
				draw_rect(Rect2(c - Vector2(8, 8), Vector2(16, 16)), Noir.TEXT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _cover != null:
		var g := Exploration.grid(Exploration.OPEN)
		var lo: Vector2 = g["min"]
		var cell: float = g["cell"]
		draw_set_transform(_offset, _turn, Vector2.ONE * _scale)
		draw_texture_rect(_cover, Rect2(lo, Vector2(g["w"], g["h"]) * cell), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_player() -> void:
	if not show_player:
		return
	var pp := world_to_local(Vector2(player_pos.x, player_pos.z))
	var dir := player_dir.rotated(_turn).normalized() if player_dir.length() > 0.001 else Vector2.UP
	var tri := PackedVector2Array([pp + dir * 11.0, pp + dir.rotated(2.5) * 8.0, pp + dir.rotated(-2.5) * 8.0])
	_marks.draw_colored_polygon(tri, Noir.ACCENT)
	_marks.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0, 0, 0, 0.8), 1.5)
