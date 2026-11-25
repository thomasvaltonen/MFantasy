extends Node3D
## Developer tool: shots of the closed passage between the start pool and the den chamber. Usage: godot --path . debug/den_gap_shot.tscn -- <png prefix>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.5
	add_child(r)
	r.build("r1", false)
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = 200.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.9, 0.75)
	own.light_energy = 3.0
	own.omni_range = 30.0
	add_child(own)
	for _i in 8:
		await get_tree().process_frame
	var shots := [[Vector3(-27, 8.0, 3.0), Vector3(-27, 8.0, 14.0)], [Vector3(-27, 12.0, -3.0), Vector3(-27, 8.0, 12.0)], [Vector3(-27, 7.0, 20.0), Vector3(-27, 7.0, 8.0)]]
	for i in shots.size():
		cam.global_position = shots[i][0]
		own.global_position = cam.global_position
		cam.look_at(shots[i][1])
		for _f in 6:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [a[0], i])
	get_tree().quit()
