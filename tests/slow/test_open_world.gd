extends GutTest
## Open world surface (data/openworld.json): geography, ground under every route, streaming and the road seam.

var strip: ForestRoute
var surface: OpenSurface


func before_all() -> void:
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(4242)
	strip = ForestRoute.new()
	strip.stream_all = true
	strip.half_w = 50.0
	strip.length = 490.0
	strip.start_straight = 40.0
	strip.road_end = 400.0
	strip.position = Vector3(86.8, 15.0, 14.0)
	add_child(strip)
	strip.build(490.0, 7)
	var material := ShaderMaterial.new()
	material.shader = load("res://world/cave_stylized.gdshader")
	surface = OpenSurface.new()
	add_child(surface)
	surface.set_process(false)
	surface.build(DataDB.openworld, 99, strip, Rect2(-70, -70, 156.8, 156.8), func(_x: float, _z: float) -> float: return 15.0, material)


func after_all() -> void:
	surface.free()
	strip.free()


func _samples(road: Dictionary, step: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var pts: PackedVector3Array = road["points"]
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z)
		var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var n := ceili(a.distance_to(b) / step)
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	return out


func _on_bridge(p: Vector2) -> bool:
	for b in surface.layout.bridges:
		var c: Vector3 = b["center"]
		if p.distance_to(Vector2(c.x, c.z)) < float(b["length"]) * 0.5 + 1.0:
			return true
	return false


func test_every_route_is_dry_and_walkable() -> void:
	var layout := surface.layout
	assert_gt(layout.roads.size(), 8)
	for road in layout.roads:
		var steep := 0
		var wet := 0
		var prev := INF
		for p in _samples(road, 2.0):
			if not surface.owns_world(p.x, p.y) or _on_bridge(p):
				prev = INF
				continue
			var h := layout.height(p.x, p.y)
			if prev != INF and absf(h - prev) > 1.4:   # about 35 degrees over a 2 m step
				steep += 1
			if h < layout.water_y + 0.2 and not layout.in_fen(p.x, p.y):
				wet += 1
			prev = h
		assert_eq(steep, 0, "%s has no climbing steps" % road["id"])
		assert_eq(wet, 0, "%s stays dry" % road["id"])


func test_the_loop_has_two_branches_between_the_same_junctions() -> void:
	var start: Vector3 = surface.layout.road("camp_path")["points"][0]
	var ford: PackedVector3Array = surface.layout.road("ford_path")["points"]
	var camp: PackedVector3Array = surface.layout.road("camp_path")["points"]
	assert_lt(camp[camp.size() - 1].distance_to(ford[0]), 0.5, "the two paths meet")
	assert_almost_eq(start.z - strip.position.z, strip.path_z(start.x - strip.position.x), 0.01, "starts on the forest road")
	var end := ford[ford.size() - 1]
	assert_almost_eq(end.z - strip.position.z, strip.path_z(end.x - strip.position.x), 0.01, "returns to the forest road")


func test_sites_and_encounters_stand_on_dry_gentle_ground() -> void:
	for list in [DataDB.openworld["sites"], DataDB.openworld["encounters"]]:
		for id in list:
			var p := Vector2(list[id]["position"][0], list[id]["position"][1])
			assert_true(surface.owns_world(p.x, p.y), "%s is on the open surface" % id)
			var h := surface.layout.height(p.x, p.y)
			var slope := maxf(absf(surface.layout.height(p.x + 1.0, p.y) - h), absf(surface.layout.height(p.x, p.y + 1.0) - h))
			assert_lt(slope, 0.75, "%s slope" % id)
			assert_gt(h, surface.layout.water_y - 0.5, "%s is not under water" % id)


func test_ground_streams_ahead_along_a_route_and_unloads_behind() -> void:
	var missed := 0
	var error := 0.0
	var route := _samples(surface.layout.road("crag_path"), 6.0)
	for p in route:
		var g := surface.ground(p.x, p.y)
		surface.stream_around(g)
		await get_tree().physics_frame
		var ray := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 1.0, g + Vector3.DOWN * 2.0)
		var hit := surface.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			missed += 1
		else:
			error = maxf(error, absf(float(hit["position"].y) - g.y))
	assert_eq(missed, 0, "solid ground under every step")
	assert_lt(error, 0.35, "collision matches the height function")
	var first := Vector2i((route[0] / OpenSurface.TILE).floor())
	assert_false(first in surface.loaded_keys(), "the starting tile has been retired")
	assert_lt(surface.loaded_keys().size(), 70)


func test_the_forest_road_edge_has_no_gap() -> void:
	var holes := 0
	for x in range(60, 460, 23):
		for side: float in [-1.0, 1.0]:
			var edge := strip.road_world(x, side * strip.half_w)
			surface.ensure_ground(edge)
			await get_tree().physics_frame
			for off: float in [-3.0, -0.5, 0.0, 0.5, 3.0]:
				var q := strip.road_world(x, side * (strip.half_w + off))
				var y := surface.layout.height(q.x, q.z)
				var ray := PhysicsRayQueryParameters3D.create(Vector3(q.x, y + 2.0, q.z), Vector3(q.x, y - 2.0, q.z))
				if surface.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					holes += 1
	assert_eq(holes, 0)


