extends GutTest
## Taustalämmityksen stressitesti: luolan välimuistia kirjoittaa taustasäie samalla, kun pääsäie lukee sitä (siirtymä). Aiemmin lukija näki
## vajaan tiedoston (is_cached oli tosi heti kun tiedosto syntyi) ja jumittui tai sai rikkinäisen luolan; nyt kirjoitus on atominen ja polku lukittu.

const REGION := "r4"


## Tavallisessa ajossa lyhyt versio (1 kierros); raskas (3 kierrosta) ajetaan erikseen, kun taustalämmitystä tai välimuistia muutetaan: `node tools/run_tests.js slow test_warm_stress.gd --heavy`.
func _rounds() -> int:
	return 3 if OS.get_environment("STRESS_HEAVY") == "1" else 1


func _remove(data: Dictionary) -> void:
	var path := CaveWorld.cache_path(data, "region_" + REGION)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func test_reading_the_cache_while_a_background_thread_writes_it_is_safe() -> void:
	var data: Dictionary = DataDB.region_def(REGION)["cave"]
	var ref := CaveWorld.new()
	ref.sdf = CaveSdf.new(data)
	ref.cell = float(data.get("cell", 0.7))
	ref.chunk_n = int(data.get("chunk", 16))
	var expected := ref.generate_chunks().size()
	ref.free()
	for round in _rounds():
		_remove(data)
		var th := Thread.new()
		th.start(func() -> void: CaveWorld.warm(data, "region_" + REGION))
		# pääsäie tiukassa silmukassa: heti kun tiedosto näkyy, rakennetaan sama luola (siirtymä)
		var t0 := Time.get_ticks_msec()
		while not CaveWorld.is_cached(data, "region_" + REGION) and Time.get_ticks_msec() - t0 < 150000:
			OS.delay_msec(1)
		var w := CaveWorld.new()
		add_child_autofree(w)
		w.build(data, "region_" + REGION)
		th.wait_to_finish()
		assert_eq(w.chunk_count, expected, "kierros %d: luola on ehjä, vaikka tiedostoa kirjoitettiin samaan aikaan" % round)


func test_repeated_transitions_with_background_warming_never_hang() -> void:
	GameState.warm_neighbors = true
	for round in _rounds():
		for rid in ["r2", "r3"]:
			var data: Dictionary = DataDB.region_def(rid)["cave"]
			var path := CaveWorld.cache_path(data, "region_" + rid)
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
		GameState.new_world(500 + round)
		var room: Node = load("res://world/world.tscn").instantiate()
		add_child_autofree(room)
		await get_tree().physics_frame
		# siirtyminen heti kun lämmitys on käynnissä: sama luola rakennetaan samaan aikaan
		var t0 := Time.get_ticks_msec()
		room._enter_region("r2", "from_r1")
		await get_tree().physics_frame
		room._enter_region("r1", "to_r2")
		await get_tree().physics_frame
		assert_lt(Time.get_ticks_msec() - t0, 180000, "siirtymät eivät jumita (kierros %d)" % round)
		room.queue_free()
		await get_tree().process_frame
	GameState.warm_neighbors = false
