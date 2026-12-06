extends GutTest
## Pysyvä maailma: WorldState (serialisointi, muutokset), alueiden generointi siemenestä, alueverkko.

static var _sdf_cache: Dictionary = {}   # kenttä rakennetaan kerran aluetta kohden: populate vain lukee sitä (kentän rakennus oli suurin osa ajasta)


func _sdf(rid: String) -> CaveSdf:
	if not _sdf_cache.has(rid):
		_sdf_cache[rid] = CaveSdf.new(DataDB.region_def(rid)["cave"])
	return _sdf_cache[rid]


func test_region_graph_is_valid_and_connected() -> void:
	assert_true(DataDB.regions_connected(), "kaikki alueet saavutettavissa aloitusalueelta")
	assert_eq(DataDB.errors.size(), 0, "datan validointi läpi: %s" % str(DataDB.errors))
	assert_gte((DataDB.regions["regions"] as Dictionary).size(), 3)


func test_every_transition_has_a_reciprocal_pair() -> void:
	for rid in DataDB.regions["regions"]:
		for t in DataDB.region_def(rid)["transitions"]:
			var other: Dictionary = DataDB.region_def(t["to"])
			var found := false
			for u in other["transitions"]:
				if u["id"] == t["to_id"] and u["to"] == rid:
					found = true
			assert_true(found, "%s.%s -> %s.%s" % [rid, t["id"], t["to"], t["to_id"]])


func test_population_is_deterministic_for_seed() -> void:
	var a := WorldState.create(777, "r1")
	var b := WorldState.create(777, "r1")
	RegionGen.populate(a, "r1", DataDB.region_def("r1"), _sdf("r1"))
	RegionGen.populate(b, "r1", DataDB.region_def("r1"), _sdf("r1"))
	assert_eq(JSON.stringify(a.region("r1")["nests"]), JSON.stringify(b.region("r1")["nests"]))
	assert_eq((a.region("r1")["nests"] as Array).size(), 2, "kaikki pesät sijoitettu (harvinaisia: 2 omassa huoneessaan)")
	assert_gt((a.region("r1")["items"] as Array).size(), 3, "irtotavaraa on (r1:n aarrehuone poistettiin 6.12.: holvi on vain r4:ssä)")


func test_different_seeds_give_different_worlds() -> void:
	var a := WorldState.create(1, "r1")
	var b := WorldState.create(2, "r1")
	RegionGen.populate(a, "r1", DataDB.region_def("r1"), _sdf("r1"))
	RegionGen.populate(b, "r1", DataDB.region_def("r1"), _sdf("r1"))
	assert_ne(JSON.stringify(a.region("r1")["items"]), JSON.stringify(b.region("r1")["items"]), "esineiden sijoittelu riippuu siemenestä (pesät ovat kiinteitä)")


func test_nests_stand_on_floor_in_air_and_apart() -> void:
	var w := WorldState.create(5, "r1")
	var sdf := _sdf("r1")
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), sdf)
	var pts: Array = []
	for e in w.region("r1")["nests"]:
		var p := Vector3(e["pos"][0], e["pos"][1], e["pos"][2])
		assert_lt(sdf.air(p + Vector3(0, 0.8, 0)), 0.0, "pesä on ilmassa")
		assert_gt(sdf.air(p - Vector3(0, 0.6, 0)), 0.0, "pesän alla on kalliota")
		for q in pts:
			assert_gt(Vector2(p.x - q.x, p.z - q.z).length(), 13.0, "pesät eivät ole päällekkäin")
		pts.append(p)


func test_populate_is_idempotent_and_changes_persist() -> void:
	var w := WorldState.create(9, "r1")
	var sdf := _sdf("r1")
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), sdf)
	var first_id := str(w.region("r1")["nests"][0]["id"])
	var pop_before := float(w.region("r1")["nests"][0]["pop"])
	w.nest_member_died("r1", first_id)
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), sdf)
	assert_eq(float(w.nest("r1", first_id)["pop"]), pop_before - 1.0, "populaatio ei nollaudu uudelleen generoitaessa")


func test_serialize_roundtrip_keeps_everything() -> void:
	WorldState.path_override = "user://test_world_rt.json"
	var w := WorldState.create(31, "r1")
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), _sdf("r1"))
	w.region("r1")["giants_dead"] = ["g1"]
	assert_true(w.write())
	var r := WorldState.read()
	assert_not_null(r)
	assert_eq(r.world_seed, 31)
	assert_eq(JSON.stringify(r.region("r1")["nests"]), JSON.stringify(w.region("r1")["nests"]))
	assert_eq(r.region("r1")["giants_dead"], ["g1"])
	WorldState.delete()
	WorldState.path_override = "user://test_world.json"


