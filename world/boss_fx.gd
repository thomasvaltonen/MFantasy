class_name BossFx
extends Node3D
## Pomon iskun näkyvä jälki: pölypilvi ja irti sinkoutuvat kivenlastut. Poistaa itsensä.


static func impact(parent: Node, at: Vector3, radius: float) -> void:
	var fx := BossFx.new()
	parent.add_child(fx)
	fx.global_position = at
	fx._dust(radius)
	fx._debris(radius)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.35)
	light.light_energy = 0.75
	light.omni_range = radius * 1.8
	light.position.y = 1.0
	fx.add_child(light)
	fx.create_tween().tween_property(light, "light_energy", 0.0, 0.5)
	fx.get_tree().create_timer(2.2, false).timeout.connect(fx.queue_free)


## Pöly leviää maata pitkin ja haihtuu; kivet lentävät omassa hiukkasjärjestelmässään.
func _dust(radius: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = clampi(int(radius * 4.0), 12, 42)
	p.lifetime = 1.25
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_radius = radius * 0.78
	p.emission_ring_inner_radius = radius * 0.18
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.12
	p.direction = Vector3.UP
	p.spread = 84.0
	p.initial_velocity_min = 0.85
	p.initial_velocity_max = 2.8
	p.gravity = Vector3(0, -0.75, 0)
	p.radial_accel_min = 2.0
	p.radial_accel_max = 4.0
	p.angle_min = -14.0
	p.angle_max = 14.0
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.15
	p.position.y = 0.26

	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.45))
	growth.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = growth

	var fade := Gradient.new()
	fade.set_color(0, Color(0.8, 0.73, 0.65, 0.0))
	fade.add_point(0.13, Color(0.8, 0.73, 0.65, 0.53))
	fade.add_point(0.55, Color(0.7, 0.63, 0.57, 0.18))
	fade.set_color(fade.get_point_count() - 1, Color(0.63, 0.57, 0.51, 0.0))
	p.color_ramp = fade

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = preload("res://assets/vfx/impact_dust.png")
	var quad := QuadMesh.new()
	quad.size = Vector2(1.75, 1.65)
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true


func _debris(radius: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = clampi(int(radius * 3.0), 8, 22)
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_radius = radius * 0.55
	p.emission_ring_inner_radius = radius * 0.25
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -14.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var m := SphereMesh.new()
	m.radius = 0.075
	m.height = 0.09
	m.radial_segments = 5
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.39, 0.34, 0.30)
	mat.roughness = 1.0
	m.material = mat
	p.mesh = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
