extends GutTest
## Yöreitti: pesällä voi olla toinen ruokapaikka, jota asukas käyttää yöllä; päivällä käytössä on päivän reitti. Aloitusalueen pesillä yöreitti on datassa.


func _seconds_for_hour(h: float) -> float:
	var c: Dictionary = Ecology.cfg()["clock"]
	return fposmod(h - float(c["start_hour"]), float(c["day_hours"])) * float(c["seconds_per_hour"])


func test_active_route_follows_time_of_day() -> void:
	GameState.new_world(3)
	var e := Enemy.new()
	add_child_autofree(e)
	e.route = [Vector3(10, 0, 0)]
	e.night_route = [Vector3(0, 0, 20)]
	GameState.world.play_seconds = _seconds_for_hour(12.0)
	assert_eq(e.active_route()[0], Vector3(10, 0, 0), "päivällä päivän reitti")
	GameState.world.play_seconds = _seconds_for_hour(23.0)
	assert_eq(e.active_route()[0], Vector3(0, 0, 20), "yöllä yöreitti")
	e.night_route = []
	assert_eq(e.active_route()[0], Vector3(10, 0, 0), "ilman yöreittiä aina päivän reitti")


func test_start_region_nests_have_night_routes_that_differ() -> void:
	var nests: Array = DataDB.region_def("r1")["nests"]
	var with_night := 0
	for n in nests:
		var nr: Array = n.get("night_route", [])
		if not nr.is_empty():
			with_night += 1
			assert_ne(nr, n["route"], "yöreitti eroaa päivän reitistä: " + str(n["id"]))
	assert_gt(with_night, 0, "aloitusalueella on yöreittejä")
	for rid in ["r2", "r3", "r4", "r5"]:
		for n in DataDB.region_def(rid)["nests"]:
			var nr2: Array = n.get("night_route", [])   # 26.11.: night routes carried over to every region
			assert_false(nr2.is_empty(), "night route present: %s %s" % [rid, str(n["id"])])
			assert_ne(nr2, n["route"], "night route differs from the day route: %s %s" % [rid, str(n["id"])])
