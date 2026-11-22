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
	var clean := CaveIslands.strip(raw)
	var left := CaveIslands.find(clean)
	var desc := ""
	for f in left:
		desc += " %s" % str((f["center"] as Vector3).snapped(Vector3.ONE * 0.1))
	assert_eq(left.size(), 0, "%s: valmiissa verkossa ei irrallisia paloja:%s" % [rid, desc])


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
	_check("r6", true)
