class_name SkillIcon
extends Control
## Taidon ikoni: kuva (assets/ui/skill_icons, kartoitus data/skill_icons.json) kahdeksankulmaisessa kehyksessä. Ilman kuvaa piirtyy tyhjä kehys.

const CHAMFER := 0.14
var skill_id := ""
var dim := false   # himmennys (esim. lukittu)

static var _map: Dictionary = {}
static var _tex: Dictionary = {}


func _init(p_id: String = "", p_size: float = 56.0) -> void:
	skill_id = p_id
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Taidon kuva tai null, jos kartoitusta ei ole.
static func texture_for(id: String) -> Texture2D:
	if _map.is_empty():
		_map = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_icons.json"))["icons"]
	if not _tex.has(id):
		var path := "res://assets/ui/skill_icons/%s.png" % (str(_map[id]) if _map.has(id) else id)   # ilman kartoitusta kuva haetaan tunnuksella (uudet taidot)
		_tex[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[id]


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		s = custom_minimum_size.x
	var c := s * CHAMFER
	var pts := PackedVector2Array([Vector2(c, 0), Vector2(s - c, 0), Vector2(s, c), Vector2(s, s - c), Vector2(s - c, s), Vector2(c, s), Vector2(0, s - c), Vector2(0, c)])
	var tex := texture_for(skill_id)
	if tex != null:
		var uvs := PackedVector2Array()
		for p in pts:
			uvs.append(p / s)
		draw_colored_polygon(pts, Color(1, 1, 1, 0.45 if dim else 1.0), uvs, tex)
	else:
		draw_colored_polygon(pts, Color(0.09, 0.07, 0.05))
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Color(0, 0, 0, 0.7), 4.0)
	draw_polyline(closed, Noir.LINE if not dim else Noir.LINE_D, 2.0)
