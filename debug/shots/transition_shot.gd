extends Node3D
## Kehittäjätyökalu: kuva alueen tunnelin päästä (siirtymä). Käyttö: godot --path . debug/shots/transition_shot.tscn -- <kuva> [alue]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build(a[1] if a.size() > 1 else "r1", false)
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 2.0
	own.omni_range = 14.0
	add_child(own)
	for _i in 8:
		await get_tree().process_frame
	var want := a[2] if a.size() > 2 else "0"
	var tr: Node3D = null
	for n in get_tree().get_nodes_in_group("transitions"):
		if str(n.def.get("id", "")) == want:
			tr = n
	if tr == null:
		tr = get_tree().get_nodes_in_group("transitions")[int(want) if want.is_valid_int() else 0] as Node3D
	print("SHOT transition ", tr.def.get("id", ""), " scene ", tr.def.get("scene", ""), " light ", tr.def.get("light", ""))
	var fwd := tr.global_transform.basis.z
	# view 1: the approach (7 m back, eye height); view 2 (`_mouth` file): standing in the mouth looking at the bend
	cam.global_position = tr.global_position + fwd * 7.0 + Vector3(0, 1.6, 0)
	own.global_position = cam.global_position
	cam.look_at(tr.global_position + Vector3(0, 1.4, 0))
	for _i in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	if tr.def.has("corner"):
		var cp: Array = tr.def["corner"]
		var dp: Array = tr.def["deep"]
		cam.global_position = tr.global_position + fwd * 1.0 + Vector3(0, 1.5, 0)
		own.global_position = cam.global_position
		cam.look_at(Vector3(float(dp[0]), float(dp[1]), float(dp[2])))
		for _i in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str(a[0].replace(".png", "_mouth.png")).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_mouth.png"))
	get_tree().quit()
