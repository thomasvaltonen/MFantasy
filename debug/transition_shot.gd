extends Node3D
## Kehittäjätyökalu: kuva alueen tunnelin päästä (siirtymä). Käyttö: godot --path . debug/transition_shot.tscn -- <kuva> [alue]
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
	var tr := get_tree().get_nodes_in_group("transitions")[int(a[2]) if a.size() > 2 else 0] as Node3D
	print("SHOT transition ", tr.def.get("id", ""), " style ", tr.def.get("style", ""), " light ", tr.def.get("light", ""))
	var fwd := tr.global_transform.basis.z
	cam.global_position = tr.global_position + fwd * 6.0 + Vector3(0, 1.7, 0)
	own.global_position = cam.global_position
	cam.look_at(tr.global_position + Vector3(0, 1.5, 0))
	for _i in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
