extends GutTest
## F8 reports of 13.12.2026: an ambush prompt for a hidden spider, and unawakened golems that moved.

var _player: Player


func before_each() -> void:
	GameState.new_run(1)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_physics_process(false)


func _enemy(id: String) -> Enemy:
	var e := Enemy.new()
	e.monster_id = id
	e.region_id = "r2"
	add_child_autofree(e)
	e.set_physics_process(false)
	e._player = _player
	return e


func test_a_hidden_spider_cannot_be_ambushed() -> void:
	var e := _enemy("cave_spider")
	await get_tree().physics_frame
	e.hide_for_ambush()
	_player.sneaking = true
	_player.global_position = e.global_position - e.forward() * 1.5
	assert_null(_player._ambush_candidate())
	var hp := e.hp
	e.take_hit(50.0, _player.global_position, 0.0, true, true, false, _player)
	assert_eq(e.hp, hp)
	assert_false(e.visible)


func test_an_unawakened_golem_does_not_move() -> void:
	var e := _enemy("young_golem")
	await get_tree().physics_frame
	e.dormant = true   # laid asleep by a nest or as a sentinel: no "statue" meta
	e._update_visuals(0.1)
	var players := e._model.find_children("*", "AnimationPlayer", true, false)
	assert_gt(players.size(), 0)
	for a: AnimationPlayer in players:
		assert_eq(a.speed_scale, 0.0)
	e.wake()
	e._update_visuals(0.1)
	for a: AnimationPlayer in players:
		assert_gt(a.speed_scale, 0.0)
