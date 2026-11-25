class_name ItemIcon
extends Control
## Esineen ikoni piirrettynä vektoreilla: muoto kertoo tyypin, väri tason ja esineen. Käytössä inventaariossa, arkussa ja repussa.

var item_id := ""
var tier_border := true


func _init(p_id: String = "", p_size: float = 56.0) -> void:
	item_id = p_id
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static var _map: Dictionary = {}
static var _tex: Dictionary = {}


## Esineen valmis kuva (data/item_icons.json) tai null: silloin ikoni piirretään vektoreilla.
static func texture_for(id: String) -> Texture2D:
	if _map.is_empty():
		_map = JSON.parse_string(FileAccess.get_file_as_string("res://data/item_icons.json"))["icons"]
	if not _tex.has(id):
		var path := "res://assets/ui/item_icons/%s.png" % id   # kuva haetaan tunnuksella (kartoitus ei pakollinen: uudet esineet piirtyvät vektoreilla, kunnes kuva tulee)
		_tex[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[id]


static func visual_of(id: String) -> Dictionary:
	if DataDB.equipment["items"].has(id):
		return DataDB.equipment["items"][id]["visual"]
	return DataDB.equipment["consumables"].get(id, {"kind": "crystal", "color": [0.7, 0.7, 0.7]})


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		s = custom_minimum_size.x
	var vis := visual_of(item_id)
	var c := Color(vis["color"][0], vis["color"][1], vis["color"][2])
	var dark := c.darkened(0.45)
	var light := c.lightened(0.35)
	var tier_col := Color(0.3, 0.26, 0.22)
	if DataDB.equipment["items"].has(item_id):
		tier_col = [Color(0.72, 0.68, 0.6), Color(0.45, 0.78, 1.0), Color(1.0, 0.75, 0.3)][clampi(int(DataDB.equipment["items"][item_id]["tier"]) - 1, 0, 2)]
	draw_rect(Rect2(Vector2.ZERO, Vector2(s, s)), Color(0.06, 0.05, 0.04, 0.9))
	if tier_border:
		draw_rect(Rect2(Vector2(1, 1), Vector2(s - 2, s - 2)), tier_col, false, 2.0)
	var tex := texture_for(item_id)
	if tex != null:
		var pad := s * 0.08
		draw_texture_rect(tex, Rect2(Vector2(pad, pad), Vector2(s - 2.0 * pad, s - 2.0 * pad)), false)
		return
	var u := s / 56.0
	var p := func(x: float, y: float) -> Vector2: return Vector2(x, y) * u
	match str(vis["kind"]):
		"helm":
			draw_colored_polygon(PackedVector2Array([p.call(12, 38), p.call(14, 24), p.call(22, 14), p.call(34, 14), p.call(42, 24), p.call(44, 38), p.call(38, 36), p.call(18, 36)]), c)
			draw_rect(Rect2(p.call(12, 36), Vector2(32, 6) * u), dark)
			if vis.get("crest", false):
				draw_colored_polygon(PackedVector2Array([p.call(14, 24), p.call(8, 10), p.call(20, 18)]), light)
				draw_colored_polygon(PackedVector2Array([p.call(42, 24), p.call(48, 10), p.call(36, 18)]), light)
		"hood":
			draw_colored_polygon(PackedVector2Array([p.call(28, 8), p.call(46, 40), p.call(38, 46), p.call(18, 46), p.call(10, 40)]), c)
			draw_colored_polygon(PackedVector2Array([p.call(28, 22), p.call(36, 38), p.call(20, 38)]), Color(0, 0, 0, 0.8))
		"plate":
			draw_colored_polygon(PackedVector2Array([p.call(14, 10), p.call(42, 10), p.call(46, 20), p.call(40, 46), p.call(16, 46), p.call(10, 20)]), c)
			draw_line(p.call(28, 10), p.call(28, 46), dark, 2.0 * u)
			if vis.get("scales", false):
				for r in 3:
					for k in 3:
						draw_arc(p.call(20 + k * 8, 22 + r * 8), 4.0 * u, 0.0, PI, 8, light, 1.5 * u)
		"cloak":
			draw_colored_polygon(PackedVector2Array([p.call(20, 8), p.call(36, 8), p.call(50, 48), p.call(6, 48)]), c)
			draw_colored_polygon(PackedVector2Array([p.call(20, 8), p.call(36, 8), p.call(32, 18), p.call(24, 18)]), light)
		"wraps", "wraps_feet":
			for i in 4:
				draw_rect(Rect2(p.call(12, 12 + i * 9), Vector2(32, 6) * u), c if i % 2 == 0 else dark)
		"gauntlets":
			draw_rect(Rect2(p.call(16, 8), Vector2(24, 14) * u), dark)
			draw_rect(Rect2(p.call(12, 22), Vector2(32, 22) * u), c)
			for i in 4:
				draw_rect(Rect2(p.call(14 + i * 7, 40), Vector2(5, 10) * u), light)
		"boots":
			draw_colored_polygon(PackedVector2Array([p.call(16, 8), p.call(32, 8), p.call(34, 32), p.call(48, 38), p.call(48, 48), p.call(14, 48)]), c)
			draw_rect(Rect2(p.call(14, 44), Vector2(34, 4) * u), dark)
		"charm":
			draw_line(p.call(28, 4), p.call(28, 20), Color(0.5, 0.4, 0.3), 2.0 * u)
			if str(vis.get("shape", "gem")) == "tooth":
				draw_colored_polygon(PackedVector2Array([p.call(20, 20), p.call(36, 20), p.call(32, 48), p.call(24, 48)]), c)
			else:
				draw_colored_polygon(PackedVector2Array([p.call(28, 20), p.call(40, 32), p.call(28, 48), p.call(16, 32)]), c)
				draw_colored_polygon(PackedVector2Array([p.call(28, 20), p.call(34, 32), p.call(28, 40), p.call(22, 32)]), light)
		"ring":
			draw_arc(p.call(28, 30), 14.0 * u, 0.0, TAU, 24, c, 5.0 * u)
			draw_circle(p.call(28, 14), 4.5 * u, light)
		"belt":
			draw_rect(Rect2(p.call(6, 22), Vector2(44, 12) * u), c)
			draw_rect(Rect2(p.call(22, 19), Vector2(12, 18) * u), light)
			draw_rect(Rect2(p.call(25, 23), Vector2(6, 10) * u), dark)
		"weapon":
			draw_line(p.call(12, 46), p.call(40, 14), c, 5.0 * u)
			draw_line(p.call(40, 14), p.call(46, 8), light, 3.0 * u)
			draw_line(p.call(18, 38), p.call(26, 46), dark, 4.0 * u)
		"mushroom":
			draw_rect(Rect2(p.call(24, 28), Vector2(8, 18) * u), Color(0.85, 0.88, 0.85))
			draw_colored_polygon(PackedVector2Array([p.call(10, 30), p.call(14, 18), p.call(28, 12), p.call(42, 18), p.call(46, 30)]), c)
		"meat":
			draw_colored_polygon(PackedVector2Array([p.call(12, 26), p.call(24, 14), p.call(40, 18), p.call(46, 32), p.call(34, 44), p.call(18, 40)]), c)
			draw_line(p.call(40, 18), p.call(50, 10), Color(0.92, 0.9, 0.8), 3.0 * u)
		_:
			draw_colored_polygon(PackedVector2Array([p.call(28, 8), p.call(40, 30), p.call(32, 48), p.call(22, 48), p.call(14, 30)]), c)
			draw_colored_polygon(PackedVector2Array([p.call(28, 8), p.call(34, 28), p.call(28, 44), p.call(22, 28)]), light)
