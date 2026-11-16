extends GutTest
## Pysyvä maailma: WorldState (serialisointi, muutokset), alueiden generointi siemenestä, alueverkko.

func _sdf(rid: String) -> CaveSdf:
	return CaveSdf.new(DataDB.region_def(rid)["cave"])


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
	assert_eq((a.region("r1")["nests"] as Array).size(), 3, "kaikki pesät sijoitettu")
	assert_gt((a.region("r1")["items"] as Array).size(), 5)


func test_different_seeds_give_different_worlds() -> void:
	var a := WorldState.create(1, "r1")
	var b := WorldState.create(2, "r1")
	RegionGen.populate(a, "r1", DataDB.region_def("r1"), _sdf("r1"))
	RegionGen.populate(b, "r1", DataDB.region_def("r1"), _sdf("r1"))
	assert_ne(JSON.stringify(a.region("r1")["nests"]), JSON.stringify(b.region("r1")["nests"]))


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
	w.region("r1")["guardian_alive"] = false
	w.add_trace("r1", Vector3(1, 2, 3), "goblin_weak")
	w.generation = 3
	assert_true(w.write())
	var r := WorldState.read()
	assert_not_null(r)
	assert_eq(r.world_seed, 31)
	assert_eq(r.generation, 3)
	assert_eq(JSON.stringify(r.region("r1")["nests"]), JSON.stringify(w.region("r1")["nests"]))
	assert_false(bool(r.region("r1")["guardian_alive"]))
	assert_eq(r.traces.size(), 1)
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


func test_world_has_six_regions_with_gated_routes_and_an_outdoor_area() -> void:
	assert_gte((DataDB.regions["regions"] as Dictionary).size(), 6)
	var gated := 0
	for rid in DataDB.regions["regions"]:
		for t in DataDB.region_def(rid)["transitions"]:
			if t.has("requires"):
				gated += 1
	assert_gte(gated, 3, "osa reiteistä vaatii kyvyn tai saavutuksen")
	assert_true(DataDB.region_def("r6")["cave"].has("ground_y"), "ulkomaailmassa on maanpinta ja taivas")
	assert_true(DataDB.regions_connected())
	for rid in DataDB.regions["regions"]:
		var d := DataDB.region_def(rid)
		assert_gt((d["nests"] as Array).size(), 0, "%s: alueella on pesiä" % rid)
		for h in d["cave"]["halls"]:
			assert_gt(float(h["radii"][0]), 5.0)


func test_chests_are_placed_in_natural_nooks_with_contents() -> void:
	var found := 0
	for seed_v in range(1, 25):
		var ws := WorldState.create(seed_v, "r4")
		var def := DataDB.region_def("r4")
		var sdf := CaveSdf.new(def["cave"])
		RegionGen.populate(ws, "r4", def, sdf)
		for c in ws.region("r4")["chests"]:
			found += 1
			assert_gt((c["contents"] as Array).size(), 0, "arkussa on sisältö")
			var p := Vector3(c["pos"][0], c["pos"][1], c["pos"][2])
			assert_lt(sdf.air(p + Vector3(0, 0.9, 0)), 0.0, "arkku on ilmassa")
			var rock_sides := 0
			for k in 8:
				var a := TAU * float(k) / 8.0
				for step in [0.8, 1.4, 2.0]:
					if sdf.air(p + Vector3(cos(a), 0, sin(a)) * step + Vector3(0, 0.9, 0)) >= 0.0:
						rock_sides += 1
						break
			assert_gte(rock_sides, 3, "arkku on kolossa tai seinän vieressä")
	assert_gt(found, 5, "arkkuja syntyi")
