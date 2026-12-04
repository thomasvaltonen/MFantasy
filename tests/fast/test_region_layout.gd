extends GutTest
## Alueiden rakenne: tärkeät pisteet ovat ilmassa lattian päällä ja jokaisella alueella on useita asutusalueita.

func _sdf(rid: String) -> CaveSdf:
	return CaveSdf.new(DataDB.region_def(rid)["cave"])


func _standable(s: CaveSdf, x: float, z: float, top: float = INF) -> bool:
	var y := s.floor_y(x, z, minf(top, s.bounds_max.y - 1.0), s.bounds_min.y)
	return y != -INF and s.air(Vector3(x, y + 1.0, z)) < 0.0


func test_key_points_standable() -> void:
	for rid in DataDB.regions["regions"]:
		var d: Dictionary = DataDB.region_def(rid)
		var s := _sdf(rid)
		assert_true(_standable(s, float(d["spawn"][0]), float(d["spawn"][1]), float(d["spawn"][2]) if (d["spawn"] as Array).size() > 2 else INF), "%s spawn" % rid)
		for t in d["transitions"]:
			assert_true(_standable(s, float(t["pos"][0]), float(t["pos"][1])), "%s siirtymä %s" % [rid, t["id"]])
			var inw: Array = t["inward"]
			var a := float(t.get("arrive", 5.0))
			assert_true(_standable(s, float(t["pos"][0]) + float(inw[0]) * a, float(t["pos"][1]) + float(inw[1]) * a), "%s saapuminen %s" % [rid, t["id"]])
		for lm in d.get("landmarks", []):
			assert_true(_standable(s, float(lm["pos"][0]), float(lm["pos"][1])), "%s maamerkki" % rid)
		for g in d.get("giants", []):
			assert_true(_standable(s, float(g["pos"][0]), float(g["pos"][1])), "%s jättiläisen elintila" % rid)
		for w in d.get("wanderers", []):
			for gs in w.get("grazing", []):
				assert_true(_standable(s, float(gs[0]), float(gs[1])), "%s laidunpaikka" % rid)


func test_areas_present() -> void:
	for rid in DataDB.regions["regions"]:
		assert_gte(_sdf(rid).areas.size(), 3, "%s asutusalueet" % rid)


func test_map_chest_gives_map() -> void:
	var w := WorldState.create(5, "r1")
	RegionGen.populate(w, "r1", DataDB.region_def("r1"), _sdf("r1"))
	var found := false
	for c in w.region("r1")["chests"]:
		for it in c["contents"]:
			if str(it["kind"]) == "key" and str(it["id"]) == "map":
				found = true
	assert_true(found, "kartta löytyy arkusta")


func test_nest_platforms_are_flat_and_open() -> void:
	for rid in DataDB.regions["regions"]:
		var d: Dictionary = DataDB.region_def(rid)
		var s := _sdf(rid)
		for n in d["nests"]:
			var y := float(n["pos"][1])
			var c := Vector2(float(n["pos"][0]), float(n["pos"][2]))
			var yc := s.floor_y(c.x, c.y, y + 3.0, y - 3.0, 0.1)
			assert_lt(absf(yc - y), 0.2, "%s %s: pesän keskellä lattia on alustan tasolla (%.2f vs %.2f)" % [rid, n["id"], yc, y])
			for k in 8:
				var a := TAU * float(k) / 8.0
				var p := c + Vector2(cos(a), sin(a)) * 2.5
				var yk := s.floor_y(p.x, p.y, y + 3.0, y - 3.0, 0.1)
				assert_lt(absf(yk - y), 0.5, "%s %s: alusta on tasainen 2,5 m säteellä" % [rid, n["id"]])
			assert_lt(s.air(Vector3(c.x, y + 2.5, c.y)), 0.0, "%s %s: pesän yllä on tilaa" % [rid, n["id"]])


func test_treasure_rooms_are_flat_and_chest_inside() -> void:
	for rid in DataDB.regions["regions"]:
		var d: Dictionary = DataDB.region_def(rid)
		var s := _sdf(rid)
		var w := WorldState.create(3, rid)
		RegionGen.populate(w, rid, d, s)
		for tr in d["treasure_rooms"]:
			var y := float(tr["pos"][1])
			var half := Vector2(float(tr["w"]), float(tr["d"])) * 0.5
			for fx in [-0.4, 0.0, 0.4]:
				for fz in [-0.4, 0.0, 0.4]:
					var px: float = float(tr["pos"][0]) + half.x * fx
					var pz: float = float(tr["pos"][2]) + half.y * fz
					var yy := s.floor_y(px, pz, y + 2.5, y - 2.0, 0.1)
					assert_lt(absf(yy - y), 0.25, "%s %s: lattia tasainen (%.2f vs %.2f)" % [rid, tr["id"], yy, y])
			assert_lt(s.air(Vector3(float(tr["pos"][0]), y + 1.5, float(tr["pos"][2]))), 0.0, "%s %s: huoneessa on tilaa" % [rid, tr["id"]])
		for c in w.region(rid)["chests"]:
			assert_true(c.has("room"), "arkku on aarrehuoneessa")


func test_nest_parts_sit_on_the_floor_for_every_style() -> void:
	for style in ["camp", "web", "bones", "stones", "roost"]:
		var n := Nest.new()
		n.nest_id = "x"
		n.species = "test_enemy"
		n.style = style
		n.ground = func(x: float, z: float) -> Vector3: return Vector3(x, 0.0, z)
		add_child_autofree(n)
		var low := INF
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var bb := m.global_transform * m.get_aabb()
			low = minf(low, bb.position.y)
		assert_gt(low, -0.15, "%s: mikään osa ei uppoa lattiaan (alin %.2f)" % [style, low])
		assert_lt(low, 0.35, "%s: pesä on lattiassa kiinni, ei leiju" % style)
