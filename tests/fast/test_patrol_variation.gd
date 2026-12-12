extends GutTest
## Route walkers do not pace the same line forever (user request 12.12.2026): varied goals and pauses, still along their route.


func _walker() -> Enemy:
	GameState.new_run(1)
	var e := Enemy.new()
	e.monster_id = "rattling_skeleton"
	e.region_id = "r1"
	e.is_wanderer = true
	e.nest_pos = Vector3.ZERO
	e.route = [Vector3(20, 0, 0)]
	add_child_autofree(e)
	e.set_physics_process(false)
	return e


func test_route_goals_vary_and_stay_by_the_route() -> void:
	var e := _walker()
	GameState.rng.seed = 5
	var seen := {}
	var part_way := 0
	var far_end := 0
	for i in 60:
		e.global_position = e._wander_target if i > 0 else Vector3.ZERO
		e._pick_wander_target()
		var t: Vector3 = e._wander_target
		assert_between(t.x, -1.5, 21.5, "goal stays along the route")
		assert_between(t.z, -5.0, 5.0, "a side step is small")
		seen[Vector2i(roundi(t.x), roundi(t.z))] = true
		if t.x > 4.0 and t.x < 16.0:
			part_way += 1
		elif t.x >= 18.0:
			far_end += 1
	assert_gt(seen.size(), 10, "many different goals, not two")
	assert_gt(part_way, 5, "sometimes stops part-way")
	assert_gt(far_end, 5, "still reaches the far end")


func test_pauses_vary_and_some_are_long() -> void:
	var e := _walker()
	GameState.rng.seed = 7
	var shortest := INF
	var longest := 0.0
	for i in 80:
		e._pause_on_route()
		shortest = minf(shortest, e._t)
		longest = maxf(longest, e._t)
	assert_lt(shortest, 2.0)
	assert_gt(longest, 8.0)
