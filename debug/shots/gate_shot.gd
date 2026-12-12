extends Node3D
## Kehittäjätyökalu: kuva siirtymäportista (avoin ja suljettu). Käyttö: godot --path . debug/shots/gate_shot.tscn -- <kuva>
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.new_world(1)
	var env := Environment.new()
	env.background_color = Color(0.02, 0.02, 0.03)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.3, 0.4)
	env.ambient_light_energy = 0.4
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	floor_m.mesh = pm
	add_child(floor_m)
	for k in 2:
		var t := Transition.new()
		t.def = {"id": "x", "to": "r2", "to_id": "y", "inward": [0, 1]}
		t.requires = {} if k == 0 else {"stat": "tier", "gte": 3}
		t.position = Vector3(-3.0 + k * 6.0, 0, 0)
		add_child(t)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.2, 7.5), Vector3(0, 1.6, 0))
	cam.current = true
	for _i in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(args[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
