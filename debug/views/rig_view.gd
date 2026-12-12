extends Node3D
## Kehittäjätyökalu: näyttää goblinin eri animaatioista riviin ja tallentaa kuvan.
## Käyttö: godot --path . debug/views/rig_view.tscn -- <tiedosto> [kamera_z] [anim:aika,anim:aika,...]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://rig.png"
	var cam_z: float = float(args[1]) if args.size() > 1 else -6.0
	var spec: String = args[2] if args.size() > 2 else "Idle:0.5,Jog_Fwd:0.3,Sprint:0.2,Sword_Attack:0.45,Roll:0.5,Death01:1.2"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.25, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30 if cam_z < 0 else 210, 0)
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_mesh.mesh = pm
	add_child(floor_mesh)
	var items := spec.split(",")
	var i := 0
	for it in items:
		var parts := it.split(":")
		var rig := GoblinRig.create()
		add_child(rig)
		rig.scale = Vector3.ONE * 0.62
		rig.position = Vector3((i - (items.size() - 1) * 0.5) * 1.5, 0, 0)
		if args.size() > 3 and args[3] == "club":
			GoblinRig.attach_club(rig, Vector3(float(args[4]), float(args[5]), float(args[6])))
		var ap := GoblinRig.anim_player(rig)
		ap.play(parts[0])
		ap.seek(float(parts[1]), true)
		ap.pause()
		i += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.1, cam_z)
	cam.look_at(Vector3(0, 0.8, 0))
	for k in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(out).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
