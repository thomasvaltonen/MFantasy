class_name RootFx
extends Flipbook
## Roots bursting from the ground around a held creature: grow once, writhe while it holds, wither.

const GROW := 5          ## first frames of the sheet
const WRITHE := 6
const WITHER := 5
const RATE := 14.0
const WRITHE_RATE := 8.0
const GROUND := 40.0 / 512.0   ## ground line, as a share of the cell height from its bottom

var seconds := 3.0
var reach := 0.4         ## the held creature's body radius
var frame := 0
var _lift := 0.0


static func hold(target: Node3D, body_radius: float, p_seconds: float) -> void:
	for c in target.get_children():
		if c is RootFx:
			c.queue_free()   # a new hold replaces the old roots
	var fx := RootFx.new()
	fx.seconds = p_seconds
	fx.reach = body_radius
	var size := maxf(body_radius * 6.0, 2.2)
	fx.setup("roots", Vector2(size, size), true, RATE)
	fx.material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	fx.material.albedo_color = Color(0.55, 0.68, 0.5)   # unlit, the bark would glow like fire
	fx._lift = size * (0.5 - GROUND)
	fx.position = Vector3(0, fx._lift, 0)
	target.add_child(fx)
	fx._show(0)


func _process(delta: float) -> void:
	_t += delta
	var grown := GROW / RATE
	var wither_at := maxf(seconds - WITHER / RATE, grown)
	if _t >= wither_at + WITHER / RATE:
		queue_free()
		return
	if _t < grown:
		_show(int(_t * RATE))
	elif _t < wither_at:
		_show(GROW + int((_t - grown) * WRITHE_RATE) % WRITHE)
	else:
		_show(GROW + WRITHE + mini(int((_t - wither_at) * RATE), WITHER - 1))
	# drawn just in front of the body, so the creature does not swallow them
	var cam := get_viewport().get_camera_3d()
	var host := get_parent() as Node3D
	if cam != null and host != null:
		var to := cam.global_position - host.global_position
		to.y = 0.0
		global_position = host.global_position + to.normalized() * reach + Vector3(0, _lift, 0)


func _show(i: int) -> void:
	frame = i
	material.uv1_offset = Vector3(float(i % GRID) / GRID, floorf(float(i) / GRID) / GRID, 0.0)
