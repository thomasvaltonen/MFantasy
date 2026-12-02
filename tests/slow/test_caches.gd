extends GutTest
## Aloitusalueen käsin sijoitetut kätköt (data `caches`): syntyvät lattialle, sisältävät esineen ja ovat avaamattomia.

func test_r1_caches_exist_on_floor() -> void:
	var def := DataDB.region_def("r1")
	var caches: Array = def.get("caches", [])
	assert_gte(caches.size(), 2, "kätköjä on vähintään kaksi")
	var sdf := CaveSdf.new(def["cave"])
	for cc in caches:
		var p: Array = cc["pos"]
		var gy := sdf.floor_y(float(p[0]), float(p[1]), minf(sdf.bounds_max.y - 1.0, 40.0), sdf.bounds_min.y)
		assert_ne(gy, -INF, "kätkön kohdalla on lattia %s" % str(p))
		assert_true(int((cc["hoard"] as Dictionary).get("equipment", 0)) >= 1 or bool(cc.get("map", false)), "kätkössä on jotain")

func test_r1_map_cache_also_contains_minerals_and_is_unique() -> void:
	var def := DataDB.region_def("r1")
	var map_caches: Array = def.get("caches", []).filter(func(cc: Dictionary) -> bool:
		return bool(cc.get("map", false))
	)
	assert_eq(map_caches.size(), 1, "kartta on vain yhdessä kätkössä")
	assert_eq(int((map_caches[0].get("items", {}) as Dictionary).get("mineral", 0)), 3)

func test_r1_small_finds_are_not_beside_caches() -> void:
	var def := DataDB.region_def("r1")
	var gap := 6.0
	var region: Region = load("res://world/region.gd").new()
	for cc in def.get("caches", []):
		var p: Array = cc["pos"]
		var at := Vector2(float(p[0]), float(p[1]))
		assert_true(region._too_close_to_cache(at, def), "kätkön sijainti tunnistetaan")
		var far := at + Vector2(gap + 1.0, 0.0)
		assert_false(region._too_close_to_cache(far, def), "kätköstä riittävän kaukana oleva kohta kelpaa")
	region.free()
