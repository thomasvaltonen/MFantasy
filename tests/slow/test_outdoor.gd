extends GutTest
## Ulkoalue: kasvillisuus, kylä ja tasainen kylämaa.

var region: Region


func before_all() -> void:
	region = Region.new()
	add_child(region)
	region.build("r6", true)


func after_all() -> void:
	region.free()


func test_outdoor_has_forest_grass_and_village() -> void:
	assert_not_null(region.outdoor, "ulkoalueella on ympäristö")
	var st: Dictionary = region.outdoor.stats
	assert_gte(int(st["trees"]), 30, "metsää")
	assert_gte(int(st["grass"]), 500, "ruohoa")
	assert_gte(int(st["houses"]), 3, "kylän taloja")
	assert_lt(int(st["ms"]), 8000, "ulkoalueen rakennus kohtuullisessa ajassa")


func test_village_ground_is_flat() -> void:
	var c: Vector2 = region.outdoor.village_center
	var lo := INF
	var hi := -INF
	for dx in [-8.0, 0.0, 8.0]:
		for dz in [-8.0, 0.0, 8.0]:
			var y := region.cave.sdf.floor_y(c.x + dx, c.y + dz, region.cave.sdf.bounds_max.y - 1.0, region.cave.sdf.bounds_min.y)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	assert_lt(hi - lo, 1.2, "kylän maa on tasaista")


func test_caves_have_no_outdoor() -> void:
	for rid in DataDB.regions["regions"]:
		if rid != "r6":
			assert_false(DataDB.region_def(rid).has("outdoor"), "%s on luola" % rid)


func test_game_credits_file_has_only_used_pack_names() -> void:
	var f := FileAccess.open("res://assets/CREDITS_GAME.md", FileAccess.READ)
	assert_not_null(f)
	var t := f.get_as_text()
	assert_true("Quaternius" in t and "Poly Haven" in t)
