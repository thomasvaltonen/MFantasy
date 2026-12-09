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


func set_tint(tint: Color) -> void:
	_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))


func set_progress(p: float) -> void:
	_mat.set_shader_parameter("progress", clampf(p, 0.0, 1.0))


func set_strength(s: float) -> void:
	_mat.set_shader_parameter("strength", clampf(s, 0.0, 1.0))



## Muotoilee alueen lattian mukaan (epätasainen maa ei peitä merkkiä): renkaittain jaettu pinta, jonka korkeudet mitataan säteillä.
## Kutsutaan, kun solmu on puussa ja paikallaan.
func drape(half_angle: float, radius: float, lift := 0.18) -> void:
	var space := get_world_3d().direct_space_state
	var rings := 9
	var seg := 32
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	var base := global_transform
	var last := PackedFloat32Array()
	last.resize(seg + 1)   # edellisen renkaan korkeus samalla säteen suunnalla
	for r in rings + 1:
		var d := radius * float(r) / rings
		for i in seg + 1:
			var a := lerpf(-half_angle, half_angle, float(i) / seg)
			var local := Vector3(sin(a) * d, 0.0, -cos(a) * d)
			var at := base * local
			var from_y := last[i] + 0.9   # säde läheltä edellistä korkeutta: seinän laelle ei kiivetä
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, base.origin.y + from_y, at.z), at + Vector3(0, last[i] - 2.5, 0), 1))
			if not hit.is_empty():
				last[i] = (hit["position"] as Vector3).y - base.origin.y
			local.y = last[i] + lift
			verts.append(local)
	for r in rings:
		for i in seg:
			var a0 := r * (seg + 1) + i
			var a1 := a0 + seg + 1
			idx.append_array([a0, a1, a1 + 1, a0, a1 + 1, a0 + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh = m
