class_name Crosshair
extends Control
## Tähtäin ruudun keskellä. Muuttuu punertavaksi, kun kohteena on vihollinen.

var hot := false:
	set(v):
		if v != hot:
			hot = v
			queue_redraw()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var c := get_viewport_rect().size * 0.5
	var col := Color(1.0, 0.45, 0.3, 0.95) if hot else Color(0.95, 0.88, 0.7, 0.65)
	var shadow := Color(0, 0, 0, 0.6)
	var rad := 11.0 if hot else 9.0
	draw_arc(c, rad + 1.0, 0, TAU, 32, shadow, 3.0)
	draw_arc(c, rad, 0, TAU, 32, col, 1.6)
	draw_circle(c, 2.4, shadow)
	draw_circle(c, 1.6, col)
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * (rad + 3.0), c + d * (rad + 8.0), shadow, 3.0)
		draw_line(c + d * (rad + 3.0), c + d * (rad + 8.0), col, 1.4)
