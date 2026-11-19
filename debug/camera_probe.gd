extends Node
func _ready() -> void:
	GameState.new_world(1234)
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 4:
		await get_tree().physics_frame
	var tr: Dictionary = DataDB.region_def("r1")["treasure_rooms"][0]
	var c := Vector3(float(tr["pos"][0]), float(tr["pos"][1]) + 0.1, float(tr["pos"][2]))
	print("huone ", c)
	for r in get_tree().get_nodes_in_group("treasure_rooms"):
		print("solmu ", (r as Node3D).global_position, " data ", tr["pos"])
	var space := (w as Node3D).get_world_3d().direct_space_state
	var from := c + Vector3(0, 0.5, 0)
	var off := 0.0
	for k in 8:
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 8, 0), 1)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			print("ylös ei osumaa"); break
		print("osuma y=", (hit["position"] as Vector3).y, " ", (hit["collider"] as Node).get_path())
		from = (hit["position"] as Vector3) + Vector3(0, 0.05, 0)
	get_tree().quit()
