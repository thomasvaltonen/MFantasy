class_name BossFx
extends Node3D
## Pomon iskun näkyvä jälki: laajeneva maarengas, pölypilvi ja irti sinkoutuvat kivet. Poistaa itsensä.


static func impact(parent: Node, at: Vector3, radius: float) -> void:
	var fx := BossFx.new()
	parent.add_child(fx)
	fx.global_position = at
	fx._ring(radius)
	fx._burst(int(40 + radius * 8), 0.09, Color(0.62, 0.55, 0.45, 1.0), radius, 2.5, 6.0, 1.1)
	fx._burst(int(10 + radius * 3), 0.22, Color(0.34, 0.31, 0.28, 1.0), radius * 0.8, 5.0, 10.0, 1.4)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.65, 0.35)
	light.light_energy = 3.0
	light.omni_range = radius * 1.8
	light.position.y = 1.0
	fx.add_child(light)
	fx.create_tween().tween_property(light, "light_energy", 0.0, 0.5)
	fx.get_tree().create_timer(2.2, false).timeout.connect(fx.queue_free)


func _ring(radius: float) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	mi.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.7, 0.4, 0.8)
	mi.material_override = mat
	mi.scale = Vector3(0.4, 0.2, 0.4)
	mi.position.y = 0.15
	add_child(mi)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.4, radius), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.55)


func _burst(count: int, size: float, color: Color, radius: float, v_min: float, v_max: float, life: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_radius = radius * 0.8
	p.emission_ring_inner_radius = radius * 0.25
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.1
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = v_min
	p.initial_velocity_max = v_max
	p.gravity = Vector3(0, -14.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 5
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.2
	m.material = mat
	p.mesh = m
	add_child(p)
	p.emitting = true
