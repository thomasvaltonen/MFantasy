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


## Every way into a building stays open: [middle of the doorway, the direction through it].
const DOORS := [
	[Vector3(-89.0, 0, -7.5), Vector3.RIGHT], [Vector3(35.0, 0, -17.2), Vector3.RIGHT], [Vector3(61.0, 0, -10.8), Vector3.RIGHT],
	[Vector3(54.0, 0, -6.2), Vector3.BACK], [Vector3(-13.0, 0, 36.8), Vector3.BACK], [Vector3(-29.0, 0, 45.3), Vector3.RIGHT],
	[Vector3(-3.0, 0, 45.3), Vector3.RIGHT], [Vector3(9.8, 0, -57.8), Vector3.BACK], [Vector3(-1.2, 0, -66.8), Vector3.RIGHT],
	[Vector3(20.8, 0, -66.8), Vector3.RIGHT], [Vector3(62.0, 0, 13.5), Vector3.RIGHT],
]


func test_no_doorway_is_walled_up() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	await get_tree().physics_frame
	var space := r.get_world_3d().direct_space_state
	var blocked: Array = []
	for door in DOORS:
		var through: Vector3 = door[1]
		var across := through.cross(Vector3.UP)
		for side in [-0.8, 0.0, 0.8]:
			var mid: Vector3 = door[0] + across * float(side) + Vector3(0, 1.0, 0)
			var query := PhysicsRayQueryParameters3D.create(mid - through * 2.5, mid + through * 2.5, 1)
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				blocked.append("door %s at %s" % [door[0], (hit["position"] as Vector3).snapped(Vector3.ONE * 0.1)])
	assert_eq(blocked, [], "every doorway can be walked through")


func test_sleeping_guardians_stand_still_until_someone_comes() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	var still: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and r.is_ancestor_of(e) and e.has_meta("statue"):
			still.append(e)
	assert_gte(still.size(), 5, "the guardians stand in the workshop, the throne hall and by the vault")
	if still.is_empty():
		return
	for i in 20:
		await get_tree().physics_frame
	var one := still[0] as Enemy
	assert_true(one.dormant and one._stone_still, "it stands as a statue")
	assert_true(one.guard_mode, "and it will be hostile when it wakes")
	var at := one.global_position
	for i in 30:
		await get_tree().physics_frame
	assert_almost_eq(one.global_position.distance_to(at), 0.0, 0.1, "it does not move")
	one.wake()
	for i in 5:
		await get_tree().physics_frame
	assert_false(one._stone_still, "waking sheds the stillness")


func test_reading_the_whole_history_pays_once() -> void:
	GameState.new_world(41)
	var run := GameState.run
	for h in DwarfCity.HISTORY.slice(0, -1):
		run.discover("obj_carving_" + str(h[0]))
	assert_false(DwarfCity.check_history(run), "one carving short")
	run.discover("obj_carving_" + str(DwarfCity.HISTORY[-1][0]))
	assert_true(DwarfCity.check_history(run), "the last one completes it")
	assert_false(DwarfCity.check_history(run), "and it pays once")


func test_the_city_has_loot_that_can_be_reached() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	await get_tree().physics_frame
	var items: Array = GameState.world.region("r4")["items"]
	assert_gte(items.size(), 5, "mushrooms, ore and equipment lie about")
	var space := r.get_world_3d().direct_space_state
	var buried: Array = []
	for it in items:
		var p := Vector3(it["pos"][0], it["pos"][1], it["pos"][2])
		var body := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.2
		body.shape = ball
		body.transform.origin = p + Vector3(0, 0.45, 0)
		body.collision_mask = 1
		if not space.intersect_shape(body, 1).is_empty() or p.y < -0.5:
			buried.append("%s at %s" % [it["type"], p.round()])
	assert_eq(buried, [], "nothing lies inside the stonework or under water")

