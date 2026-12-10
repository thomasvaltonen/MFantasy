class_name PreyMist
extends Flipbook
## Predator's sight: a red mist on a creature, drawn through rock, that fades away.


static func show_on(target: Node3D, body_radius: float, body_height: float, seconds: float) -> void:
	var mist := PreyMist.new()
	var side := maxf(maxf(body_radius * 3.2, body_height * 1.5), 1.2)
	mist.setup("red_mist_loop", Vector2(side, side), true, 10.0)
	mist.material.no_depth_test = true
	mist.material.disable_fog = true
	mist.material.render_priority = 10
	mist.material.albedo_color = Color(1, 1, 1, 0)
	target.add_child(mist)
	mist.position = Vector3(0, body_height * 0.5, 0)
	var tw := mist.create_tween()
	tw.tween_property(mist.material, "albedo_color:a", 0.75, 0.5)
	tw.tween_interval(maxf(seconds - 1.7, 0.1))
	tw.tween_property(mist.material, "albedo_color:a", 0.0, 1.2)
	tw.tween_callback(mist.queue_free)
