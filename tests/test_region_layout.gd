extends GutTest
## Alueiden rakenne: tärkeät pisteet ovat ilmassa lattian päällä ja jokaisella alueella on useita asutusalueita.

func _sdf(rid: String) -> CaveSdf:
	return CaveSdf.new(DataDB.region_def(rid)["cave"])


func _standable(s: CaveSdf, x: float, z: float) -> bool:
	var y := s.floor_y(x, z, s.bounds_max.y - 1.0, s.bounds_min.y)
	return y != -INF and s.air(Vector3(x, y + 1.0, z)) < 0.0


func test_key_points_standable() -> void:
	for rid in DataDB.regions["regions"]:
		var d: Dictionary = DataDB.region_def(rid)
		var s := _sdf(rid)
		assert_true(_standable(s, float(d["spawn"][0]), float(d["spawn"][1])), "%s spawn" % rid)
		for t in d["transitions"]:
			assert_true(_standable(s, float(t["pos"][0]), float(t["pos"][1])), "%s siirtymä %s" % [rid, t["id"]])
			var inw: Array = t["inward"]
			var a := float(t.get("arrive", 5.0))
			assert_true(_standable(s, float(t["pos"][0]) + float(inw[0]) * a, float(t["pos"][1]) + float(inw[1]) * a), "%s saapuminen %s" % [rid, t["id"]])
		for lm in d.get("landmarks", []):
			assert_true(_standable(s, float(lm["pos"][0]), float(lm["pos"][1])), "%s maamerkki" % rid)
		if d.has("guardian"):
			assert_true(_standable(s, float(d["guardian"]["pos"][0]), float(d["guardian"]["pos"][1])), "%s vartija" % rid)


func test_areas_present() -> void:
	for rid in DataDB.regions["regions"]:
		assert_gte(_sdf(rid).areas.size(), 3, "%s asutusalueet" % rid)


func test_map_chest_gives_map() -> void:
	var w := WorldState.create(5, "r1")
	RegionGen.populate(w, "r2", DataDB.region_def("r2"), _sdf("r2"))
	var found := false
	for c in w.region("r2")["chests"]:
		for it in c["contents"]:
			if str(it["kind"]) == "key" and str(it["id"]) == "map":
				found = true
	assert_true(found, "kartta löytyy arkusta")
