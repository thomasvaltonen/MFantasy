extends Node3D
## Kehittäjätyökalu: kuva alueen kohdasta. Käyttö: godot --path . debug/point_shot.tscn -- <kuva> <alue> <x> <y> <z> <katse x> <katse y> <katse z>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build(a[1], false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 2.2
	own.omni_range = 16.0
	add_child(own)
	for _i in 10:
		await get_tree().process_frame
	cam.global_position = Vector3(float(a[2]), float(a[3]), float(a[4]))
	own.global_position = cam.global_position
	cam.look_at(Vector3(float(a[5]), float(a[6]), float(a[7])))
	for _i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
