extends Node3D
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.25, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	add_child(sun)
	var rots := [Vector3(0, 0, 0), Vector3(90, 0, 0), Vector3(-90, 0, 0), Vector3(0, 0, 90), Vector3(0, 0, -90), Vector3(0, 90, 0)]
	var x := -float(rots.size() - 1) * 0.5
	for r in rots:
		var m := GoblinRig.create(Color.WHITE)
		add_child(m)
		m.position = Vector3(x, 0, 0)
		x += 1.0
		GoblinRig.attach_club(m, r)
		var ap := GoblinRig.anim_player(m)
		ap.play("Idle")
		ap.seek(0.5, true)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.55, 2.9), Vector3(0, 0.45, 0))
	cam.current = true
	for _i in 10:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(args[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
