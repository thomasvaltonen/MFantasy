extends Node3D
## Kehittäjätyökalu: näyttää rekvisiitat goblinin vieressä mittakaavan tarkistamiseksi.
## Käyttö: godot --path . debug/prop_view.tscn -- <tiedosto> <nimet pilkulla> [kamera_z] [lisäskaala]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var names := (args[1] as String).split(",")
	var cam_z: float = float(args[2]) if args.size() > 2 else 8.0
	var ps: float = float(args[3]) if args.size() > 3 else 1.0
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
	var x := -1.0
	var rig := GoblinRig.create()
	rig.scale = Vector3.ONE * 0.62
	rig.position = Vector3(x, 0, 0)
	add_child(rig)
	GoblinRig.anim_player(rig).play("Idle")
	x += 1.4
	for n in names:
		var p := Props.make(n, ps)
		add_child(p)
		var sz: Vector3 = p.get_meta("size")
		x += sz.x * 0.5
		p.position = Vector3(x, 0, 0)
		x += sz.x * 0.5 + 0.5
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(x * 0.5 - 1.0, 2.2, cam_z)
	cam.look_at(Vector3(x * 0.5 - 1.0, 0.9, 0))
	for k in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
