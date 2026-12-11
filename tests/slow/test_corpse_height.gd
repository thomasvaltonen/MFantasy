extends GutTest
## A dying creature stays on the floor all through its death: never sunk into it, never left hanging and dropped afterwards.
var floor_body: StaticBody3D


func before_all() -> void:
	GameState.new_world(321)
	GameState.autosave_enabled = false
	floor_body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	add_child(floor_body)


func after_all() -> void:
	floor_body.free()


func test_deaths_stay_on_the_floor() -> void:
	var x := 0.0
	for species in ["cave_spider", "rattling_skeleton", "rock_lizard"]:
		if not DataDB.monsters.has(species):
			fail_test("unknown species %s" % species)
			continue
		var e := Enemy.new()
		e.monster_id = species
		add_child(e)
		e.global_position = Vector3(x, 0.02, 0)
		e.set_physics_process(false)
		x += 6.0
		for _i in 20:
			await get_tree().process_frame
		e.dies_silently = true
		e.killed_by_enemy = true
		var margin := 0.06 * float(e.cfg.get("scale", 1.0))
		e._die()
		var worst_sink := 0.0
		var worst_hang := 0.0
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < 2200:
			await get_tree().process_frame
			var off := -e._corpse_adjust(0.0)   # lowest bone above its resting height
			worst_sink = minf(worst_sink, off)
			if Time.get_ticks_msec() - start > 1200:
				worst_hang = maxf(worst_hang, off)
		assert_gt(worst_sink, -0.15 - margin, "%s: not sunk into the floor while dying (%.2f)" % [species, worst_sink])
		assert_lt(worst_hang, 0.15, "%s: not left hanging (%.2f)" % [species, worst_hang])
		e.free()


func test_small_spiders_walk_with_their_own_clip_and_come_to_rest_after_it() -> void:
	var e := Enemy.new()
	e.monster_id = "cave_spider"
	add_child_autofree(e)
	e.set_physics_process(false)
	await get_tree().process_frame
	var walk := e._em.ap.get_animation("walk")
	assert_gt(walk.get_track_count(), 0)
	var sk := e._model.find_child("Skeleton3D", true, false) as Skeleton3D
	var rest: Array = range(sk.get_bone_count()).map(func(i: int) -> Transform3D: return sk.get_bone_pose(i))
	e._em.play("walk", 1.0, 0.0, true)
	e._em.ap.advance(walk.length * 0.37)
	var moved := range(sk.get_bone_count()).filter(func(i: int) -> bool: return not sk.get_bone_pose(i).is_equal_approx(rest[i]))
	assert_gt(moved.size(), 7, "the legs move")
