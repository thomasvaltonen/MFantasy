extends GutTest
## A spider sent scouting far from its chamber still notices the player and fights back when hit
## (11.12.2026: the guard leash from the spawn spot made roused scouts ignore everything).


func test_scout_far_from_home_notices_and_fights() -> void:
	GameState.new_world(4321)
	GameState.world.current_region = "r2"
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 60:
		await get_tree().physics_frame
	var reg: Region = room.region
	var watch: TribeWatch = reg._tribe_watches["g1"]
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	player.arrival_safe_t = 0.0   # not right after a load (the frozen player would keep the calm for ever)
	var scout: Enemy = null
	for e in watch.members.values():
		var w := e as Enemy
		if w != watch.leader and not w.is_giant and not w.ambusher and not w.dormant:
			scout = w
			break
	assert_not_null(scout)
	var home := scout.presence_anchor
	var far: Vector3 = Vector3.INF
	for r in watch.rooms:
		if (r as Vector3).distance_to(home) > 25.0:
			far = r
			break
	assert_ne(far, Vector3.INF, "a chamber well away from the scout's own")
	# only the scout may react
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != scout:
			(e as Node).set_physics_process(false)

	# sent out to search, it meets the player there
	player.global_position = Vector3(0, 200, 0)
	scout.global_position = far + Vector3(0, 0.2, 0)
	scout.sleeping = false
	scout.tribe_search(far)
	for _i in 10:
		await get_tree().physics_frame
	_meet(scout, player)
	var chased := false
	for _i in 90:
		await get_tree().physics_frame
		if scout.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER]:
			chased = true
			break
	assert_true(chased, "the scout notices the player next to it")

	# and a blow far from home is answered, not dropped
	scout.forget_player()
	scout._errand = false
	scout._engage_at = Vector3.INF
	scout.global_position = far + Vector3(0, 0.2, 0)
	player.global_position = scout.global_position + Vector3(1.5, 0, 0)
	scout.take_hit(1.0, player.global_position, 0.0, false, false, false, player)
	for _i in 90:
		await get_tree().physics_frame
	assert_true(scout.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER, Enemy.S.STAGGER, Enemy.S.ADV, Enemy.S.SPECIAL],
		"still fighting 1.5 s after the hit (state %d)" % scout.state)


## Puts the player on open ground 2 m from the creature and turns the creature that way.
func _meet(e: Enemy, player: Player) -> void:
	var space := e.get_world_3d().direct_space_state
	for k in 16:
		var a := TAU * k / 16.0
		var at := e.global_position + Vector3(cos(a), 0, sin(a)) * 2.0
		var from := e.global_position + Vector3(0, 1.1, 0)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + Vector3(0, 0.8, 0), 1)).is_empty():
			player.global_position = at
			e._facing = atan2(-(at.x - e.global_position.x), -(at.z - e.global_position.z))
			return
	fail_test("no open ground around the scout")
