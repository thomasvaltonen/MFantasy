extends GutTest
## Losing the player, searching, holding the edge of its ground and staying wary (actors/enemies/pursuit.gd), plus the anti-twitch steering.

var _player: Player


func before_each() -> void:
	GameState.new_run(1)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_physics_process(false)


func _enemy(region := "r1") -> Enemy:
	var e := Enemy.new()
	e.monster_id = "rattling_skeleton"
	e.region_id = region
	e.has_anchor = true
	e.presence_reason = "patrol"
	add_child_autofree(e)
	e.set_physics_process(false)
	e._player = _player
	e.satiety = 0.0
	return e


func test_reaching_the_last_seen_spot_starts_a_search() -> void:
	var e := _enemy()
	_player.global_position = Vector3(0, 0, 60)   # long gone
	e.state = Enemy.S.CHASE
	e._search_pos = e.global_position + Vector3(0.5, 0, 0)
	e._tick_chase(1.0 / 60.0)
	assert_eq(e.state, Enemy.S.SEARCH)
	assert_eq(e.pursuit.mode, "look", "stops and looks before searching")
	for _i in 90:
		e._tick_search(1.0 / 60.0)
	assert_eq(e.pursuit.mode, "sweep")
	assert_gt(e.pursuit.points.size(), 0, "has places to check")


func test_companions_search_different_ways() -> void:
	var a := _enemy()
	var b := _enemy()
	for e: Enemy in [a, b]:
		e._search_pos = Vector3(2, 0, 0)
		e.state = Enemy.S.SEARCH
		e._mind().heading = Vector3(0, 0, -1)
		e.pursuit.start_look()
		e.pursuit._plan()
	assert_gt((a.pursuit.points[0] as Vector3).distance_to(b.pursuit.points[0]), 3.0)


func test_edge_of_its_ground_it_holds_instead_of_going_blind() -> void:
	var e := _enemy()
	var limit := e._leash_limit(float(Survival.chase_params(e.monster_id, e.presence_reason)["leash"]))
	e.global_position = Vector3(limit + 0.2, 0, 0)
	_player.global_position = Vector3(limit + 8.0, 0, 0)
	e.state = Enemy.S.CHASE
	e._tick_chase(1.0 / 60.0)
	assert_eq(e.state, Enemy.S.SEARCH)
	assert_eq(e.pursuit.mode, "hold")
	assert_eq(e._disengage_t, 0.0, "no spell of not noticing")
	assert_true(e.pursuit.wary())


func test_stepping_back_in_during_a_hold_restarts_the_chase() -> void:
	var e := _enemy()
	await get_tree().physics_frame
	e.global_position = Vector3(3, 0, 0)
	_player.global_position = Vector3(5, 0, 0)
	e._hold_ground("territory limit")
	e._tick_search(1.0 / 60.0)
	assert_eq(e.state, Enemy.S.CHASE)


func test_a_glimpse_is_checked_and_not_forgotten() -> void:
	var e := _enemy()
	var mind := e._mind()
	mind.glimpse = Vector3(6, 0, 0)
	var went := false
	for _i in 90:
		went = went or mind.follow_glimpse(false, false, 1.0 / 60.0)
	assert_true(went)
	assert_eq(e.state, Enemy.S.SEARCH)
	assert_eq(e._search_pos, Vector3(6, 0, 0))


func test_other_regions_keep_the_old_behaviour() -> void:
	var e := _enemy("r6")
	e.state = Enemy.S.CHASE
	e._begin_search()
	assert_null(e.pursuit)


func test_a_held_side_does_not_flip() -> void:
	var fwd := Vector3(0, 0, -1)
	for x in [0.1, 0.2, 0.3]:
		var out := Separation.steer(Vector3.ZERO, fwd, 0.4, [{"pos": Vector3(x, 0, -1.2), "r": 0.4}], 1.6, 1.2, 1.0)
		assert_gt(out.x, 0.0, "neighbour at x=%s" % x)


func test_a_mover_ahead_is_queued_behind() -> void:
	var out := Separation.queue(Vector3.ZERO, Vector3(0, 0, -1), 0.4, 4.0, [{"pos": Vector3(0, 0, -1.2), "r": 0.4, "v": Vector3(0, 0, -3.0)}])
	assert_almost_eq(float(out["speed"]), 3.0, 0.01)
	assert_eq((out["others"] as Array).size(), 0)


func test_a_body_past_a_corner_does_not_turn_back() -> void:
	var e := _enemy()
	var path := PackedVector3Array([Vector3.ZERO, Vector3(2, 0, 0), Vector3(2, 0, 4)])
	e.global_position = Vector3(2.3, 0, 0.0)   # pushed a little beyond the corner
	assert_gt(e._follow_path(path).z, 0.0, "carries on along the next leg")
