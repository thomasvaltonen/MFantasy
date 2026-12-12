extends Node
## Kehittäjätyökalu: kuva kylästä pelaajan kuvakulmasta. Käyttö: godot --path . debug/shots/village_shot.tscn -- <kuva> [kulma radiaaneina] [etäisyys]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(194454)
	GameState.world.current_region = "r6"
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var waited := 0
	while waited < 20000 and not _region_ready(w):   # alueen rakennus (luolan generointi) voi kestää, jos välimuisti puuttuu
		await get_tree().physics_frame
		waited += 1
	for _i in 8:
		await get_tree().physics_frame
	var reg: Region = null
	for n in get_tree().get_nodes_in_group("regions"):
		reg = n as Region
	if reg == null:
		for n in w.get_children():
			if n is Region:
				reg = n
	var c: Vector2 = reg.outdoor.village_center
	var ang := float(a[1]) if a.size() > 1 else 0.0
	var dist := float(a[2]) if a.size() > 2 else 7.0
	var p := get_tree().get_first_node_in_group("player") as Player
	var pos := Vector2(c.x + cos(ang) * dist, c.y + sin(ang) * dist)
	var y: float = reg.outdoor.ground_at(pos.x, pos.y).y
	p.global_position = Vector3(pos.x, y + 0.6, pos.y)
	p._yaw = atan2(c.x - pos.x, c.y - pos.y) + PI
	p._pitch = -0.2
	for _i in 90:
		await get_tree().physics_frame
	p.global_position = Vector3(pos.x, y + 0.6, pos.y)
	for _i in 20:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


func _region_ready(w: Node) -> bool:
	for n in w.get_children():
		if n is Region and (n as Region).outdoor != null:
			return true
	for n in get_tree().get_nodes_in_group("regions"):
		if (n as Region).outdoor != null:
			return true
	return false
