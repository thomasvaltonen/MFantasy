class_name Feel
extends RefCounted
## Small world-space feedback shared by actions: dust underfoot and a taken item flying to the one who took it.


static func dust(parent: Node, at: Vector3, count: int, speed: float) -> void:
	if parent == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(count, 1)
	p.lifetime = 0.45
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -5.0, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.07, 0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.37, 0.3)
	mesh.material = mat
	p.mesh = mesh
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(0.8, false).timeout.connect(p.queue_free)


## A copy of the item's models hops into `taker`; the item itself can be removed at once.
static func fly_to(item: Node3D, taker: Node3D, height: float) -> void:
	var host := taker.get_parent()
	if host == null or not item.is_inside_tree():
		return
	var ghost := Node3D.new()
	host.add_child(ghost)
	ghost.global_transform = item.global_transform
	for c in item.get_children():
		if c is Node3D and not (c is CollisionShape3D) and not (c is Light3D):
			ghost.add_child(c.duplicate())
	if ghost.get_child_count() == 0:
		ghost.queue_free()
		return
	var from := ghost.global_position
	var tw := ghost.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(taker):
			ghost.global_position = from.lerp(taker.global_position + Vector3(0, height, 0), k) + Vector3(0, sin(PI * k) * 0.5, 0)
			ghost.scale = Vector3.ONE * (1.0 - 0.7 * k), 0.0, 1.0, 0.24)
	tw.tween_callback(ghost.queue_free)
