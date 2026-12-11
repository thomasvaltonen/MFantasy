class_name HurtEdge
extends Control
## A red wash on the side of the screen the blow came from; stronger for a bigger share of health lost.

const FADE := 0.7

var _marks: Array = []   ## {angle, strength, t}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Fx.hurt.connect(_on_hurt)
	Fx.incoming.connect(_on_incoming)


func _on_hurt(toward: Vector3, frac: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_marks.append({"angle": screen_angle(cam.global_transform.basis, toward), "strength": clampf(0.35 + frac * 2.0, 0.35, 0.85), "t": 0.0})
	set_process(true)


func _on_incoming(toward: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_marks.append({"angle": screen_angle(cam.global_transform.basis, toward), "strength": 0.6, "t": 0.0, "tint": Color(0.95, 0.6, 0.1)})
	set_process(true)


## 0 = ahead (top of the screen), PI/2 = right, PI = behind (bottom).
static func screen_angle(cam: Basis, toward: Vector3) -> float:
	var right := Vector3(cam.x.x, 0.0, cam.x.z).normalized()   # the camera's tilt does not matter, only its heading
	var ahead := Vector3.UP.cross(right)
	return atan2(toward.dot(right), toward.dot(ahead))


func _process(delta: float) -> void:
	for m in _marks:
		m["t"] += delta
	_marks = _marks.filter(func(m: Dictionary) -> bool: return float(m["t"]) < FADE)
	queue_redraw()
	if _marks.is_empty():
		set_process(false)


func _draw() -> void:
	var half := size * 0.5
	for m in _marks:
		var alpha: float = float(m["strength"]) * (1.0 - float(m["t"]) / FADE)
		var tint: Color = m.get("tint", Color(0.75, 0.04, 0.02))
		var steps := 12
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in steps + 1:
			var a: float = float(m["angle"]) + (float(i) / steps - 0.5) * 1.4
			var dir := Vector2(sin(a), -cos(a))
			var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))   # to the screen edge
			outer.append(half + dir * reach * 1.05)
			inner.append(half + dir * reach * 0.72)
		for i in steps:
			var fade_a := sin(PI * i / steps)
			var fade_b := sin(PI * (i + 1) / steps)
			draw_polygon(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]),
				PackedColorArray([Color(tint, alpha * fade_a), Color(tint, alpha * fade_b), Color(tint, 0.0), Color(tint, 0.0)]))
