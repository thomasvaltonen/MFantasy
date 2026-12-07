extends GutTest
## Guard, charge and call for help (7.12.2026): the guard blocks quick blows until a heavy strike breaks it; the charge reaches a player who stands
## still; the call alarms idle kin and a heavy strike silences it. Each is visible on the creature (shield, rush trail, light pillar).

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	var g := 0
	while (room.get("region") == null or not Events.enemy_died.is_connected(room.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	for _i in 30:
		await get_tree().physics_frame


func _enemy(species: String, offset: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = room.region.id
	room.region.add_child(e)
	e.global_position = player.global_position + offset
	e.max_hp = 500.0
	e.hp = 500.0
	return e


func _face_player(e: Enemy) -> void:
	var to := player.global_position - e.global_position
	e._facing = atan2(-to.x, -to.z)


func _hit(e: Enemy, heavy: bool) -> float:
	player.state = Player.State.ATTACK
	player._atk_heavy = heavy
	var before := e.hp
	e.take_hit(10.0, player.global_position, 0.0, heavy, false, false, player)
	player.state = Player.State.MOVE
	return before - e.hp


func test_the_guard_blocks_quick_blows_until_a_heavy_strike_breaks_it() -> void:
	var e := _enemy("helmed_skeleton", player.forward() * 2.0 + Vector3(0, 0.2, 0))
	_face_player(e)
	e.state = Enemy.S.CHASE
	assert_true(e.guard_up())
	e._update_shield()
	assert_true(e._shield.visible, "the shield is visible while the guard is up")
	assert_almost_eq(_hit(e, false), 10.0 * float(DataDB.survival["guard"]["block_mult"]), 0.01, "a quick blow is blocked")
	assert_ne(e.state, Enemy.S.STAGGER, "a blocked blow does not stagger it")
	assert_almost_eq(_hit(e, true), 10.0, 0.01, "a heavy strike goes through")
	e.state = Enemy.S.CHASE
	assert_false(e.guard_up(), "and breaks the guard")
	assert_almost_eq(_hit(e, false), 10.0, 0.01)


## A spot `dist` m away on level floor with nothing between it and the player.
func _open_spot(dist: float) -> Vector3:
	var region: Region = room.region
	var space := player.get_world_3d().direct_space_state
	for i in 32:
		var a := TAU * i / 32.0
		var p := region.floor_near(player.global_position.x + cos(a) * dist, player.global_position.z + sin(a) * dist, player.global_position.y + 1.0)
		if p.y == -INF or absf(p.y - player.global_position.y) > 0.4:
			continue
		var clear := true
		for h in [0.3, 1.0]:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, h, 0), player.global_position + Vector3(0, h, 0), 1)
			q.exclude = [player.get_rid()]
			clear = clear and space.intersect_ray(q).is_empty()
		if clear:
			return p + Vector3(0, 0.05, 0)
	return Vector3.INF


func test_the_charge_reaches_a_player_who_stands_still() -> void:
	var spot := _open_spot(5.0)
	assert_ne(spot, Vector3.INF, "open ground exists")
	var e := _enemy("horned_boneguard", Vector3.ZERO)
	e.global_position = spot
	for _i in 10:
		await get_tree().physics_frame
	_face_player(e)
	var hp0 := player.vitals.hp
	e.state = Enemy.S.ADV
	e._adv_t = 0.0
	e._adv_dir = Vector3.ZERO
	e._begin_ability(e._adv_cfg())
	for _i in 180:
		await get_tree().physics_frame
		if player.vitals.hp < hp0:
			break
	assert_lt(player.vitals.hp, hp0, "the rush lands")


func test_the_call_alarms_idle_kin_and_a_heavy_strike_silences_it() -> void:
	var caller := _enemy("hooded_skeleton", player.forward() * 5.0 + Vector3(0, 0.2, 0))
	var kin := _enemy("rattling_skeleton", player.forward() * 9.0 + Vector3(0, 0.2, 0))
	kin.state = Enemy.S.IDLE
	var a: Dictionary = caller._adv_cfg()
	assert_has(caller._kin_to_call(float(a["radius"])), kin)
	caller.state = Enemy.S.ADV
	caller._begin_ability(a)
	assert_not_null(caller._ability_node, "the light pillar shows the shout")
	_hit(caller, true)
	assert_eq(caller.state, Enemy.S.STAGGER, "silenced")
	assert_eq(kin.state, Enemy.S.IDLE, "nobody came")
	caller._do_call(a)
	assert_eq(kin.state, Enemy.S.CHASE, "a finished call brings kin")


func test_charge_and_call_start_on_their_own_in_a_chase() -> void:
	var spot := _open_spot(5.0)
	var charger := _enemy("horned_boneguard", Vector3.ZERO)
	var caller := _enemy("hooded_skeleton", Vector3.ZERO)
	_enemy("rattling_skeleton", player.forward() * 12.0 + Vector3(0, 0.2, 0)).state = Enemy.S.IDLE
	for e: Enemy in [charger, caller]:
		e.global_position = spot
		_face_player(e)
		e._find_player()
		e.state = Enemy.S.CHASE
		e._adv_cd = 0.0
		assert_true(e._try_advantage(5.0), "%s uses its ability" % e.monster_id)
		assert_eq(e.state, Enemy.S.ADV)
		e.state = Enemy.S.CHASE
