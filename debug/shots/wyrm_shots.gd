extends Node3D
## Developer tool: the crystal wyrm's procedural body (actors/enemies/wyrm_body.gd) in a few poses on a flat floor, into the folder given.
## godot --path . debug/shots/wyrm_shots.tscn -- <folder> [scale]   (windowed)

const SCENE := "res://assets/generated/beasts/crystal_wyrm.glb"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://debug/output/wyrm")
	var sc := float(args[1]) if args.size() > 1 else 8.0
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.33, 0.36)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.45, 0.42, 0.38)
	floor_mi.material_override = fm
	add_child(floor_mi)
	var holder := Node3D.new()
	add_child(holder)
	var inst: Node3D = (load(SCENE) as PackedScene).instantiate()
	inst.scale = Vector3.ONE * sc
	holder.add_child(inst)
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var body := WyrmBody.create(sk)
	var L := body.length_world()
	print("WYRM length %.1f m, bones %d" % [L, body.bones.size()])
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 400.0
	add_child(cam)
	cam.current = true
	var shots := []
	# rest pose, as modelled
	shots.append(["rest", null])
	# slithering along a wave on the floor
	var wave := PackedVector3Array()
	for i in 200:
		var z := -float(i) * 0.25
		wave.append(Vector3(sin(z * 0.28) * 2.2, 0.9, z + 15.0))
	shots.append(["slither", wave])
	shots.append(["risen", WyrmBody.risen_path(Vector3.ZERO, Vector3.FORWARD, 6.0, 2.5, 0.0, 0.6, L)])
	shots.append(["risen_sway", WyrmBody.risen_path(Vector3.ZERO, Vector3.FORWARD, 5.0, 3.5, 0.9, 0.9, L)])
	shots.append(["strike", WyrmBody.risen_path(Vector3.ZERO, Vector3.FORWARD, 2.5, 8.5, 0.0, 0.0, L)])
	for s in shots:
		if s[1] != null:
			body.pose_along(s[1])
		for view in [["side", Vector3(22, 4, 0)], ["front", Vector3(6, 5, -20)], ["iso", Vector3(16, 12, 14)]]:
			var focus := Vector3(0, 3, -2) if s[0] != "slither" else Vector3(0, 1, 5)
			cam.global_position = focus + view[1]
			cam.look_at(focus)
			for _f in 4:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [s[0], view[0]]))
	print("WYRM shots done")
	get_tree().quit()
