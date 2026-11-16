class_name AttackZone
extends MeshInstance3D
## Maahan piirtyvä vaara-alue vihollisen iskun ennakkovaroituksen ajaksi. Täyttyy ennakkovaroituksen edetessä.
## Muoto vastaa todellista osumaa: etäisyys <= säde ja kulma eteen alle puolikulman.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float progress = 0.0;
uniform float radius = 2.0;
uniform float strength = 1.0;
uniform vec3 tint = vec3(1.0, 0.18, 0.08);
varying float r;
void vertex() { r = length(VERTEX.xz); }
void fragment() {
	float fill = progress * radius;
	float a = 0.16;
	if (r < fill) { a += 0.34; }
	float edge = smoothstep(radius - 0.12, radius, r);
	a += edge * (0.35 + 0.3 * progress);
	float front = 1.0 - smoothstep(0.0, 0.1, abs(r - fill));
	a += front * 0.35;
	ALBEDO = mix(tint, vec3(1.0, 0.75, 0.3), progress * progress);
	ALPHA = clamp(a, 0.0, 0.85) * strength;
}
"""

static var _shader: Shader
var _mat: ShaderMaterial


static func create(radius: float, half_angle: float) -> AttackZone:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var z := AttackZone.new()
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.append(Vector3.ZERO)
	var seg := 28
	for i in seg + 1:
		var a := lerpf(-half_angle, half_angle, float(i) / seg)
		verts.append(Vector3(sin(a) * radius, 0.0, -cos(a) * radius))
	for i in seg:
		idx.append_array([0, i + 1, i + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	z.mesh = mesh
	z._mat = ShaderMaterial.new()
	z._mat.shader = _shader
	z._mat.set_shader_parameter("radius", radius)
	z._mat.render_priority = 5
	z.material_override = z._mat
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return z


func set_progress(p: float) -> void:
	_mat.set_shader_parameter("progress", clampf(p, 0.0, 1.0))


func set_strength(s: float) -> void:
	_mat.set_shader_parameter("strength", clampf(s, 0.0, 1.0))


## Iskun osumatehoste: alue välähtää täyteen ja himmenee nopeasti.
static func flash(parent: Node, pos: Vector3, yaw: float, radius: float, half_angle: float) -> void:
	var z := AttackZone.create(radius, half_angle)
	parent.add_child(z)
	z.top_level = true
	z.global_position = pos + Vector3(0, 0.07, 0)
	z.rotation.y = yaw
	z.set_progress(1.0)
	var tw := z.create_tween()
	tw.tween_method(z.set_strength, 1.0, 0.0, 0.28)
	tw.tween_callback(z.queue_free)
