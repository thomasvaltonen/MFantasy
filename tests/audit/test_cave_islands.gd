extends GutTest
## Maaston tarkistus: luolan pinnassa ei saa olla irrallisia kallionpaloja (kohinan synnyttämiä leijuvia kiviä, F8 22.11.). Raakaverkossa niitä on, ja `CaveWorld.generate_chunks` poistaa ne;
## tämä testi varmistaa, ettei valmiissa verkossa ole yhtään, ja että tarkistus löytää ne raakaverkosta (ettei testi mene läpi vain siksi, että haku on rikki).


func _chunks(rid: String) -> Array:
	var d: Dictionary = DataDB.region_def(rid)
	var sdf := CaveSdf.new(d["cave"])
	return CaveGen.generate(sdf, float(d["cave"].get("cell", 0.7)), int(d["cave"].get("chunk", 16)))


func _check(rid: String, expect_raw_islands: bool) -> void:
	var raw := _chunks(rid)
	var found := CaveIslands.find(raw)
	if expect_raw_islands:
		assert_gt(found.size(), 0, "%s: raakaverkossa on irrallisia paloja (haku toimii)" % rid)
	var sdf0 := CaveSdf.new(DataDB.region_def(rid)["cave"])
	var stripped := CaveIslands.strip(raw, CaveWorld._keep_boxes(DataDB.region_def(rid)["cave"]), sdf0.bounds_min, sdf0.bounds_max)
	var left := CaveIslands.find(stripped["chunks"])
	if expect_raw_islands:
		assert_gt((stripped["voids"] as Array).size(), 0, "%s: poistetuista paloista kirjataan tyhjät laatikot" % rid)
	var keep: Array = CaveWorld._keep_boxes(DataDB.region_def(rid)["cave"])
	var desc := ""
	var floating := 0
	for f in left:
		var c: Vector3 = f["center"]
		var in_room := false
		var lo: Vector3 = c - (f["size"] as Vector3) * 0.5
		var hi: Vector3 = c + (f["size"] as Vector3) * 0.5
		if lo.x < sdf0.bounds_min.x + 3.0 or lo.y < sdf0.bounds_min.y + 3.0 or lo.z < sdf0.bounds_min.z + 3.0 or hi.x > sdf0.bounds_max.x - 3.0 or hi.y > sdf0.bounds_max.y - 3.0 or hi.z > sdf0.bounds_max.z - 3.0:
			in_room = true   # kenttälaatikon reunalla leikkautunut pala (tunnelin pää), ei leijuva
		for kb in keep:
			var kc: Vector3 = kb["center"]
			var kh: Vector3 = kb["half"]
			if absf(c.x - kc.x) <= kh.x + 1.5 and absf(c.y - kc.y) <= kh.y + 1.5 and absf(c.z - kc.z) <= kh.z + 1.5:
				in_room = true
		if not in_room:
			floating += 1
			desc += " %s" % str(c.snapped(Vector3.ONE * 0.1))
	assert_eq(floating, 0, "%s: valmiissa verkossa ei irrallisia paloja (huoneiden omat pinnat sallitaan):%s" % [rid, desc])


func test_r1_has_no_floating_rock() -> void:
	_check("r1", false)


func test_r2_has_no_floating_rock() -> void:
	_check("r2", true)


func test_r3_has_no_floating_rock() -> void:
	_check("r3", false)


func test_r4_has_no_floating_rock() -> void:
	_check("r4", false)


func test_r5_has_no_floating_rock() -> void:
	_check("r5", true)


func test_r6_has_no_floating_rock() -> void:
	_check("r6", false)   # 3.12.2026: pylväät (solids) poistettiin, joten raakaverkossakaan ei enää ole irtopaloja
