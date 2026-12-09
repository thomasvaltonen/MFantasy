extends GutTest
## Ulkoalue: kasvillisuus, kylä ja tasainen kylämaa.

var region: Region


func before_all() -> void:
	region = Region.new()
	add_child(region)
	region.build("r6", true)


func after_all() -> void:
	region.free()


func test_outdoor_has_forest_grass_and_village() -> void:
	assert_not_null(region.outdoor, "ulkoalueella on ympäristö")
	var st: Dictionary = region.outdoor.stats
	assert_gte(int(st["trees"]), 30, "metsää")
	assert_gte(int(st["grass"]), 500, "ruohoa")
	assert_gte(int(st["houses"]), 3, "kylän taloja")
	print("OUTDOOR_MS ", st["ms"], " ", st.get("ms_parts", {}), " village ", st.get("village_parts", {}), " clumps ", st.get("clumps_ms", 0))
	assert_lt(int(st["ms"]), 8000, "ulkoalueen rakennus kohtuullisessa ajassa")


func test_village_ground_is_flat() -> void:
	var c: Vector2 = region.outdoor.village_center
	var lo := INF
	var hi := -INF
	for dx in [-8.0, 0.0, 8.0]:
		for dz in [-8.0, 0.0, 8.0]:
			var y := region.floor_at(c.x + dx, c.y + dz).y   # kylä on metsätien päässä (kaistan maa)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	assert_lt(hi - lo, 1.2, "kylän maa on tasaista")


func test_caves_have_no_outdoor() -> void:
	for rid in DataDB.regions["regions"]:
		if rid != "r6":
			assert_false(DataDB.region_def(rid).has("outdoor"), "%s on luola" % rid)


func test_game_credits_file_has_only_used_pack_names() -> void:
	var f := FileAccess.open("res://assets/CREDITS_GAME.md", FileAccess.READ)
	assert_not_null(f)
	var t := f.get_as_text()
	assert_true("Quaternius" in t and "Poly Haven" in t)


# --- Uudelleensuunnittelu (docs/plans/world/suunnitelma_ulkoalue.md, O1-O8) ---

func test_route_is_free_of_trees_and_forest_lines_it() -> void:
	var o: Outdoor = region.outdoor
	var pts: Array = o.cfg["route"]["points"]
	assert_gte(pts.size(), 2, "reitti on datassa")
	var half := float(o.cfg["route"]["width"]) * 0.5
	var near := 0
	for p in o.tree_points:
		var d := o._route_dist((p as Vector2).x, (p as Vector2).y)
		var b: Dictionary = o.cfg.get("barrier", {})
		if not b.is_empty() and absf(((p as Vector2) - Vector2(float(b["point"][0]), float(b["point"][1]))).dot(Vector2(float(b["normal"][0]), float(b["normal"][1])).normalized())) < 3.0:
			continue   # tien tukko: tarkoituksella reitin poikki, kierto metsätien kautta
		assert_gte(d, half, "reitti on puuton (puu %s, etäisyys %.1f)" % [str(p), d])
		if d < 14.0:
			near += 1
	assert_gte(near, 10, "reitin reunoilla on metsää (%d puuta 14 m:n sisällä); ulkoalueen tie on lyhyt, pitkä metsätie on oma alueensa" % near)


## 4.12.2026: laakson reitti päättyy solaan, josta metsätie (noin 1 km) jatkuu kylän portille; kylä ei ole laaksossa.
func test_route_leads_through_the_forest_road_to_the_village_gate() -> void:
	var o: Outdoor = region.outdoor
	var f: ForestRoute = region.forest
	assert_not_null(f, "metsätie on osa ulkoaluetta")
	var pts: Array = o.cfg["route"]["points"]
	var last := Vector2(float(pts[pts.size() - 1][0]), float(pts[pts.size() - 1][1]))
	var start := f.road_world(0.0, 0.0)
	assert_lt(last.distance_to(Vector2(start.x, start.z)), 20.0, "laakson reitti päättyy metsätien alkuun")
	var gate := f.road_world(float(region.def["strip"]["village_x"]) - o.village_radius, 0.0)
	assert_lt(Vector2(gate.x, gate.z).distance_to(o.village_center), o.village_radius + 2.0, "metsätie päättyy kylän portille")
	assert_gt(o.village_center.distance_to(Vector2(region.spawn_point().x, region.spawn_point().z)), 350.0, "kylä on noin 400 m päässä luolansuusta")
	assert_gt(last.distance_to(o.village_center), o.village_radius * 0.7, "portti on kylän reunalla")


