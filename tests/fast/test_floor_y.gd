extends GutTest
## floor_y (harppaava) vastaa askeltavaa vertailuversiota: tulos sama 1 cm tarkkuudella, poikkeuksena yksittäiset ohuet piirteet.

func test_fast_floor_y_matches_reference_scan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for rid in ["r1", "r3"]:
		var sdf := CaveSdf.new(DataDB.region_def(rid)["cave"])
		var bad := 0
		var n := 60
		for _i in n:
			var x := rng.randf_range(sdf.bounds_min.x, sdf.bounds_max.x)
			var z := rng.randf_range(sdf.bounds_min.z, sdf.bounds_max.z)
			var top := minf(sdf.bounds_max.y - 1.0, 40.0)
			var a := sdf.floor_y_ref(x, z, top, sdf.bounds_min.y)
			var b := sdf.floor_y(x, z, top, sdf.bounds_min.y)
			if (a == -INF) != (b == -INF) or (a != -INF and absf(a - b) > 0.01):
				bad += 1
		assert_lte(bad, 1, "%s: harppaava floor_y poikkeaa vertailusta %d / %d pisteessä" % [rid, bad, n])
