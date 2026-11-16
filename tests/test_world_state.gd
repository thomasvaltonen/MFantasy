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
	assert_eq(JSON.stringify(a.region("r1")["enemies"]), JSON.stringify(b.region("r1")["enemies"]))
	assert_gt((a.region("r1")["enemies"] as Array).size(), 5)
	assert_gt((a.region("r1")["items"] as Array).size(), 5)


func test_different_seeds_give_different_worlds() -> void:
	var a := WorldState.create(1, "r1")
	var b := WorldState.create(2, "r1")
	RegionGen.populate(a, "r1", DataDB.region_def("r1"), _sdf("r1"))
	RegionGen.populate(b, "r1", DataDB.region_def("r1"), _sdf("r1"))
	assert_ne(JSON.stringify(a.region("r1")["enemies"]), JSON.stringify(b.region("r1")["enemies"]))


func test_population_stands_on_floor_in_air() -> void:
	var w := WorldState.create(5, "r1")
	var sdf := _sdf("r1")
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), sdf)
	for e in w.region("r1")["enemies"]:
		var p := Vector3(e["pos"][0], e["pos"][1], e["pos"][2])
		assert_lt(sdf.air(p + Vector3(0, 0.8, 0)), 0.0, "vihollinen on ilmassa")
		assert_gt(sdf.air(p - Vector3(0, 0.6, 0)), 0.0, "vihollisen alla on kalliota")


func test_populate_is_idempotent_and_changes_persist() -> void:
	var w := WorldState.create(9, "r1")
	var sdf := _sdf("r1")
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), sdf)
	var n := (w.region("r1")["enemies"] as Array).size()
	var first_id := int(w.region("r1")["enemies"][0]["id"])
	w.enemy_died("r1", first_id)
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), sdf)
	assert_eq((w.region("r1")["enemies"] as Array).size(), n - 1, "kuollut vihollinen ei synny uudelleen")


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
	assert_eq(JSON.stringify(r.region("r1")["enemies"]), JSON.stringify(w.region("r1")["enemies"]))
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
