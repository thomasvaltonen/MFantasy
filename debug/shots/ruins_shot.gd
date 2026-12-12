extends Node
## Kehittäjätyökalu: kuva tuhoutuneesta pesästä pelaajan kuvakulmasta. Käyttö: godot --path . debug/shots/ruins_shot.tscn -- <alue> <pesän tunnus> <kuva> [siemen]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(int(a[3]) if a.size() > 3 else 7)
	GameState.world.current_region = a[0]
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 6:
		await get_tree().physics_frame
	var reg: Region = w.get("region")
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var target: Nest = null
	for n in get_tree().get_nodes_in_group("nests"):
		if (n as Nest).nest_id == a[1]:
			target = n
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).queue_free()
	target.show_destroyed()
	var p := get_tree().get_first_node_in_group("player") as Player
	var pts: Array = target.hit_points()
	var at: Vector3 = pts[0] if not pts.is_empty() else target.global_position
	var f := reg.floor_near(at.x + 4.0, at.z + 4.0, at.y + 2.0)
	p.global_position = f + Vector3(0, 0.3, 0)
	p._yaw = atan2(-(at.x - f.x), -(at.z - f.z))
	p._pitch = -0.28
	for _i in 40:
		await get_tree().physics_frame
	p.global_position = f + Vector3(0, 0.3, 0)
	for _i in 20:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[2]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[2])
	get_tree().quit()
