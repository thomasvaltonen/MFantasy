extends Node3D
## Developer tool: the spider nest's trip webs and a hatching clutch in r2, into debug/output/brood/. godot --path . debug/shots/brood_shots.tscn   (windowed)

func _ready() -> void:
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build("r2", false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 200.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 1.6
	own.omni_range = 16.0
	add_child(own)
	for _i in 90:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/brood"))
	var nest := r.get_node("BroodNest") as BroodNest
	var n := 0
	for t: Dictionary in nest.trips:
		var hub: Vector3 = t["pos"]
		var fwd := ((t["side"] as Vector3).cross(Vector3.UP)).normalized()
		for sgn in [1.0, -1.0]:
			cam.global_position = hub - fwd * 4.2 * sgn + Vector3(0, 0.3, 0)
			cam.look_at(hub)
			own.global_position = cam.global_position + Vector3(0, 0.5, 0)
			for _f in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/brood/web_%d_%s.png" % [n, "a" if sgn > 0 else "b"]))
		n += 1
	var c: Dictionary = nest.clutches[0]
	var cp: Vector3 = c["pos"]
	cam.global_position = cp + Vector3(3.5, 2.0, 3.5)
	cam.look_at(cp)
	own.global_position = cam.global_position
	for _f in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/brood/clutch_sleeping.png"))
	get_tree().quit()
