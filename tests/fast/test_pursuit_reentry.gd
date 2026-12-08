extends GutTest


func test_outdoor_pursuit_can_restart_after_territory_reentry() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	player.set_physics_process(false)
	var enemy := Enemy.new()
	enemy.monster_id = "test_enemy"
	enemy.region_id = "r6"
	enemy.has_anchor = true
	enemy.presence_reason = "patrol"
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	enemy._player = player
	enemy.satiety = 0.0
	enemy.cfg = enemy.cfg.duplicate()
	enemy.cfg["close_range"] = 4.0
	enemy._facing = 0.0
	await get_tree().physics_frame
	var radius := enemy._leash_limit(float(Survival.chase_params(enemy.monster_id, enemy.presence_reason)["leash"]) * 0.65)
	var outside := Vector3(radius + 0.25, 0, 0)
	var inside := Vector3(radius - 0.5, 0, 0)
	enemy.global_position = outside
	player.global_position = outside + Vector3(0, 0, -0.75)
	var detectable_before := enemy._can_notice_player()
	enemy.state = Enemy.S.CHASE
	enemy._tick_chase(1.0 / 60.0)
	var disengaged := enemy.state == Enemy.S.SEARCH and enemy._disengage_t == 4.0
	var cooling_down := not enemy._can_notice_player()
	# Advance the cooldown without simulating unrelated movement or combat.
	enemy._disengage_t = 0.0
	var outside_after_cooldown := enemy._can_notice_player()
	enemy._aggro_t = 1.0
	assert_false(enemy._update_alert(1.0 / 60.0), "aggro memory does not restart the chase outside")
	enemy.alarmed()
	assert_eq(enemy.state, Enemy.S.SEARCH, "a group alarm does not restart the chase outside")
	player.global_position = inside + Vector3(0, 0, -0.75)
	var only_player_inside := enemy._can_notice_player()
	enemy.global_position = inside
	player.global_position = outside + Vector3(0, 0, -0.75)
	var only_enemy_inside := enemy._can_notice_player()
	player.global_position = inside + Vector3(0, 0, -0.75)
	enemy._tick_search(1.0 / 60.0)
	var resumed := enemy.state == Enemy.S.CHASE
	assert_true(detectable_before)
	assert_true(disengaged)
	assert_true(cooling_down)
	assert_false(outside_after_cooldown)
	assert_false(only_player_inside)
	assert_false(only_enemy_inside)
	assert_true(resumed)