func test_tiles_are_deterministic() -> void:
	var a := surface._tile_payload(Vector2i(2, 3))
	var b := surface._tile_payload(Vector2i(2, 3))
	assert_eq(a["verts"], b["verts"])
	assert_eq(a["trees"], b["trees"])


func test_caches_rest_on_open_ground() -> void:
	assert_gt(DataDB.openworld["caches"].size(), 8)
	for c in DataDB.openworld["caches"]:
		var p := Vector2(c["at"][0], c["at"][1])
		assert_true(surface.owns_world(p.x, p.y), "%s is on the open surface" % c["id"])
		var h := surface.layout.height(p.x, p.y)
		var slope := maxf(absf(surface.layout.height(p.x + 1.0, p.y) - h), absf(surface.layout.height(p.x, p.y + 1.0) - h))
		assert_lt(slope, 0.5, "%s slope" % c["id"])
		assert_gt(h, surface.layout.water_y + 0.2, "%s is dry" % c["id"])
		surface.ensure_ground(Vector3(p.x, h, p.y))
		await get_tree().physics_frame
		var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, h + 12.0, p.y), Vector3(p.x, h - 3.0, p.y))
		var hit := surface.get_world_3d().direct_space_state.intersect_ray(ray)
		assert_false(hit.is_empty(), "%s has ground" % c["id"])
		if not hit.is_empty():
			assert_almost_eq(float(hit["position"].y), h, 0.4, "%s is not inside or under a structure" % c["id"])


func test_each_cache_has_a_walkable_way_from_a_route() -> void:
	var layout := surface.layout
	for c in DataDB.openworld["caches"]:
		var at := Vector2(c["at"][0], c["at"][1])
		var near := Vector2.INF
		for road in layout.roads:
			for p in _samples(road, 2.0):
				if p.distance_to(at) < near.distance_to(at):
					near = p
		var blocked := 0
		var prev := layout.height(near.x, near.y)
		var n := maxi(ceili(near.distance_to(at) / 2.0), 1)
		for k in n:
			var q := near.lerp(at, float(k + 1) / n)
			var h := layout.height(q.x, q.y)
			if h - prev > 1.4 or (h < layout.water_y - 0.4 and not layout.in_fen(q.x, q.y)):
				blocked += 1
			prev = h
		assert_eq(blocked, 0, "%s: %.0f m from the nearest route" % [c["id"], near.distance_to(at)])


func test_walking_meshes_cover_encounters_and_go_round_walls() -> void:
	var maps: Array = [surface.get_world_3d().navigation_map]
	for i in range(1, Region.NAV_CLASSES.size()):
		var m := NavigationServer3D.map_create()
		NavigationServer3D.map_set_active(m, true)
		NavigationServer3D.map_set_cell_size(m, float(Region.NAV_CLASSES[i]["cell"]))
		NavigationServer3D.map_set_cell_height(m, NavigationServer3D.map_get_cell_height(maps[0]))
		maps.append(m)
	surface.add_navigation(maps)
	var nav := surface.navigation
	for i in nav.areas.size():
		for j in range(i + 1, nav.areas.size()):
			assert_false((nav.areas[i]["rect"] as Rect2).intersects(nav.areas[j]["rect"]), "no shared ground")
	var todo: Array = []
	for id in DataDB.openworld["encounters"]:
		var e: Dictionary = DataDB.openworld["encounters"][id]
		if str(e["species"]) in ["ork", "earth_golem", "helmed_skeleton"]:
			todo.append(surface.ground(e["position"][0], e["position"][1]))
	for at: Vector3 in todo:
		var guard := 0
		while not nav.ready_at(at) and guard < 2000:
			guard += 1
			nav.step(at)
			await get_tree().process_frame
		assert_true(nav.ready_at(at), "mesh baked around %s" % at)
	for _i in 240:
		await get_tree().physics_frame
	var golem: Array = DataDB.openworld["encounters"].values().filter(func(e: Dictionary) -> bool: return e["species"] == "earth_golem")[0]["position"]
	for at: Vector3 in todo:
		var big := Vector2(at.x - golem[0], at.z - golem[1]).length() < 1.0   # only the large creature needs the wide meshes
		for m: RID in (maps if big else maps.slice(0, 1)):
			var cp := NavigationServer3D.map_get_closest_point(m, at)
			assert_lt(Vector2(cp.x - at.x, cp.z - at.z).length(), 2.5, "its size class can stand at the encounter %s" % at)
	# from the camp's middle to a point beyond its palisade the path has to use a gate
	var camp := surface.ground(212.0, 280.0)
	var outside := surface.ground(212.0 + 4.0, 312.0)
	var path := NavigationServer3D.map_get_path(maps[0], camp, outside, true)
	var length := 0.0
	for i in path.size() - 1:
		length += path[i].distance_to(path[i + 1])
	assert_gt(path.size(), 1)
	assert_lt(path[path.size() - 1].distance_to(outside), 2.0, "reaches the other side")
	assert_gt(length, camp.distance_to(outside) * 1.1, "goes round through a gate")
	for i in range(1, maps.size()):
		NavigationServer3D.free_rid(maps[i])
