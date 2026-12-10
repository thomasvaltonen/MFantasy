class_name DamageNumber
extends RefCounted
## Leijuva vahinkoluku maailmassa. kind: hit | heavy | sneak | taken | avoid


static func spawn(parent: Node, pos: Vector3, text: String, kind: String) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var size := 56
	var color := Color(1.0, 0.95, 0.75)
	match kind:
		"heavy":
			size = 74
			color = Color(1.0, 0.65, 0.2)
		"sneak":
			size = 88
			color = Color(1.0, 0.85, 0.25)
			text += "!"
		"taken":
			size = 66
			color = Color(1.0, 0.25, 0.2)
		"heal":
			size = 58
			color = Color(0.5, 1.0, 0.45)
		"avoid":
			size = 46
			color = Color(0.6, 0.85, 1.0)
	var l := Label3D.new()
	l.text = text
	l.font = UiStyle.font()
	l.font_size = size
	l.pixel_size = 0.0042
	l.outline_size = 16
	l.outline_modulate = Color(0, 0, 0, 0.95)
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	parent.add_child(l)
	var jitter := Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.2, 0.2))
	l.global_position = pos + jitter
	l.scale = Vector3.ONE * 0.5
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position:y", l.global_position.y + 1.2, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.tween_callback(l.queue_free)


static func fmt(amount: float) -> String:
	return str(maxi(1, int(roundf(amount))))
