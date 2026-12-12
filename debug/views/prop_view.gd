extends Node3D
## Kehittäjätyökalu: kuva yhdestä rekvisiitasta tasaisella alustalla. Käyttö: godot --path . debug/views/prop_view.tscn -- <rooli> <koko> <kuva> [moodi height|width]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var p := PropKit.make(a[0], rng, float(a[1]), a[3] if a.size() > 3 else "height")
	add_child(p)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 10)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.32, 0.26, 0.24)
	ground.material_override = gm
	add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.2, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.environment = e
	add_child(env)
	var cam := Camera3D.new()
	add_child(cam)
	var s := float(a[1])
	cam.position = Vector3(s * 1.6, s * 0.8, s * 1.8)
	cam.look_at(Vector3(0, s * 0.5, 0))
	cam.current = true
	for _i in 10:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[2]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[2])
	get_tree().quit()
