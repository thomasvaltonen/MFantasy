class_name Flipbook
extends MeshInstance3D
## An animated effect from a 4x4 sprite sheet (assets/vfx/<sheet>.png). Faces the camera unless laid on the floor.

const GRID := 4
const FOOT := 0.375   ## standing sheets put their ground line 224 px down a 256 px cell

var fps := 14.0
var loop := true
var hold_last := false   ## a one-shot that stays on its last frame instead of freeing itself
var material: StandardMaterial3D
var _t := 0.0


## Adds a flipbook to `parent`. A one-shot frees itself after its last frame.
static func spawn(parent: Node, sheet: String, size: float, p_loop := true, p_fps := 14.0) -> Flipbook:
	var f := Flipbook.new()
	f.setup(sheet, Vector2(size, size), p_loop, p_fps)
	parent.add_child(f)
	return f


## A one-shot at a point in the world.
static func once(parent: Node, sheet: String, size: float, at: Vector3, p_fps := 20.0) -> Flipbook:
	var f := spawn(parent, sheet, size, false, p_fps)
	f.global_position = at
	return f


## Puts the sheet's ground line at the node's origin, so it stands on the floor it is placed on.
func stand() -> Flipbook:
	var quad := mesh as QuadMesh
	quad.center_offset = Vector3(0, quad.size.y * FOOT, 0)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y   # upright: tipping back toward a high camera lifts it off the floor
	return self


## Lays the sheet flat as a square of `side` metres, each vertex at `height.call(point)` (relative to the node).
func drape(side: float, height: Callable, cells := 10) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in cells:
		for x in cells:
			for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var uv := Vector2(x + corner.x, z + corner.y) / float(cells)
				var at := Vector3((uv.x - 0.5) * side, 0, (uv.y - 0.5) * side)
				at.y = height.call(at)
				st.set_uv(uv)
				st.add_vertex(at)
	mesh = st.commit()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED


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
		if hold_last:
			frame = GRID * GRID - 1
		elif not loop:
			queue_free()
			return
		else:
			frame %= GRID * GRID
	material.uv1_offset = Vector3(float(frame % GRID) / GRID, floorf(float(frame) / GRID) / GRID, 0.0)
