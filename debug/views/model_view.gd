extends Node3D
## Kehittäjätyökalu: näyttää GLB-mallin eri animaatioiden hetkistä.
## Käyttö: godot --path . debug/views/model_view.tscn -- <kuva> <glb> <skaala> <anim:aika,...> [kamera_z]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var path: String = args[1]
	var sc: float = float(args[2])
	var spec := (args[3] as String).split(",")
	var cam_z: float = float(args[4]) if args.size() > 4 else 7.0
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
	var scene: PackedScene = load(path)
	var x := -float(spec.size() - 1) * 1.6
	for it in spec:
		var parts := it.split(":")
		var m: Node3D = scene.instantiate()
		add_child(m)
		m.scale = Vector3.ONE * sc
		m.position = Vector3(x, 0, 0)
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and parts[0] != "-":
			ap.play(parts[0])
			ap.seek(float(parts[1]), true)
			ap.pause()
		x += 3.2
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2.2, cam_z)
	cam.look_at(Vector3(0, 0.9, 0))
	for k in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(out).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
