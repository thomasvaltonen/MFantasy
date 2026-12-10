extends GutTest
## The dwarf city (area r4): the stonework is built, the carvings can be read, and the guardians left on watch fight everything but each other.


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
	while not done[0] and frames < 6000:
		frames += 1
		await get_tree().physics_frame
	return r


func test_the_city_stands_and_its_guardians_are_on_watch() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	var city := r.get_node_or_null("DwarfCity") as DwarfCity
	assert_not_null(city, "the city is built")
	if city == null:
		return
	var told := {}
	for c in city.get_children():
		if c is CityCarving:
			told[(c as CityCarving).entry[0]] = true
			assert_gte((c as CityCarving).appraise_lines(1).size(), 2, "a carving tells something at the first level")
	assert_eq(told.size(), DwarfCity.HISTORY.size(), "every part of the history has its carving")
	var guards: Array = []
	var others: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and e.region_id == "r4" and r.is_ancestor_of(e):
			(guards if e.guard_mode else others).append(e)
	assert_gt(guards.size(), 3, "golems keep watch")
	assert_gt(others.size(), 0, "other creatures live at the edges")
	if guards.size() < 2 or others.is_empty():
		return
	assert_true((guards[0] as Enemy)._is_foe(others[0]), "a guard attacks other creatures")
	assert_true((others[0] as Enemy)._is_foe(guards[0]), "and they know it")
	assert_false((guards[0] as Enemy)._is_foe(guards[1]), "guards do not fight each other")
	assert_eq((guards[0] as Enemy).attitude(), "hostile", "a guard never lets the player pass as a friend")


## Paving and toppled statues have no collision under their whole shape, so there must be cave floor right below them.
func test_nothing_hangs_over_a_dip_or_the_chasm() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	var paving := 0
	var lying := 0
	var hanging: Array = []
	var city := r.get_node("DwarfCity")
	var boxes: Array = []   # [bounds, is paving]; the paving stones are merged into the buildings' meshes and keep their bounds
	for kit in city.get_children():
		for b in kit.get_meta("paving_boxes", []):
			boxes.append([b, true])
	for n in city.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("lying"):
			boxes.append([mi.global_transform * mi.get_aabb(), false])
	for entry in boxes:
		var box: AABB = entry[0]
		var is_paving: bool = entry[1]
		paving += 1 if is_paving else 0
		lying += 0 if is_paving else 1
		var top := box.end.y if is_paving else 0.0
		for fx in [0.15, 0.5, 0.85]:
			for fz in [0.15, 0.5, 0.85]:
				var x := box.position.x + box.size.x * float(fx)
				var z := box.position.z + box.size.z * float(fz)
				var floor_y := r.cave.sdf.floor_y(x, z, top + 2.0, top - 8.0)
				if floor_y < top - (0.2 if is_paving else 0.8):
					hanging.append("%s at (%.1f, %.1f)" % ["paving" if is_paving else "statue", x, z])
	assert_gt(paving, 100, "the roads are paved")
	assert_gt(lying, 1, "the toppled statues are there")
	assert_eq(hanging, [], "nothing hangs in the air")


## How much of a carving (share of nine points on its face) is in view from the best place a player can stand in front of it.
func _best_view(r: Region, at: Vector3, yaw: float, width: float) -> float:
	var front := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	var right := Basis(Vector3.UP, yaw) * Vector3(1, 0, 0)
	var space := r.get_world_3d().direct_space_state
	var best := 0.0
	for far in [2.5, 3.2, 4.0, 5.0]:
		for side in [0.0, -1.2, 1.2]:
			var feet: Vector3 = at + front * far + right * side
			var floor_y := r.cave.sdf.floor_y(feet.x, feet.z, 1.2, -1.5)
			if floor_y == -INF or [0.5, 1.0, 1.5].any(func(h: float) -> bool: return r.cave.sdf.air(Vector3(feet.x, floor_y + h, feet.z)) > -0.25):
				continue
			var body := PhysicsShapeQueryParameters3D.new()
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.35
			capsule.height = 1.4
			body.shape = capsule
			body.transform.origin = Vector3(feet.x, floor_y + 0.9, feet.z)
			body.collision_mask = 1
			if not space.intersect_shape(body, 1).is_empty():
				continue
			var eye := Vector3(feet.x, floor_y + 1.5, feet.z)
			var seen := 0
			for u in [-0.38, 0.0, 0.38]:
				for h in [1.1, 2.1, 3.1]:
					var point: Vector3 = at + right * width * float(u) + front * 0.3 + Vector3(0, h, 0)
					if r.cave.sdf.air(point) < 0.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, point, 1)).is_empty():
						seen += 1
			best = maxf(best, seen / 9.0)
	return best


func test_every_carving_can_be_seen_from_the_floor() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	await get_tree().physics_frame
	for p in DwarfCity.PANELS:
		var share := _best_view(r, Vector3(p[1], 0, p[2]), p[3], p[4])
		assert_gt(share, 0.75, "the %s carving at (%.1f, %.1f) is in view (%d%%)" % [p[0], p[1], p[2], int(share * 100)])