func test_corrupt_or_missing_world_file_is_rejected() -> void:
	WorldState.path_override = "user://test_world_bad.json"
	WorldState.delete()
	assert_null(WorldState.read())
	var f := FileAccess.open("user://test_world_bad.json", FileAccess.WRITE)
	f.store_string("{ei json")
	f.close()
	assert_null(WorldState.read())
	WorldState.delete()
	WorldState.path_override = "user://test_world.json"


func test_world_has_six_regions_with_open_routes_and_an_outdoor_area() -> void:
	assert_gte((DataDB.regions["regions"] as Dictionary).size(), 6)
	var gated := 0
	for rid in DataDB.regions["regions"]:
		for t in DataDB.region_def(rid)["transitions"]:
			if t.has("requires"):
				gated += 1
	assert_eq(gated, 0, "yhtään aluetta ei lukita (päätös 27.11.)")
	assert_true(DataDB.region_def("r6")["cave"].has("ground_y"), "ulkomaailmassa on maanpinta ja taivas")
	assert_true(DataDB.regions_connected())
	for rid in DataDB.regions["regions"]:
		var d := DataDB.region_def(rid)
		assert_gt((d["nests"] as Array).size(), 0, "%s: alueella on pesiä" % rid)
		for h in d["cave"]["halls"]:
			assert_gt(float(h["radii"][0]), 3.5)


func test_chests_only_in_treasure_rooms_with_contents() -> void:
	var found := 0
	for rid in DataDB.regions["regions"]:
		var def := DataDB.region_def(rid)
		var ws := WorldState.create(5, rid)
		RegionGen.populate(ws, rid, def, _sdf(rid))
		var chests: Array = ws.region(rid)["chests"]
		assert_eq(chests.size(), (def["treasure_rooms"] as Array).size() + (def.get("giants", []) as Array).size() + (def.get("sentinels", []) as Array).size() + (def.get("caches", []) as Array).size(), "%s: arkut vain aarrehuoneissa ja käsin sijoitetuissa kätköissä (ei satunnaisia)" % rid)
		for c in chests:
			found += 1
			assert_gt((c["contents"] as Array).size(), 0, "arkussa on sisältö")
			assert_true(str(c.get("room", "")) != "" or str(c.get("label", "")) == "Cache", "arkku kuuluu aarrehuoneeseen tai jättiläisen kätkö")
	assert_gt(found, 5, "arkkuja syntyi")


func test_floor_height_is_precise_and_loose_items_sit_on_flat_ground() -> void:
	for rid in ["r1", "r2", "r4"]:
		var def := DataDB.region_def(rid)
		var sdf := _sdf(rid)
		var w := WorldState.create(11, rid)
		RegionGen.populate(w, rid, def, sdf)
		var checked := 0
		for it in w.region(rid)["items"]:
			var p := Vector3(it["pos"][0], it["pos"][1], it["pos"][2])
			# esine on upotettu SINK (3 cm) lattiaan eikä leiju
			var y := sdf.floor_y(p.x, p.z, p.y + 0.6, p.y - 0.6, 0.1)
			assert_ne(y, -INF, "lattia löytyy")
			assert_lt(absf(p.y + Placement.SINK - y), 0.03, "%s: esine kiinni lattiassa (ero %.3f)" % [rid, p.y + Placement.SINK - y])
			assert_true(RegionGen.is_flat(sdf, Vector3(p.x, y, p.z)), "%s: irtotavara on tasaisella paikalla" % rid)
			checked += 1
		assert_gte(checked, 3)


func test_floor_y_refinement_matches_surface_within_two_centimeters() -> void:
	var sdf := _sdf("r1")
	for pt in [Vector2(-30, 0), Vector2(8, -8), Vector2(-2, 16), Vector2(36, 2)]:
		var y := sdf.floor_y(pt.x, pt.y, 40.0, -6.0)
		assert_ne(y, -INF)
		assert_lt(sdf.air(Vector3(pt.x, y + 0.02, pt.y)), 0.0, "pinnan yläpuolella on ilmaa")
		assert_gt(sdf.air(Vector3(pt.x, y - 0.02, pt.y)), -0.001, "pinnan alapuolella kalliota")
