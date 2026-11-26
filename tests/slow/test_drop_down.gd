extends GutTest
## Jahtaava vihollinen pääsee alas korokkeelta, jolta ei ole kulkureittiä (pudottautuminen reunalta). Oikea alue: aloitusalueen porraskoroke.


func test_chasing_enemy_drops_off_a_ledge_toward_the_target() -> void:
	GameState.new_world(7)
	GameState.new_run()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r1")
	for _i in 120:
		await get_tree().physics_frame
	var e: Enemy
	for c in r.get_children():
		if c is Enemy and (c as Enemy).monster_id == "golem_large":
			e = c
	assert_not_null(e)
	e.global_position = r.floor_at(-9.6, -38.4) + Vector3(0, 0.15, 0)   # porraskorokkeen päällä, josta ison olennon kulkuverkko ei yhdisty
	e.velocity = Vector3.ZERO
	for _i in 30:
		await get_tree().physics_frame
	var y0 := e.global_position.y
	var target := r.floor_at(-6.0, -30.0)
	assert_lt(target.y, y0 - 1.0, "kohde on alempana")
	var best := y0
	for _i in 480:
		e.state = Enemy.S.CHASE
		e._move_to(target, 3.0, 1.0 / 60.0)
		await get_tree().physics_frame
		best = minf(best, e.global_position.y)
		if best < y0 - 1.5:
			break
	print("DROP y0 ", y0, " lowest ", best, " pos ", e.global_position)
	assert_lt(best, y0 - 1.5, "olento pääsi alas korokkeelta")
