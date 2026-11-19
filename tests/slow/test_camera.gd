extends GutTest
## Kamera ei karkaa rakennettujen tilojen kattojen läpi: aarrehuoneen sisällä, ovella ja ahtaassa käytävässä kameran korkeus pysyy tilan sisällä.

var room: Node3D
var player: Player


## Maailma rakennetaan kerran tiedostoa kohden (testit eivät muuta sitä pysyvästi).
func after_all() -> void:
	if room != null:
		room.queue_free()
		room = null
	get_tree().paused = false


func before_all() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 3:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()


func _cam_after(pos: Vector3, yaw: float, pitch: float) -> Vector3:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player._yaw = yaw
	player._pitch = pitch
	for _i in 8:
		await get_tree().physics_frame
	return player._camera.global_position


func test_camera_stays_below_treasure_room_ceiling() -> void:
	var tr: Dictionary = DataDB.region_def("r1")["treasure_rooms"][0]
	var fy := float(tr["pos"][1])
	var center := Vector3(float(tr["pos"][0]), fy + 0.1, float(tr["pos"][2]))
	var half := Vector2(float(tr["w"]), float(tr["d"])) * 0.5
	# luolatyylisen huoneen katto on kaivetun tilan yläreuna (korkeus 5,2 m, kitissä ei ole omaa kattoa); tiilihuoneen katto 3,1 m
	var limit := fy + (4.9 if str(tr["style"]) == "cave" else 3.5)
	for yaw in [0.0, 1.6, 3.1, 4.7]:
		for pitch in [-0.9, -0.4, 0.2, 0.6]:
			var cam: Vector3 = await _cam_after(center, yaw, pitch)
			assert_lt(cam.y, limit, "kamera ei mene huoneen katon yläpuolelle (yaw %.1f pitch %.1f, y %.2f)" % [yaw, pitch, cam.y - fy])


func test_camera_at_door_and_corridor_stays_inside_space() -> void:
	var tr: Dictionary = DataDB.region_def("r1")["treasure_rooms"][0]
	var fy := float(tr["pos"][1])
	var door := Vector3(float(tr["pos"][0]), fy + 0.1, float(tr["pos"][2]))
	match str(tr["door"]):
		"+x": door.x += float(tr["w"]) * 0.5
		"-x": door.x -= float(tr["w"]) * 0.5
		"+z": door.z += float(tr["d"]) * 0.5
		"-z": door.z -= float(tr["d"]) * 0.5
	for pitch in [-0.8, 0.5]:
		var cam: Vector3 = await _cam_after(door, 0.5, pitch)
		assert_lt(cam.y, fy + 4.6, "kamera ovella ei karkaa katon läpi (y %.2f)" % (cam.y - fy))
		assert_true(room.region.cave.sdf.air(cam) < 0.6, "kamera on ilmassa eikä kallion sisällä (air %.2f)" % room.region.cave.sdf.air(cam))


func test_camera_spring_uses_shape_and_world_mask() -> void:
	assert_not_null(player._spring.shape, "SpringArm käyttää muotoa (ei pelkkää sädettä)")
	assert_true((player._spring.collision_mask & 1) != 0, "SpringArm osuu maailman kerrokseen")
	# rakennettujen osien törmäykset ovat kerroksessa 1
	for tr_node in get_tree().get_nodes_in_group("treasure_rooms"):
		for b in tr_node.find_children("*", "StaticBody3D", true, false):
			assert_true(((b as StaticBody3D).collision_layer & 1) != 0)
