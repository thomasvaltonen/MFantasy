extends Node
## Kehittäjätyökalu: kuva aarrehuoneen sisältä pelaajan kuvakulmasta. Käyttö: godot --path . debug/shots/room_shot.tscn -- <alue> <siemen> <kuva> [huoneen indeksi]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(int(a[1]))
	GameState.world.current_region = a[0]
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 8:
		await get_tree().physics_frame
	var rooms := get_tree().get_nodes_in_group("treasure_rooms")
	var idx := int(a[3]) if a.size() > 3 else 0
	if rooms.is_empty():
		push_error("ei aarrehuoneita")
		get_tree().quit(1)
		return
	var room := rooms[idx] as Node3D
	var p := get_tree().get_first_node_in_group("player") as Player
	var side := Vector3(1, 0, 0).rotated(Vector3.UP, room.rotation.y)
	p.global_position = room.global_position + side * (-3.5 if a.size() > 4 else 3.5) + Vector3(0, 0.6, 0)
	p._yaw = atan2(side.x, side.z) + (0.0 if a.size() > 4 else PI)
	p._pitch = -0.25
	for _i in 60:
		await get_tree().physics_frame
	p.global_position = room.global_position + side * (-3.5 if a.size() > 4 else 3.5) + Vector3(0, 0.6, 0)
	for _i in 20:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[2]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[2])
	get_tree().quit()