func test_road_join_and_streamed_presentation_keep_campaign_ground() -> void:
	var road := region.forest
	road.stream_around(road.position)
	assert_eq(road.streamed_terrain_chunks(), int(road.stats["chunks"]))
	var near_ground := road._terrain_bodies[0] as StaticBody3D
	var far_ground := road._terrain_bodies[int(road.stats["chunks"]) - 1] as StaticBody3D
	var near_terrain := road._terrain_visuals[0]
	var near_vegetation := road._vegetation_visuals[0]
	assert_eq(near_terrain.material_override, region.cave.material)
	var first_batch := near_vegetation.get_child(0) as MultiMeshInstance3D
	var original := first_batch.multimesh.get_instance_transform(0)

	await get_tree().physics_frame
	var missing := 0
	var max_step := 0.0
	for z in range(-4, 5):
		var previous := INF
		for i in range(-10, 11):
			var point := road.position + Vector3(float(i) * 0.1, 0.0, float(z))
			var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 5, point + Vector3.DOWN * 5, 1)
			var hit := road.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty():
				missing += 1
				continue
			var height := (hit["position"] as Vector3).y
			if previous != INF:
				max_step = maxf(max_step, absf(height - previous))
			previous = height
	assert_eq(missing, 0)
	assert_lt(max_step, 0.25)

	road.stream_around(road.road_world(road.length - 4.0, 0.0))
	assert_true(road._terrain_bodies[0] == near_ground and near_ground.is_inside_tree())
	assert_true(road._terrain_bodies[int(road.stats["chunks"]) - 1] == far_ground and far_ground.is_inside_tree())
	assert_false(road._terrain_visuals.has(0))
	assert_false(road._vegetation_visuals.has(0))
	await get_tree().process_frame
	assert_false(is_instance_valid(near_terrain))
	assert_false(is_instance_valid(near_vegetation))

	road.stream_around(road.position)
	await get_tree().process_frame
	var restored := road._vegetation_visuals[0].get_child(0) as MultiMeshInstance3D
	assert_eq(restored.multimesh.get_instance_transform(0), original)
	assert_eq(road._terrain_visuals[0].material_override, region.cave.material)
	assert_eq(road.streamed_terrain_chunks(), int(road.stats["chunks"]))


func test_story_props_exist_and_have_inspect_texts() -> void:
	var roles := {}
	for n in region.outdoor.find_children("*", "Node3D", true, false):
		if n.has_meta("prop_role"):
			roles[str(n.get_meta("prop_role"))] = true
	for r in ["mine_mouth", "mine_cart", "offering", "warning_stone", "ember_fire", "ember_tent", "ember_chief", "ember_shaman", "view_stone", "gate_sign", "abandoned_door"]:
		assert_true(roles.has(r), "kohde %s on ulkoalueella" % r)
	for r in roles:
		assert_true(DataDB.props["inspect"].has(r), "tutkittavalle %s on teksti (props.json inspect)" % r)
		assert_gte((DataDB.props["inspect"][r] as Array).size(), 4, "%s: nimi ja kolme riviä" % r)


func test_village_has_lived_in_and_abandoned_houses() -> void:
	var lived := 0
	var boarded := 0
	for h in region.outdoor.houses:
		if bool(h.get("smoke", false)):
			lived += 1
		if bool(h.get("boarded", false)):
			boarded += 1
	assert_gte(lived, 2, "asuttuja taloja (savu)")
	assert_gte(boarded, 2, "hylättyjä taloja (laudoitettu ovi)")


func test_site_clearings_are_forest_free() -> void:
	var o: Outdoor = region.outdoor
	for st in o.cfg.get("sites", []):
		var c := Vector2(float(st["pos"][0]), float(st["pos"][1]))
		for p in o.tree_points:
			assert_gt((p as Vector2).distance_to(c), float(st.get("clear", 7.0)) - 0.01, "%s: aukio on puuton" % str(st["kind"]))

