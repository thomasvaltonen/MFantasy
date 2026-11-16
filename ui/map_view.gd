class_name MapView
extends Control
## Alueen kartta ylhäältä päin: salit, käytävät, kuilut ja siirtymät. Pelaajan merkki näytetään.

var def: Dictionary = {}
var player_pos := Vector3.ZERO
var player_yaw := 0.0
var gates: Array = []   # {pos: Vector2, open: bool}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _map_rect() -> Rect2:
	var b: Dictionary = def["cave"]["bounds"]
	var mn := Vector2(float(b["min"][0]), float(b["min"][2]))
	var mx := Vector2(float(b["max"][0]), float(b["max"][2]))
	return Rect2(mn, mx - mn)


func _draw() -> void:
	if def.is_empty():
		return
	var wr := _map_rect()
	var pad := 28.0
	var avail := size - Vector2(pad, pad) * 2.0
	var sc := minf(avail.x / wr.size.x, avail.y / wr.size.y)
	var off := (size - wr.size * sc) * 0.5
	var tp := func(x: float, z: float) -> Vector2: return off + (Vector2(x, z) - wr.position) * sc
	var cave: Dictionary = def["cave"]
	var rock := Color(0.55, 0.5, 0.42, 0.9)
	var hole := Color(0.04, 0.035, 0.03, 1.0)
	draw_rect(Rect2(off, wr.size * sc), Color(0.06, 0.05, 0.04, 0.5), true)
	if float(cave.get("ground_y", 1000.0)) < 900.0:
		pass
	for t in cave.get("tubes", []):
		var pts := PackedVector2Array()
		var rad := 0.0
		for i in t["points"].size():
			pts.append(tp.call(float(t["points"][i][0]), float(t["points"][i][2])))
			rad = maxf(rad, float(t["radius"][i]))
		draw_polyline(pts, rock, maxf(2.0, rad * 2.0 * sc), true)
	for h in cave.get("halls", []):
		_ellipse(tp.call(float(h["center"][0]), float(h["center"][2])), Vector2(float(h["radii"][0]), float(h["radii"][2])) * sc, rock)
	for p in cave.get("pits", []):
		_ellipse(tp.call(float(p["center"][0]), float(p["center"][2])), Vector2(float(p["radii"][0]), float(p["radii"][2])) * sc, hole)
	for s in cave.get("solids", []):
		_ellipse(tp.call(float(s["center"][0]), float(s["center"][2])), Vector2(float(s["radii"][0]), float(s["radii"][2])) * sc, Color(0.3, 0.26, 0.22, 1.0))
	for g in gates:
		var gp: Vector2 = tp.call(g["pos"].x, g["pos"].y)
		draw_circle(gp, 6.0, Color(0.9, 0.8, 0.4) if g["open"] else Color(0.7, 0.3, 0.25))
		draw_arc(gp, 9.0, 0.0, TAU, 20, Color(0, 0, 0, 0.7), 1.5)
	var pp: Vector2 = tp.call(player_pos.x, player_pos.z)
	var dir := Vector2(sin(player_yaw), cos(player_yaw))
	var tri := PackedVector2Array([pp + dir * 10.0, pp + dir.rotated(2.5) * 7.0, pp + dir.rotated(-2.5) * 7.0])
	draw_colored_polygon(tri, Color(0.5, 1.0, 0.6))


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)
