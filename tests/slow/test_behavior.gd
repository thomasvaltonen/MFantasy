extends GutTest
## Vihollisten käytös: kylläisyys näkyy käytöksessä, ääni kulkee käytäviä pitkin (ei kiven läpi), haju ilmavirran mukana, pelon maisema.

func test_scent_factor_follows_the_wind() -> void:
	var east := Vector2(1, 0)
	assert_gt(Survival.scent_factor(east, Vector2(1, 0)), 1.2, "myötätuuleen haju kantaa kauemmas")
	assert_lt(Survival.scent_factor(east, Vector2(-1, 0)), 0.8, "vastatuuleen haju ei kanna")
	assert_almost_eq(Survival.scent_factor(east, Vector2(0, 1)), 1.0, 0.01, "sivutuuli ei vaikuta")
	assert_eq(Survival.scent_factor(Vector2.ZERO, Vector2(1, 0)), 1.0)


func test_every_start_space_defines_a_wind_direction_and_wind_lookup_uses_it() -> void:
	GameState.new_world(5)
	for k in DataDB.region_def("r1")["spaces"]:
		var af: Array = DataDB.region_def("r1")["spaces"][k]["senses"]["airflow"]
		var h: Array = DataDB.region_def("r1")["spaces"][k]["hall"]
		var w := Survival.wind_at(Vector3(float(h[0]), 0.0, float(h[2])))
		assert_gt(w.length(), 0.9, "%s: ilmavirta" % k)
		assert_almost_eq(w.x, Vector2(float(af[0]), float(af[1])).normalized().x, 0.01)
	GameState.wind_override = Vector2(0, 5)
	assert_eq(Survival.wind_at(Vector3.ZERO), Vector2(0, 1), "kehittäjän ohitus")
	GameState.wind_override = Vector2.ZERO


var _room: Node


func after_all() -> void:
	if _room != null:
		_room.queue_free()
	get_tree().paused = false


## Maailma rakennetaan kerran tiedostoa kohden; jokainen testi siivoaa viholliset ja pesät ja nollaa pelaajan tilan.
func _scene() -> Array:
	if _room == null:
		GameState.new_world(1234)
		_room = load("res://world/world.tscn").instantiate()
		add_child(_room)
		for _i in 20:
			await get_tree().physics_frame
	var room: Node = _room
	var p: Player = get_tree().get_first_node_in_group("player")
	p.vitals.hp = p.vitals.max_hp
	p.resting = false
	GameState.wind_override = Vector2.ZERO
	GameState.world.play_seconds = 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	return [room, p]


func test_sound_travels_along_corridors_not_through_rock() -> void:
	var sc: Array = await _scene()
	var room: Node = sc[0]
	var p: Player = sc[1]
	var r: Region = room.region
	var ha := r.floor_at(-30.0, 0.0)     # kammio A
	var he := r.floor_at(-2.0, 16.0)     # kammio E: suora etäisyys noin 32 m, reitti pitkä (A-F-E)
	var e := Enemy.new()
	e.monster_id = "test_enemy"
	e.region_id = r.id
	r.add_child(e)
	e.global_position = he + Vector3(0, 0.1, 0)
	p.global_position = ha + Vector3(0, 0.1, 0)
	p._noise_override = 34.0
	p._noise_override_t = 5.0
	for _i in 30:
		await get_tree().physics_frame
		p.global_position = ha + Vector3(0, 0.1, 0)
	var straight := e.global_position.distance_to(p.global_position)
	assert_lt(straight, 34.0, "suora etäisyys on äänen kantaman sisällä (%.1f m)" % straight)
	var path_len := e._sound_path_len(straight)
	assert_gt(path_len, straight * 1.15, "reitti kiertää kiven (%.1f vs %.1f)" % [path_len, straight])
	assert_false(e._can_notice_player(), "ääni ei kuulu kiven läpi (reitti %.1f, suora %.1f, kantama %.1f)" % [path_len, straight, p.noise_radius()])
	# sama etäisyys avointa reittiä pitkin kuuluu
	var hc := r.floor_at(-12.0, -16.0)     # kammio B, yhteys A:han (ryömintä)
	e.global_position = hc + Vector3(0, 0.1, 0)
	e._snd_t = -100.0
	p._noise_override = 40.0
	p._noise_override_t = 5.0
	await get_tree().physics_frame
	e._facing = atan2(-(p.global_position.x - e.global_position.x), -(p.global_position.z - e.global_position.z))
	assert_true(e._can_notice_player(), "ääni kuuluu käytävää pitkin")


func test_fed_predator_rests_and_hungry_one_takes_risks() -> void:
	var sc: Array = await _scene()
	var room: Node = sc[0]
	var r: Region = room.region
	var e := Enemy.new()
	e.monster_id = "skirmisher"
	e.region_id = r.id
	e.nest_id = "x"
	r.add_child(e)
	GameState.world.play_seconds = 1080.0   # klo 20: yöaktiivinen laji on liikkeellä
	e.global_position = r.floor_at(-12.0, -16.0) + Vector3(0, 0.1, 0)
	e.satiety = 1.0
	assert_true(e._is_resting(), "kylläinen saalistaja makaa")
	e.satiety = 0.05
	assert_false(e._is_resting())
	assert_true(e.is_hungry())
	var base := float(e.cfg["chase_speed"])
	assert_gt(e._chase_speed(), base, "nälkäinen liikkuu nopeammin")
	assert_true("Hungry" in str(e.appraise_lines(3)), "Arviointi kertoo tilan")
	assert_true("Threat level:" in str(e.appraise_lines(2)), "Arvioinnissa käytetään uhkatason nimeä")


func test_prey_avoids_the_route_when_a_predator_is_near() -> void:
	var sc: Array = await _scene()
	var room: Node = sc[0]
	var r: Region = room.region
	var prey := Enemy.new()
	prey.monster_id = "test_enemy"
	prey.region_id = r.id
	prey.nest_id = "p"
	r.add_child(prey)
	var home := r.floor_at(-12.0, -16.0) + Vector3(0, 0.1, 0)
	prey.global_position = home
	prey.nest_pos = home
	var goal := r.floor_at(-20.0, -10.0) + Vector3(0, 0.1, 0)
	prey.route = [goal]
	prey.state = Enemy.S.IDLE
	var pred := Enemy.new()
	pred.monster_id = "skirmisher"
	pred.region_id = r.id
	r.add_child(pred)
	pred.global_position = goal + Vector3(2, 0, 0)
	pred.satiety = 0.5
	await get_tree().physics_frame
	assert_true(prey._predator_near(goal), "valveilla oleva saalistaja on reitin päässä")
	prey._route_leg = 0
	prey._pick_wander_target()
	assert_eq(prey._route_leg, 0, "saalislaji vaihtaa reittiä eikä mene saalistajaa kohti")
	assert_lt(prey._wander_target.distance_to(home), 4.0, "pysyy kotona")
