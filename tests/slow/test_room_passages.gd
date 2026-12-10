extends GutTest
## The room features must not cut or lengthen a passage: walking distances between every pair of rooms are compared with and without them
## (10.12.2026: three rooms' solid pieces made one walk 29 -> 88 m; a reachability check alone missed it because a long way round existed).

const SLACK := 1.08   ## allowed relative lengthening, plus 2 m


func _lengths(rid: String) -> Dictionary:
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(rid, false)
	var guard := 0
	while not done[0] and guard < 3000:
		guard += 1
		await get_tree().physics_frame
	for i in 20:
		await get_tree().physics_frame
	var map: RID = r.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map)
	await get_tree().physics_frame
	var spaces: Dictionary = r.def.get("spaces", {})
	var pts := {}
	for k in spaces:
		var hall: Array = spaces[k]["hall"]
		var best: Variant = null
		for o in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4), Vector2(0.3, 0.3), Vector2(-0.3, -0.3)]:
			var f := r.floor_near(float(hall[0]) + o.x * float(hall[3]), float(hall[2]) + o.y * float(hall[4]), float(hall[1]) + 2.0)
			if f.y != -INF:
				var p := NavigationServer3D.map_get_closest_point(map, f + Vector3.UP * 0.2)
				if p.distance_to(f) < 1.0:
					best = p
					break
		if best != null:
			pts[k] = best
	var out := {}
	var keys := pts.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var path := NavigationServer3D.map_get_path(map, pts[keys[i]], pts[keys[j]], true)
			var l := 0.0
			for n in path.size() - 1:
				l += path[n].distance_to(path[n + 1])
			if path.is_empty() or path[path.size() - 1].distance_to(pts[keys[j]]) > 1.5:
				l = -1.0
			out["%s-%s" % [keys[i], keys[j]]] = [l, pts[keys[i]], pts[keys[j]]]
	return out


func test_features_do_not_lengthen_any_walk() -> void:
	var keep: Dictionary = DataDB.room_features
	for rid in ["r1", "r2", "r3", "r5"]:
		DataDB.room_features = {}
		var without: Dictionary = await _lengths(rid)
		DataDB.room_features = keep
		var with: Dictionary = await _lengths(rid)
		var worse: Array = []
		for k in without:
			var a: float = without[k][0]
			var b: float = with[k][0] if with.has(k) else -1.0
			if a > 0.0 and (b < 0.0 or b > a * SLACK + 2.0):
				worse.append("%s %.0f -> %.0f m" % [k, a, b])
		print("PASSAGES ", rid, " pairs ", without.size(), " worse ", worse.size(), " ", worse.slice(0, 12))
		assert_gt(without.size(), 40, "%s: rooms were measured" % rid)
		assert_eq(worse, [], "%s: no walk gets longer" % rid)
