extends GutTest
## A search sent by the den walks the whole way to the alarm spot (it used to stop after 3 s; user report 11.12.2026).


func _member() -> Enemy:
	GameState.new_run(1)
	var e := Enemy.new()
	e.monster_id = "cave_spider"
	e.region_id = "r2"
	e.has_anchor = true
	e.presence_reason = "patrol"
	add_child_autofree(e)
	e.set_physics_process(false)
	return e


func test_den_errand_keeps_walking_past_three_seconds() -> void:
	var e := _member()
	e.global_position = Vector3.ZERO
	e.tribe_search(Vector3(30, 0, 0))
	for i in 80:   # 8 s
		e._tick_search(0.1)
	assert_eq(e.state, Enemy.S.SEARCH, "still searching")
	assert_gt(e.velocity.x, 0.5, "it is still moving toward the spot after 8 s (the old cap stopped at 3 s)")


func test_plain_search_still_stops_after_three_seconds() -> void:
	var e := _member()
	e.global_position = Vector3.ZERO
	e.state = Enemy.S.SEARCH
	e._search_pos = Vector3(30, 0, 0)
	e._t = 0.0
	for i in 80:
		e._tick_search(0.1)
	assert_lt(absf(e.velocity.x), 0.5, "a lost-player search stands still after 3 s")
