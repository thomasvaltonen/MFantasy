extends GutTest
## A wounded creature that ran from the player stays away: no timed U-turn into a suicide attack (11.12.2026 user report, scratcher).

var _player: Player


func before_each() -> void:
	GameState.new_run(1)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_physics_process(false)


func _hurt_runner(region := "r1") -> Enemy:
	var e := Enemy.new()
	e.monster_id = "rattling_skeleton"
	e.region_id = region
	e.has_anchor = true
	e.presence_reason = "patrol"
	add_child_autofree(e)
	e.set_physics_process(false)
	e._player = _player
	e.hp = e.max_hp * 0.2
	e._flee_used = true
	e._begin_flee(_player, 3.5, true)
	return e


func test_contact_broken_it_hides_and_does_not_return_on_a_timer() -> void:
	_player.global_position = Vector3(40, 0, 0)
	var e := _hurt_runner()
	e.global_position = Vector3.ZERO
	var hp0 := e.hp
	for i in 150:   # 15 s, far longer than the old 3.5 s retreat
		e._tick_flee(0.1)
	assert_ne(e.state, Enemy.S.CHASE, "no U-turn after the timer")
	assert_true(e._hurt_hidden, "it hides once contact is broken")
	assert_gt(e.hp, hp0, "it recovers while hiding")


func test_recovered_creature_returns_to_normal_and_may_retreat_again() -> void:
	_player.global_position = Vector3(40, 0, 0)
	var e := _hurt_runner()
	e.global_position = Vector3.ZERO
	e.hp = e.max_hp * 0.7
	e._tick_flee(0.1)
	e._tick_flee(0.1)
	assert_eq(e.state, Enemy.S.IDLE, "recovered: back to normal")
	assert_false(e._flee_used, "a later wound can make it retreat again")


func test_other_regions_keep_the_old_timed_retreat() -> void:
	_player.global_position = Vector3(40, 0, 0)
	var e := _hurt_runner("r5")
	e.global_position = Vector3.ZERO
	for i in 40:
		e._tick_flee(0.1)
	assert_eq(e.state, Enemy.S.CHASE, "old behaviour outside the smarter-chase regions")
