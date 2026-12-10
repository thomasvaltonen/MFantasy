class_name PreyMist
extends MeshInstance3D
## Predator's sight: a soft red haze on a creature, drawn through rock, that fades away.


static func show_on(target: Node3D, body_radius: float, body_height: float, seconds: float) -> void:
	var mist := PreyMist.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(maxf(body_radius * 3.0, 0.9), maxf(body_height * 1.3, 0.9))
	mist.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.disable_fog = true
	mat.render_priority = 10
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = g
	mat.albedo_texture = soft
	mat.albedo_color = Color(0.9, 0.08, 0.06, 0.0)
	mist.material_override = mat
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(mist)
	mist.position = Vector3(0, body_height * 0.5, 0)
	var tw := mist.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.65, 0.5)
	tw.tween_interval(maxf(seconds - 1.7, 0.1))
	tw.tween_property(mat, "albedo_color:a", 0.0, 1.2)
	tw.tween_callback(mist.queue_free)
