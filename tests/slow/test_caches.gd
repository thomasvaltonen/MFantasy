extends GutTest
## Aloitusalueen käsin sijoitetut kätköt (data `caches`): syntyvät lattialle, sisältävät esineen ja ovat avaamattomia.

func test_r1_caches_exist_on_floor() -> void:
	var def := DataDB.region_def("r1")
	var caches: Array = def.get("caches", [])
	assert_gte(caches.size(), 2, "kätköjä on vähintään kaksi")
	var sdf := CaveSdf.new(def["cave"])
	var world := WorldState.create(321, "r1")
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	for cache in caches:
		var pos: Array = cache["pos"]
		var state := {"chests": []}
		RegionGen._add_cache(state, sdf, def, rng, cache, world, float(pos[0]), float(pos[1]))
		var chests: Array = state["chests"]
		assert_eq(chests.size(), 1, "the cache has a floor")
		if chests.is_empty():
			continue
		var chest: Dictionary = chests[0]
		assert_false(bool(chest["opened"]))
		var contents: Array = chest["contents"]
		assert_true(contents.any(func(entry: Dictionary) -> bool: return int(entry.get("count", 1)) > 0),
			"the generated cache has a reward")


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
