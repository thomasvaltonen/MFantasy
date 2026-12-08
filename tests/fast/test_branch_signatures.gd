extends GutTest


func test_signature_skills_change_an_encounter_and_preserve_existing_saves() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	var enemy := Enemy.new()
	enemy.monster_id = "test_enemy"
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	await get_tree().physics_frame

	var run := GameState.run
	assert_true(run.force_evolve("goblin_brute"))
	enemy.global_position = player.global_position + player.forward() * 1.5
	enemy.state = Enemy.S.TELEGRAPH
	player._use_active(run.skills.active_ids().find("guard_break"))
	assert_eq(enemy.state, Enemy.S.STAGGER)
	assert_gt(enemy.velocity.dot(player.forward()), 0.0)

	assert_true(run.force_evolve("goblin_shadow"))
	enemy.state = Enemy.S.IDLE
	enemy.global_position = player._ground_aim(9.0)["land"]
	player.vitals.mp = player.vitals.max_mp
	player._use_active(run.skills.active_ids().find("echo_lure"))
	assert_eq(enemy.state, Enemy.S.SEARCH)
	assert_almost_eq(enemy._search_pos, enemy.global_position, Vector3.ONE * 0.01)

	assert_true(run.force_evolve("goblin_spore"))
	player.vitals.mp = player.vitals.max_mp
	player._use_active(run.skills.active_ids().find("spore_burst"))
	assert_false(enemy.is_poisoned())
	enemy.global_position = player.global_position + player.forward() * 2.0
	player.global_position += Vector3.RIGHT * 10.0
	player._clock += 0.6
	player._tick_poison_cloud()
	assert_true(enemy.is_poisoned(), "Cloud remains where it was cast.")
	player._clock += 5.0
	player._tick_poison_cloud()
	assert_true(player._poison_cloud.is_empty())

	var old_save := Save.serialize(run, 1)
	old_save["skills"].erase("guard_break")
	old_save["skills"].erase("echo_lure")
	old_save["equipped"].erase("guard_break")
	old_save["equipped"].erase("echo_lure")
	Save.restore(run, old_save)
	assert_true(run.skills.owns("guard_break"))
	assert_true(run.skills.owns("echo_lure"))
	assert_true(run.skills.owns("spore_burst"))
