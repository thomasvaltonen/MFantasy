class_name PreyMist
extends Flipbook
## Predator's sight: a red mist on a creature the player cannot see, drawn through rock. It is hidden the moment any part of the creature
## is in view, so the creature and its mist are never on screen together.

var _target: Node3D
var _radius := 0.4
var _height := 1.0


static func show_on(target: Node3D, body_radius: float, body_height: float, seconds: float) -> void:
	for c in target.get_children():
		if c is PreyMist:
			c.queue_free()
	var mist := PreyMist.new()
	var side := maxf(maxf(body_radius * 3.2, body_height * 1.5), 1.2)
	mist.setup("red_mist_loop", Vector2(side, side), true, 10.0)
	mist.material.no_depth_test = true
	mist.material.disable_fog = true
	mist.material.render_priority = 10
	mist.material.albedo_color = Color(1, 1, 1, 0)
	mist.visible = false   # until the first look at the creature
	mist._target = target
	mist._radius = body_radius
	mist._height = body_height
	target.add_child(mist)
	mist.position = Vector3(0, body_height * 0.5, 0)
	var tw := mist.create_tween()
	tw.tween_property(mist.material, "albedo_color:a", 0.75, 0.5)
	tw.tween_interval(maxf(seconds - 1.7, 0.1))
	tw.tween_property(mist.material, "albedo_color:a", 0.0, 1.2)
	tw.tween_callback(mist.queue_free)


func _physics_process(_delta: float) -> void:
	visible = not (_target is Enemy and (_target as Enemy).is_dead) and not in_sight()


## True when a straight line from the camera reaches the creature's feet, middle, head or either side.
func in_sight() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _target == null:
		return false
	var space := get_world_3d().direct_space_state
	var eye := camera.global_position
	var base := _target.global_position
	var side := camera.global_basis.x * _radius
	var exclude: Array[RID] = []
	for body in [_target, get_tree().get_first_node_in_group("player")]:
		if body is CollisionObject3D:
			exclude.append((body as CollisionObject3D).get_rid())
	for point in [base + Vector3.UP * _height * 0.5, base + Vector3.UP * _height * 0.95, base + Vector3.UP * maxf(0.12, _height * 0.15),
			base + Vector3.UP * _height * 0.5 + side, base + Vector3.UP * _height * 0.5 - side]:
		var q := PhysicsRayQueryParameters3D.create(eye, point, 1)
		q.exclude = exclude
		if space.intersect_ray(q).is_empty():
			return true
	return false
