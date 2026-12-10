class_name Flipbook
extends MeshInstance3D
## An animated effect from a 4x4 sprite sheet (assets/vfx/<sheet>.png), always facing the camera.

const GRID := 4

var fps := 14.0
var loop := true
var material: StandardMaterial3D
var _t := 0.0


## Adds a flipbook to `parent`. A one-shot frees itself after its last frame.
static func spawn(parent: Node, sheet: String, size: float, p_loop := true, p_fps := 14.0) -> Flipbook:
	var f := Flipbook.new()
	f.setup(sheet, Vector2(size, size), p_loop, p_fps)
	parent.add_child(f)
	return f


func setup(sheet: String, size: Vector2, p_loop: bool, p_fps: float) -> void:
	loop = p_loop
	fps = p_fps
	var quad := QuadMesh.new()
	quad.size = size
	mesh = quad
	material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.albedo_texture = load("res://assets/vfx/%s.png" % sheet)
	material.uv1_scale = Vector3(1.0 / GRID, 1.0 / GRID, 1.0)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_t += delta
	var frame := int(_t * fps)
	if frame >= GRID * GRID:
		if not loop:
			queue_free()
			return
		frame %= GRID * GRID
	material.uv1_offset = Vector3(float(frame % GRID) / GRID, floorf(float(frame) / GRID) / GRID, 0.0)
