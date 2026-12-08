extends GutTest
## No area is locked (docs/plans/world/suunnitelma_luola.md V3), so every way into a hard area must leave room to turn back: nothing may already have seen you where you arrive.
## Prints the length of the route out and what lives along it (for the notes).


func _build(rid: String) -> Region:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(rid, false)
	var frames := 0
	while not done[0] and frames < 3000:
		frames += 1
		await get_tree().physics_frame
	for _i in 6:
		await get_tree().physics_frame
	return r


## Creatures that would notice something standing at `p` right away (inside their sight, or a territory or a giant's warning ground, with a clear line).
func _watchers(r: Region, p: Vector3) -> Array:
	var out: Array = []
	var space := r.get_world_3d().direct_space_state
	for c in r.get_children():
		var e := c as Enemy
		if e == null or e.is_dead or (e.giant == null and float(Ecology.species(e.monster_id).get("rank", 99.0)) <= 2.5):   # the small and weak are no threat to turn back from
			continue
		var reach := float(e.cfg["sight_range"])
		if e.giant != null:
			reach = float(e.cfg["attention"]["warn_m"])
		elif e.temper_of() == "territorial":
			reach = float(e.cfg.get("close_range", 3.0)) * 2.0
		elif e.temper_of() == "passive":
			continue
		var d := e.global_position.distance_to(p)
		if d > reach:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.0, 0), e.global_position + Vector3(0, 1.0, 0), 1)
		if space.intersect_ray(q).is_empty():
			out.append("%s %.0f m" % [e.monster_id, d])
	return out


func test_arrivals_leave_room_to_turn_back() -> void:
	GameState.new_world(7)
	GameState.new_run()
	for rid in ["r2", "r3", "r4", "r5", "r6"]:
		var r: Region = await _build(rid)
		for t in r.def["transitions"]:
			var p: Vector3 = r.arrival[str(t["id"])]
			var w := _watchers(r, p)
			gut.p("ARRIVE %s %s watchers %s" % [rid, t["id"], str(w)])
			assert_eq(w, [], "%s/%s: nothing sees you as you arrive" % [rid, t["id"]])
		r.get_parent().queue_free()
		await get_tree().physics_frame


func test_route_out_is_measured() -> void:
	GameState.new_world(7)
	GameState.new_run()
	var total := 0.0
	var legs := [["r1", "", "to_r2"], ["r2", "from_r1", "to_r3"], ["r3", "from_r2", "to_r6"]]
	for leg in legs:
		var r: Region = await _build(leg[0])
		var from: Vector3 = r.spawn_point() if leg[1] == "" else r.arrival[leg[1]]
		var to: Vector3 = r.arrival[leg[2]]
		var map: RID = r.get_world_3d().navigation_map
		var path := PackedVector3Array()
		for _i in 240:   # the navigation map is synchronised a few frames after the build
			path = NavigationServer3D.map_get_path(map, from, to, true)
			if not path.is_empty() and path[path.size() - 1].distance_to(to) < 6.0:
				break
			await get_tree().physics_frame
		var length := 0.0
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
		total += length
		var reached := not path.is_empty() and path[path.size() - 1].distance_to(to) < 6.0
		var near := {}
		for c in r.get_children():
			var e := c as Enemy
			if e == null:
				continue
			var best := INF
			for q in path:
				best = minf(best, e.global_position.distance_to(q))
			if best < 14.0:
				near[e.monster_id] = int(near.get(e.monster_id, 0)) + 1
		gut.p("ROUTE %s %.0f m reached=%s near=%s" % [leg[0], length, str(reached), str(near)])
		assert_true(reached and length > 20.0, "%s: a way through exists" % leg[0])
		r.get_parent().queue_free()
		await get_tree().physics_frame
	gut.p("ROUTE total %.0f m" % total)

