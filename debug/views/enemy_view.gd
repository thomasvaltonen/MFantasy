extends Node3D
## Kehittäjätyökalu: näyttää vihollismallin loogisten animaatioiden hetkistä (EnemyModelin kautta).
## Käyttö: godot --path . debug/views/enemy_view.tscn -- <kuva> <malli_id> <loogiset anim:aika,...> [kamera_z] [korkeus] [katselukulma] [laji_id (asentokerros)]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var model_id: String = args[1]
	var spec := (args[2] as String).split(",")
	var cam_z: float = float(args[3]) if args.size() > 3 else 6.0
	var cam_h: float = float(args[4]) if args.size() > 4 else 1.5
	var view_yaw: float = deg_to_rad(float(args[5])) if args.size() > 5 else 0.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.25, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	fl.mesh = pm
	add_child(fl)
	var x := -float(spec.size() - 1) * 2.2
	for it in spec:
		var parts := it.split(":")
		var sty := {}
		if args.size() > 6:
			var mj: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/monsters.json"))
			sty = (mj as Dictionary).get(args[6], {}).get("style", {})   # lajin tyyli
		var em := EnemyModel.create(model_id, Color.WHITE, 1.0, sty)
		add_child(em.root)
		if args.size() > 6:
			em.set_posture(Posture.for_monster(args[6]))   # lajin asentokerros
		em.root.position = Vector3(x, 0, 0)
		em.root.rotation.y = view_yaw
		if parts[0] != "-":
			em.play(parts[0], 1.0, 0.0)
			if em.ap != null:
				em.ap.seek(float(parts[1]), true)
				em.ap.pause()
		x += 4.4
		if OS.get_environment("HAND_PROBE") != "":   # luun asento luurangon tilassa (esim. käteen kiinnitettävän esineen kierto)
			var hsk := em.root.find_child("Skeleton3D", true, false) as Skeleton3D
			var hb := hsk.find_bone(OS.get_environment("HAND_PROBE"))
			hsk.force_update_all_bone_transforms()
			print("BONEPOSE ", it, " ", hsk.get_bone_global_pose(hb).basis.get_rotation_quaternion())
		if it == spec[0]:
			var boxes: Array = []
			Props._collect_bounds(em.root, Transform3D.IDENTITY, boxes)
			var bb: AABB = boxes[0]
			for i in range(1, boxes.size()):
				bb = bb.merge(boxes[i])
			print("EXTENT ", bb.size, " (skaalattu)")
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, cam_h + 0.8, cam_z)
	cam.look_at(Vector3(0, cam_h * 0.6, 0))
	for k in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(out).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
