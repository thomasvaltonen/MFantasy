extends GutTest
## Iskut eivät mene kerrosten tai kiven läpi, ja syöksy osuu paikallaan seisovaan.


func _floor(at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 0.4, 30)
	s.shape = box
	b.add_child(s)
	add_child_autofree(b)
	b.global_position = at + Vector3(0, -0.2, 0)
	return b


func test_reach_needs_matching_height_and_free_line() -> void:
	_floor(Vector3.ZERO)
	_floor(Vector3(0, 3.5, 0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_viewport().find_world_3d().direct_space_state
	assert_true(Reach.can_hit(space, Vector3.ZERO, 1.0, Vector3(1.5, 0, 0), 1.5), "sama lattia")
	assert_true(Reach.can_hit(space, Vector3.ZERO, 1.0, Vector3(1.0, 0.6, 0), 1.0), "askelma ylempänä")
	assert_false(Reach.can_hit(space, Vector3.ZERO, 1.0, Vector3(0.5, 3.5, 0), 2.5), "yläkerran olentoa ei voi lyödä alhaalta")
	assert_false(Reach.can_hit(space, Vector3(0, 3.5, 0), 2.5, Vector3(0.5, 0, 0), 1.0), "eikä ylhäältä alas")
	# korkea olento, jonka vartalo yltäisi lattian läpi: väli estää
	assert_false(Reach.can_hit(space, Vector3.ZERO, 3.4, Vector3(0, 3.5, 0), 1.0), "lattia välissä")


func test_lunge_hits_a_player_standing_still() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 3:
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	for x in get_tree().get_nodes_in_group("enemies"):
		x.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	var spot := player.global_position
	var hits := 0
	var tries := 0
	for start in [2.4, 3.0]:
		var e := Enemy.new()
		e.monster_id = "ember_goblin"
		e.region_id = room.region.id
		room.region.add_child(e)
		player.global_position = spot
		player.vitals.hp = player.vitals.max_hp
		e.global_position = spot + player.forward() * start + Vector3(0, 0.1, 0)
		for _i in 3:
			await get_tree().physics_frame
		e._find_player()
		var to := spot - e.global_position
		e._facing = atan2(-to.x, -to.z)
		var before := player.vitals.hp
		e._begin_telegraph(true)
		var guard := 0
		while e.state in [Enemy.S.TELEGRAPH, Enemy.S.STRIKE] and guard < 240:
			guard += 1
			await get_tree().physics_frame
		tries += 1
		if player.vitals.hp < before:
			hits += 1
		e.free()
	assert_eq(hits, tries, "syöksy osuu paikallaan seisovaan (%d/%d)" % [hits, tries])
