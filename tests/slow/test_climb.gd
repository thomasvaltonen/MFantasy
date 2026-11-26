extends GutTest
## Hämähäkit kiipeävät seinää, kun kohde on ylempänä eikä reitti vie sinne; muut eivät.


func _box(parent: Node, pos: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var s := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	s.shape = bs
	b.add_child(s)
	b.position = pos
	parent.add_child(b)


func _climb_result(species: String) -> float:
	GameState.new_world(3)
	GameState.new_run()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var root := Node3D.new()
	vp.add_child(root)
	_box(root, Vector3(0, -0.5, 0), Vector3(40, 1, 40))      # lattia
	_box(root, Vector3(8, 2.5, 0), Vector3(6, 5, 10))        # korkea hylly, pinta y = 5
	var e := Enemy.new()
	e.monster_id = species
	e.position = Vector3(0, 0.1, 0)
	root.add_child(e)
	for _i in 20:
		await get_tree().physics_frame
	e.set_physics_process(false)
	var target := Vector3(8, 5.0, 0)
	var best := 0.0
	for _i in 600:
		# pelin järjestys: painovoima, tilan liike (_move_to), siirto
		if e.is_on_floor():
			e.velocity.y = 0.0
		else:
			e.velocity.y -= Enemy.GRAVITY / 60.0
		e.state = Enemy.S.CHASE
		e._move_to(target, 3.0, 1.0 / 60.0)
		e.move_and_slide()
		await get_tree().physics_frame
		best = maxf(best, e.global_position.y)
		if best > 4.9 and e.global_position.x > 5.2 and e.is_on_floor():
			break
	print("CLIMB ", species, " korkein ", best, " loppu ", e.global_position)
	return e.global_position.y


func test_spider_climbs_up_to_a_ledge() -> void:
	var y: float = await _climb_result("rock_spider")
	assert_gt(y, 4.8, "hämähäkki on hyllyn päällä")


func test_others_do_not_climb() -> void:
	var y: float = await _climb_result("golem_large")
	assert_lt(y, 2.0, "muut eivät kiipeä")
