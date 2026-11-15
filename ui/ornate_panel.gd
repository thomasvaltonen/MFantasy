class_name OrnatePanel
extends PanelContainer
## Keskiaikaistyylinen paneeli: pergamenttinen vinjetti, kaksoisreunus, kulmakoristeet ja yläkoriste.

static var _grad_tex: GradientTexture2D


func _ready() -> void:
	var margin := StyleBoxEmpty.new()
	margin.set_content_margin_all(30)
	add_theme_stylebox_override("panel", margin)
	resized.connect(queue_redraw)


static func _bg() -> GradientTexture2D:
	if _grad_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.19, 0.13, 0.085), Color(0.085, 0.062, 0.045), Color(0.03, 0.024, 0.02)])
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		_grad_tex = GradientTexture2D.new()
		_grad_tex.gradient = g
		_grad_tex.fill = GradientTexture2D.FILL_RADIAL
		_grad_tex.fill_from = Vector2(0.5, 0.4)
		_grad_tex.fill_to = Vector2(1.0, 1.05)
		_grad_tex.width = 256
		_grad_tex.height = 256
	return _grad_tex


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_texture_rect(_bg(), r, false)
	draw_rect(r.grow(-1.0), Color(0.05, 0.03, 0.02), false, 3.0)
	draw_rect(r.grow(-3.0), UiStyle.BRONZE.darkened(0.2), false, 2.0)
	draw_rect(r.grow(-11.0), UiStyle.BRONZE.darkened(0.45), false, 1.0)
	# Kulmakoristeet
	var gold := UiStyle.GOLD
	for c in [Vector2(0, 0), Vector2(size.x, 0), Vector2(0, size.y), Vector2(size.x, size.y)]:
		var sx := 1.0 if c.x < 1.0 else -1.0
		var sy := 1.0 if c.y < 1.0 else -1.0
		var o: Vector2 = c + Vector2(11.0 * sx, 11.0 * sy)
		draw_line(o, o + Vector2(34.0 * sx, 0), gold, 2.0)
		draw_line(o, o + Vector2(0, 34.0 * sy), gold, 2.0)
		_diamond(o, 7.0, gold)
		_diamond(o + Vector2(16.0 * sx, 16.0 * sy), 3.0, gold.darkened(0.2))
	# Yläkoriste
	var cx := size.x * 0.5
	var y := 3.0
	_diamond(Vector2(cx, y), 9.0, gold)
	_diamond(Vector2(cx, y), 4.0, Color(0.05, 0.03, 0.02))
	draw_line(Vector2(cx - 150.0, y), Vector2(cx - 16.0, y), gold, 2.0)
	draw_line(Vector2(cx + 16.0, y), Vector2(cx + 150.0, y), gold, 2.0)
	_diamond(Vector2(cx - 160.0, y), 4.0, gold)
	_diamond(Vector2(cx + 160.0, y), 4.0, gold)


func _diamond(p: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), col)
