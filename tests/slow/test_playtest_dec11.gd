extends GutTest
## Playtest 11.12.2026: one Elder Spider and one Glowing Widow, an open gate in Silent Cleft, and a fireball that one burst
## cannot wipe a group with but that brings everyone near it to the caster.


func _load(region: String) -> Node3D:
	GameState.new_world(4321)
	GameState.world.current_region = region
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 60:
		await get_tree().physics_frame
	return room


func test_each_spider_giant_exists_once() -> void:
	await _load("r2")
	var count := {"elder_spider": 0, "widow_giant": 0}
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if count.has(e.monster_id):
			count[e.monster_id] += 1
	assert_eq(count, {"elder_spider": 1, "widow_giant": 1})


func test_no_awake_golem_holds_the_gate_of_silent_cleft() -> void:
	var room := await _load("r4")
	var gate: Array = room.region.def["spaces"]["A"]["hall"]
	var at := Vector2(float(gate[0]), float(gate[2]))
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.family() == "golem" and not e.dormant:
			assert_gt(Vector2(e.global_position.x, e.global_position.z).distance_to(at), 20.0, "%s stands by the gate" % e.cfg["name"])


func test_fireball_does_not_wipe_a_group_and_brings_them_to_you() -> void:
	var room := await _load("r1")
	var player: Player = room.player
	player.set_physics_process(false)
	var skeletons: Array = get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return (e as Enemy).monster_id == "rattling_skeleton")
	assert_gte(skeletons.size(), 3)
	var spot: Vector3 = (skeletons[0] as Enemy).global_position
	player.global_position = spot + Vector3(8, 0.5, 0)
	for i in 3:
		var e := skeletons[i] as Enemy
		e.set_physics_process(false)
		e.global_position = spot + Vector3(0, 0, 0.7 * i)
		e.state = Enemy.S.IDLE
	var eff: Dictionary = DataDB.skills["fireball"]["active"]["effect"]
	var damage := float(eff["damage"]) + 20.0 * float(eff["magic_scale"])   # a seasoned Spore Goblin
	player._explode_fire(spot + Vector3(0, 0.5, 0), damage, eff, skeletons[0])
	for i in 3:
		var e := skeletons[i] as Enemy
		assert_false(e.is_dead, "one burst does not drop skeleton %d" % i)
		assert_true(e.state in [Enemy.S.CHASE, Enemy.S.STAGGER], "it comes for the caster")
		assert_gt(e._rush_t, 5.0)
	assert_lt((skeletons[0] as Enemy).hp, (skeletons[1] as Enemy).hp, "a direct hit hurts more than the burst")
