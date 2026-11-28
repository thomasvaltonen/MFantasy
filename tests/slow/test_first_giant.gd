extends GutTest
## The first giant a player can meet (docs/suunnitelma_luola.md V2): it lives in the second area, calm, under the main route, with side passages it cannot enter.

var _region: Region


func before_all() -> void:
	GameState.new_world(7)
	GameState.new_run()


func before_each() -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	_region = Region.new()
	vp.add_child(_region)
	_region.build("r2", false)
	var done := [false]
	_region.build_finished.connect(func() -> void: done[0] = true)
	var frames := 0
	while not done[0] and frames < 3000:
		frames += 1
		await get_tree().physics_frame
	for _i in 5:
		await get_tree().physics_frame


func test_giant_lives_calmly_below_and_is_visible_from_above() -> void:
	var giants: Array = get_tree().get_nodes_in_group("giants")
	assert_eq(giants.size(), 1, "one giant in the second area")
	if giants.is_empty():
		return
	var g := giants[0] as Enemy
	var def := DataDB.region_def("r2")
	var home: Dictionary = def["giants"][0]
	assert_lt(absf(g.global_position.y - float(home["y"])), 3.0, "on the lower level")
	assert_false(g.dormant or g.provoked)
	var a: Dictionary = g.cfg["attention"]
	var spawn := Vector2(float(def["spawn"][0]), float(def["spawn"][1]))
	assert_gt(spawn.distance_to(Vector2(g.global_position.x, g.global_position.z)), float(a["notice_m"]), "not on the doorstep")
	# seen from the level above: some point of the upper floor has a clear line to its body
	var space := _region.get_world_3d().direct_space_state
	var target := g.global_position + Vector3(0, float(g.cfg["height"]) * float(g.cfg["scale"]) * 0.5, 0)
	var seen := 0
	for x in range(-14, 15, 2):
		for z in range(-10, 11, 2):
			var f := _region.floor_near(float(x), float(z), 13.0)
			if f.y == -INF or f.y < g.global_position.y + 8.0:
				continue
			var q := PhysicsRayQueryParameters3D.create(f + Vector3(0, 1.2, 0), target, 1)
			if space.intersect_ray(q).is_empty():
				seen += 1
	gut.p("upper points that see the giant: %d" % seen)
	assert_gt(seen, 0, "it can be seen from high up")


func test_it_cannot_enter_the_narrow_passages() -> void:
	var g := (get_tree().get_nodes_in_group("giants")[0]) as Enemy
	var narrow := 0
	for t in DataDB.region_def("r2")["cave"]["tubes"]:
		var r = t["radius"]
		var rad := float(r[0]) if r is Array else float(r)
		var a: Array = (t["points"] as Array)[0]
		if rad < g.body_radius and Vector2(float(a[0]) - g.global_position.x, float(a[2]) - g.global_position.z).length() < 22.0 and float(a[1]) < 2.0:
			narrow += 1
	assert_gt(narrow, 0, "a way out that the giant does not fit")


func test_its_hoard_lies_on_the_same_level() -> void:
	var def := DataDB.region_def("r2")
	var home: Dictionary = def["giants"][0]
	var near := 0
	for c in (GameState.world.region("r2")["chests"] as Array):
		if str(c["kind"]) == "cache" and Vector2(float(c["pos"][0]) - float(home["pos"][0]), float(c["pos"][2]) - float(home["pos"][1])).length() < 6.0:
			near += 1
			assert_lt(absf(float(c["pos"][1]) - float(home["y"])), 4.0, "cache beside the giant, not on the level above")
	assert_eq(near, 1)
