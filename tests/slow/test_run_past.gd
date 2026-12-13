extends GutTest
## Stone Kin guards (slow, large, territorial) must not be passable on speed alone: a player who runs past at lateral offsets inside their
## notice zone gets struck or at least gets a telegraph/chase started (data/survival.json territory + lunge species overrides).

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.arrival_safe_t = 0.0   # ei latauksen jälkeistä rauhaa: testi mittaa havaitsemista
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()


func _run_past(species: String, lateral: float, seed_v: int) -> Dictionary:
	var p0: Vector3 = room.region.random_spawn(seed_v)
	var enemy := Enemy.new()
	enemy.monster_id = species
	room.region.add_child(enemy)
	enemy.global_position = p0 + Vector3(0, 0.05, 0)
	player.set_physics_process(false)
	player.global_position = p0 + Vector3(-16.0, 0.05, lateral)
	var hp0 := player.vitals.hp
	var started := false
	var struck := false
	var dt := 1.0 / 60.0
	var v := float(DataDB.balance["player"]["run_speed"])
	for i in 420:   # 7 s at run speed: more than 28 m, i.e. clean through and past the guard
		await get_tree().physics_frame
		player.global_position += Vector3(v * dt, 0, 0)
		player.velocity = Vector3(v, 0, 0)
		if enemy.state in [Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.CHASE]:
			started = true
		if player.vitals.hp < hp0:
			struck = true
			break
	player.set_physics_process(true)
	enemy.free()
	return {"started": started, "struck": struck}


func test_runner_notice_zone_grows_with_speed() -> void:
	var e := Enemy.new()
	e.monster_id = "brute"
	room.region.add_child(e)
	e._player = player
	player.velocity = Vector3.ZERO
	var slow := e._territory_trigger()
	player.velocity = Vector3(float(DataDB.balance["player"]["run_speed"]), 0, 0)
	var fast := e._territory_trigger()
	assert_gt(fast, slow * 1.5, "a runner is noticed from farther away")
	e.free()


func test_stone_kin_notice_a_runner_passing_close() -> void:
	for sp in ["brute", "stone_golem"]:
		var set_off := false
		for sd in [3, 5, 7, 9]:   # two flat spots: the cave floor can hide the line of sight at one of them
			var r := await _run_past(sp, 2.5, sd)
			if r["started"] or r["struck"]:
				set_off = true
				break
		assert_true(set_off, "%s: a runner passing at 2.5 m sets the guard off" % sp)


func test_guards_of_one_faction_set_off_together() -> void:
	var p0: Vector3 = room.region.random_spawn(3)
	var a := Enemy.new()
	a.monster_id = "brute"
	room.region.add_child(a)
	a.global_position = p0
	var b := Enemy.new()
	b.monster_id = "stone_golem"
	room.region.add_child(b)
	b.global_position = p0 + Vector3(8.0, 0, 0)
	var far := Enemy.new()
	far.monster_id = "stone_golem"
	room.region.add_child(far)
	far.global_position = p0 + Vector3(40.0, 0, 0)
	await get_tree().physics_frame
	a._player = player
	a._raise_alarm()
	assert_eq(b.state, Enemy.S.CHASE, "a guard of the same faction within the alarm radius joins in")
	assert_ne(far.state, Enemy.S.CHASE, "a far guard does not")
