extends GutTest
## Places where two enemy systems meet (review 13.12.): holding the edge vs. standing next to it, den errands vs. lost-player searches,
## creature fights vs. nest reinforcements, the summon's lure, and blows that move the territory anchor.

var _player: Player


func before_each() -> void:
	GameState.new_run(1)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_physics_process(false)


func _enemy(id := "rattling_skeleton") -> Enemy:
	var e := Enemy.new()
	e.monster_id = id
	e.region_id = "r1"
	e.has_anchor = true
	e.presence_reason = "patrol"
	add_child_autofree(e)
	e.set_physics_process(false)
	e._player = _player
	e.satiety = 0.0
	return e


func _limit(e: Enemy) -> float:
	return e._leash_limit(float(Survival.chase_params(e.monster_id, e.presence_reason)["leash"]))


## Returns how many times the state flipped between chasing and holding.
func _flips(e: Enemy) -> int:
	var flips := 0
	for _i in 20:
		var before := e.state
		if e.state == Enemy.S.CHASE:
			e._tick_chase(1.0 / 60.0)
		elif e.state == Enemy.S.SEARCH:
			e._tick_search(1.0 / 60.0)
		if e.state != before:
			flips += 1
	return flips


func test_standing_next_to_a_holding_creature_does_not_flicker() -> void:
	var e := _enemy()
	await get_tree().physics_frame
	e.global_position = Vector3(_limit(e) + 1.0, 0, 0)
	_player.global_position = e.global_position + Vector3(2.5, 0, 0)
	e._hold_ground("territory limit")
	assert_lt(_flips(e), 3)


func test_a_cut_short_den_errand_does_not_make_the_next_search_a_long_trip() -> void:
	var e := _enemy()
	e.tribe_search(Vector3(20, 0, 0))
	e._player.global_position = Vector3(0, 0, 60)
	e._notice()
	e._begin_search()
	assert_false(e._search_trip)


func test_a_resident_killed_by_another_creature_brings_no_reinforcements() -> void:
	var nest := Nest.new()
	add_child_autofree(nest)
	nest.set_physics_process(false)
	var e := _enemy()
	nest.residents.append(e)
	nest.org = {"reinforce": 2, "respond_r": 100.0}
	var other := _enemy()
	nest.residents.append(other)
	e.killed_by_enemy = true
	nest._org_resident_died(e)
	assert_eq(nest._sent.size(), 0)


func test_blows_cannot_drag_the_territory_away_from_home() -> void:
	var e := _enemy()
	for i in range(1, 9):
		e.global_position = Vector3(i * 10.0, 0, 0)
		e.hp = e.max_hp
		e.take_hit(1.0, _player.global_position, 0.0, false, false, false, _player)
	assert_lte(e._engage_at.distance_to(e._home_center()), float(DataDB.survival["chase"]["errand_max_m"]) + 0.01)


func test_the_summon_can_draw_back_a_creature_it_struck() -> void:
	var fire := FireElemental.new()
	add_child_autofree(fire)
	fire.set_physics_process(false)
	var e := _enemy()
	e.state = Enemy.S.CHASE
	fire._lure()
	assert_eq(e.state, Enemy.S.HUNT)
	e.take_hit(1.0, fire.global_position, 0.0, true, false, false, fire)
	e._tick_stagger(5.0)
	fire._lure()
	assert_eq(e.state, Enemy.S.HUNT)


func test_no_alarm_reaches_a_player_who_just_loaded_or_slipped_away() -> void:
	var e := _enemy()
	_player.arrival_safe_t = 5.0
	e.alarmed()
	e.heard_combat()
	assert_eq(e.state, Enemy.S.IDLE, "just loaded")
	_player.arrival_safe_t = 0.0
	_player.slipped_t = 4.0
	e.alarmed()
	assert_eq(e.state, Enemy.S.IDLE, "slipped away")
	_player.slipped_t = 0.0
	e.alarmed()
	assert_eq(e.state, Enemy.S.CHASE)


func test_striking_ends_the_calm() -> void:
	var e := _enemy()
	_player.arrival_safe_t = 5.0
	e.take_hit(1.0, _player.global_position, 0.0, false, false, false, _player)
	assert_eq(_player.arrival_safe_t, 0.0)


func test_a_hidden_ambusher_cannot_be_bitten() -> void:
	var e := _enemy()
	e.hide_for_ambush()
	var hp := e.hp
	e.take_hit_by_enemy(5.0, Vector3.ZERO, 0.0, _enemy())
	assert_eq(e.hp, hp)


func test_a_ranged_hit_counts_as_trading_blows() -> void:
	var e := _enemy()
	await get_tree().physics_frame
	_player.global_position = Vector3(3, 0, 0)
	_player.immortal = true
	var shot := EnemyProjectile.launch(e.get_parent(), _player.global_position + Vector3(0.5, 0, 0), Vector3.LEFT, 5.0, 1.0, "test", _player)
	autoqfree(shot)
	shot.shooter = e
	shot._physics_process(0.01)
	assert_true(e.engaged_with_player())


func test_a_growling_guard_attacks_if_you_stay_in_sight() -> void:
	var e := _enemy("young_golem")
	e.has_anchor = false
	await get_tree().physics_frame
	var trig := e._territory_trigger()
	_player.global_position = Vector3(0, 0, -trig * 1.5)
	e._facing = 0.0
	for _i in 60:
		e._territorial_warning(1.0 / 60.0)
	assert_eq(e.state, Enemy.S.IDLE, "a second to get out of sight")
	for _i in 90:
		if e.state != Enemy.S.IDLE:
			break
		e._territorial_warning(1.0 / 60.0)
	assert_eq(e.state, Enemy.S.CHASE)


func test_an_errand_creature_deals_with_someone_right_next_to_it() -> void:
	var e := _enemy()
	await get_tree().physics_frame
	e.tribe_search(Vector3(40, 0, 0))
	e.global_position = Vector3(40, 0, 0)
	_player.global_position = Vector3(42, 0, 0)
	assert_true(e._may_start_on_player())
	e._notice()
	e._tick_chase(1.0 / 60.0)
	assert_ne(e.state, Enemy.S.SEARCH, "fights where it stands")
	e.global_position = Vector3(46, 0, 0)
	_player.global_position = Vector3(52, 0, 0)
	e.state = Enemy.S.CHASE
	e._tick_chase(1.0 / 60.0)
	assert_eq(e.state, Enemy.S.SEARCH, "does not follow you off")
