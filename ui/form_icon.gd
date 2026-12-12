class_name FormIcon
extends Control
## Muodon ikoni evoluutiopuuhun: kuva (assets/ui/form_icons/<muoto>.png, leivottu työkalulla debug/shots/bake_form_icons.tscn) kahdeksankulmaisen
## solmun sisällä. Koko hahmo näytetään vain isoissa ruuduissa (nykyinen ja valittu muoto); puussa on ikoni (käyttäjän linja 3.12.).

var form_id := ""
var chamfer := 0.26   ## sama viisto kuin puun solmulla
var tint := Color.WHITE

static var _tex: Dictionary = {}


func _init(p_id: String = "", p_size: float = 96.0) -> void:
	form_id = p_id
	custom_minimum_size = Vector2(p_size, p_size)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func texture_for(id: String) -> Texture2D:
	if not _tex.has(id):
		var path := "res://assets/ui/form_icons/%s.png" % id
		_tex[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[id]


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := s * chamfer
	var pts := PackedVector2Array([Vector2(c, 0), Vector2(s - c, 0), Vector2(s, c), Vector2(s, s - c), Vector2(s - c, s), Vector2(c, s), Vector2(0, s - c), Vector2(0, c)])
	# himmeä hehku taustalla erottaa hahmon tummasta solmusta
	draw_circle(Vector2(s, s) * 0.5, s * 0.42, Color(0.32, 0.22, 0.12, 0.35))
	var tex := texture_for(form_id)
	if tex == null:
		return
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / s)
	draw_colored_polygon(pts, tint, uvs, tex)
