class_name SporeCloud
extends Node3D
## Spore Burst: a low, rolling cloud of green spores that hangs where it was released, thickest at knee height and thinning upwards.
## Purely visual; the poison pulses are counted in `Player._tick_poison_cloud`.

const SMOKE := preload("res://assets/vfx/smoke_particle.png")

var _puffs: CPUParticles3D
var _motes: CPUParticles3D


## A cloud of `radius` that lasts `seconds`, released at `at` under `parent`.
static func release(parent: Node, at: Vector3, radius: float, seconds: float) -> SporeCloud:
	var c := SporeCloud.new()
	parent.add_child(c)
	c.global_position = at
	c._build(radius, seconds)
	return c


func _build(radius: float, seconds: float) -> void:
	# the body of the cloud: big soft puffs that swell and drift slowly, kept inside the radius
	_puffs = _layer(int(clampf(radius * radius * 6.0, 24.0, 90.0)), 2.6, Vector3(radius * 0.8, 0.45, radius * 0.8), Vector3(0, 0.45, 0),
		Vector2(1.6, 2.6) * clampf(radius / 3.2, 0.7, 1.4), Color(0.46, 0.78, 0.30), 0.42, false)
	_puffs.initial_velocity_min = 0.05
	_puffs.initial_velocity_max = 0.35
	_puffs.gravity = Vector3(0, 0.06, 0)
	_puffs.direction = Vector3(0, 1, 0)
	_puffs.spread = 180.0
	# drifting specks that catch the eye and make the cloud read as spores rather than smoke
	_motes = _layer(int(clampf(radius * 14.0, 30.0, 70.0)), 3.2, Vector3(radius * 0.9, 0.9, radius * 0.9), Vector3(0, 0.9, 0),
		Vector2(0.07, 0.13), Color(0.80, 1.0, 0.45), 0.9, true)
	_motes.initial_velocity_min = 0.05
	_motes.initial_velocity_max = 0.2
	_motes.gravity = Vector3(0, 0.08, 0)
	_motes.spread = 180.0
	# a burst at release, then the cloud is kept up until the end and left to thin out
	_puffs.preprocess = 0.6
	var stop := get_tree().create_timer(maxf(seconds - 2.2, 0.3))
	stop.timeout.connect(func() -> void:
		if is_instance_valid(self):
			_puffs.emitting = false
			_motes.emitting = false)
	get_tree().create_timer(seconds + 3.4).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _layer(amount: int, life: float, box: Vector3, centre: Vector3, size: Vector2, tint: Color, alpha: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.randomness = 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.position = centre
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.25))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(tint, 0.0))
	fade.add_point(0.22, Color(tint, alpha))
	fade.add_point(0.7, Color(tint, alpha * 0.8))
	fade.set_color(fade.get_point_count() - 1, Color(tint.darkened(0.25), 0.0))
	p.color_ramp = fade
	var quad := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	mat.albedo_texture = SMOKE
	mat.particles_anim_h_frames = 2
	mat.particles_anim_v_frames = 2
	p.anim_offset_max = 1.0
	if glow:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		mat.proximity_fade_enabled = true   # soft where the cloud meets the floor and walls
		mat.proximity_fade_distance = 0.6
	quad.material = mat
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p
