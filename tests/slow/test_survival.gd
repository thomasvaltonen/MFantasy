extends GutTest
## Taistelun hinta ja varovaisuuden palkinto: HP ei palaudu itsestään, lepo ja yllätys (maailman tilasta), takaa-ajon sitkeys,
## lajien edut vastakeinoineen, iskujen reiluus.


func test_data_is_valid() -> void:
	assert_eq(DataDB.errors.size(), 0, str(DataDB.errors))


func test_every_strike_is_dodgeable_by_moving() -> void:
	var run_speed := float(DataDB.balance["player"]["run_speed"])
	for sid in DataDB.monsters:
		var m: Dictionary = DataDB.monsters[sid]
		assert_gte(float(m["telegraph_time"]), 0.5 if m.get("size", "") == "giant" else 0.55, "%s: ennakkovaroitus riittävän pitkä" % sid)
		var lunge := float(m["strike_speed"]) * float(m["strike_time"])
		assert_lte(lunge, run_speed * float(m["telegraph_time"]), "%s: isku on väistettävissä liikkumalla" % sid)


func test_hp_never_regenerates_by_itself() -> void:
	var v := Vitals.new(100.0, 50.0, 10.0, 0.5)
	v.damage(40.0)
	for _i in 200:
		v.tick(0.5)
	assert_eq(v.hp, 60.0, "HP ei palaudu ajan kanssa")


func _ctx(over: Dictionary = {}) -> Dictionary:
	var c := {"pos": Vector3.ZERO, "hour": 12.0, "routes": [], "nests": [], "corpses": [], "lights": [], "roamers": [], "noise_age": 9999.0, "noise_pos": Vector3(500, 0, 0)}
	c.merge(over, true)
	return c


func test_rest_risk_comes_from_world_state_and_has_a_valid_source() -> void:
	var calm := Survival.rest_risk(_ctx())
	assert_lt(float(calm["risk"]), 0.05, "tyhjä paikka on turvallinen")
	var dangerous := Survival.rest_risk(_ctx({
		"routes": [{"from": Vector3(-5, 0, 0), "to": Vector3(5, 0, 0), "species": "wyvern", "reason": "patrol", "nest_id": "n1", "active": true}],
		"nests": [{"pos": Vector3(10, 0, 0), "species": "wyvern", "nest_id": "n1", "active": true}],
		"corpses": [Vector3(2, 0, 2), Vector3(3, 0, 1)], "lights": [Vector3(1, 1, 0)]}))
	assert_gt(float(dangerous["risk"]), 0.5, "reitti, raadot, valo ja pesä nostavat riskin")
	assert_lte(float(dangerous["risk"]), 1.0)
	var src: Dictionary = dangerous["source"]
	assert_false(src.is_empty(), "yllättäjällä on lähde")
	assert_true(Presence.reasons().has(str(src["reason"])), "yllättäjän läsnäolon syy on voimassa")
	# vuorokausirutiini: nukkuva laji ei vaaranna lepoa
	var asleep := Survival.rest_risk(_ctx({"routes": [{"from": Vector3(-5, 0, 0), "to": Vector3(5, 0, 0), "species": "wyvern", "reason": "patrol", "nest_id": "n1", "active": false}], "nests": [{"pos": Vector3(10, 0, 0), "species": "wyvern", "nest_id": "n1", "active": false}]}))
	assert_lt(float(asleep["risk"]), 0.05)
	# melu nostaa riskiä vain, jos joku petomainen on kuulemassa
	var noisy := Survival.rest_risk(_ctx({"noise_age": 5.0, "noise_pos": Vector3(2, 0, 0), "nests": [{"pos": Vector3(14, 0, 0), "species": "wyvern", "nest_id": "n1", "active": true}]}))
	var noisy_alone := Survival.rest_risk(_ctx({"noise_age": 5.0, "noise_pos": Vector3(2, 0, 0)}))
	assert_gt(float(noisy["risk"]), float(noisy_alone["risk"]))


func test_hint_is_vague_and_monotonic() -> void:
	var texts := {}
	for r in [0.0, 0.2, 0.5, 0.9]:
		texts[Survival.hint_text(r)] = true
		assert_false(Survival.hint_text(r).contains("%"), "vihjeessä ei ole lukua")
	assert_eq(texts.size(), 4, "neljä eri vihjettä")
	assert_gt(Survival.cue_seconds(5), Survival.cue_seconds(0), "valppaus pidentää vihjeaikaa")
	assert_true(Survival.wakes_on_cue(10, 0.9))
	assert_false(Survival.wakes_on_cue(0, 0.9))


func test_chase_persistence_depends_on_species_and_reason() -> void:
	var home := Survival.chase_params("brute", "home")
	var hunting := Survival.chase_params("brute", "hunting")
	assert_gt(float(hunting["tenacity"]), float(home["tenacity"]), "nälkäinen on sitkeämpi kuin kotiaan puolustava")
	assert_gt(float(home["leash"]), 0.0, "reviiriä puolustavalla on raja")
	assert_eq(float(hunting["leash"]), 0.0, "nälkäinen ei luovuta reviirin rajalla")
	assert_gt(float(Survival.chase_params("wyvern", "home")["tenacity"]), float(Survival.chase_params("magma_golem", "home")["tenacity"]), "laji vaikuttaa")


func test_every_advantage_has_a_counter_and_regions_offer_them() -> void:
	for aid in DataDB.survival["advantages"]:
		assert_false((DataDB.survival["advantages"][aid]["counters"] as Array).is_empty(), "%s: vastakeino" % aid)
		if DataDB.survival["advantages"][aid].get("passive", false):   # never chosen: the time it lies down is the warning
			assert_gte(float(DataDB.survival["advantages"][aid]["down_s"]), 0.8, "%s: aikaa reagoida" % aid)
			continue
		assert_gte(float(DataDB.survival["advantages"][aid]["cooldown_s"]), 10.0, "%s: latautuu hitaasti" % aid)
		assert_gte(float(DataDB.survival["advantages"][aid]["telegraph_s"]), 0.8, "%s: ennakkovaroitus" % aid)
	# ainakin osa lajeista on ilman etuja (edut ovat harvinaisia)
	assert_lt((DataDB.survival["species_advantages"] as Dictionary).size(), DataDB.monsters.size() / 2)
	for rid in DataDB.regions["regions"]:
		if DataDB.region_def(rid).has("outdoor"):
			continue   # ulkoalueella suojaa ja rakoja tarjoavat rakennukset ja puut
		var tubes := 0
		for t in DataDB.region_def(rid)["cave"]["tubes"]:
			var rmin := 99.0
			for rr in t["radius"]:
				rmin = minf(rmin, float(rr))
			if rmin <= 1.9:
				tubes += 1
		assert_gte(tubes, 1, "%s: alueella on matalia ahtaita käytäviä (vastakeino isoille ja ponnahtajille)" % rid)
		assert_gte((DataDB.region_def(rid)["cave"]["halls"] as Array).size(), 2, "%s: suojaa tarjoavia seiniä" % rid)


# --- Kohtaustestit ----------------------------------------------------------------------------------------------

var room: Node3D
var player: Player


## Jaettu maailma pois ennen testimaailma-testejä (kaksi pelaajaa ja viholliset sotkisivat ryhmiä).
func _drop_world() -> void:
	if room != null:
		room.free()
		room = null
	await get_tree().process_frame


func after_all() -> void:
	if room != null:
		room.queue_free()
	get_tree().paused = false


## Maailma rakennetaan kerran tiedostoa kohden; jokainen testi siivoaa viholliset ja pesät ja nollaa pelaajan tilan.
func _world() -> void:
	if room == null:
		GameState.new_world(1234)
		room = load("res://world/world.tscn").instantiate()
		add_child(room)
		for _i in 3:
			await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	if Region.water_level_at(get_tree(), player.global_position) > -INF:
		player.global_position = (room.get("region") as Region).random_spawn(3)   # aloituspaikka on uimaaltaassa: lepo vaatii kuivan maan
		for _i in 5:
			await get_tree().physics_frame
	player.vitals.hp = player.vitals.max_hp
	player.resting = false
	player._visitor_t = -1.0
	GameState.world.play_seconds = 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	for _i in 20:
		await get_tree().physics_frame


func test_rest_restores_over_time_and_interruption_keeps_only_a_part() -> void:
	await _world()
	player.vitals.hp = player.vitals.max_hp * 0.3
	var start_hp := player.vitals.hp
	player._try_rest()
	assert_true(player.resting, "lepo alkaa (ei vaaraa lähellä)")
	for _i in 120:
		await get_tree().physics_frame
	assert_eq(player.vitals.hp, start_hp, "HP ei kasva kesken lepoa ennen kuin se päättyy")
	player._end_rest(float(DataDB.survival["rest"]["stop_keep"]))
	var gained_stop := player.vitals.hp - start_hp
	assert_gt(gained_stop, 0.0, "lepo palautti osan")
	player.vitals.hp = start_hp
	player._try_rest()
	for _i in 120:
		await get_tree().physics_frame
	player.take_hit(1.0, player.global_position + Vector3(1, 0, 0), 0.0, "t")
	assert_false(player.resting, "isku keskeyttää levon")
	var gained_ambush := player.vitals.hp - (start_hp - 1.0)
	assert_lt(gained_ambush, gained_stop, "yllätys palauttaa vähemmän kuin itse lopetettu lepo")
	assert_lt(player.vitals.hp, player.vitals.max_hp)


func test_rest_visitor_has_a_valid_presence_reason() -> void:
	await _world()
	var st := GameState.world.region(room.region.id)
	var nest: Dictionary = {}
	for n in st["nests"]:
		if not bool(n["destroyed"]) and float(n["pop"]) >= 2.0:
			nest = n
			break
	assert_false(nest.is_empty(), "alueella on pesä")
	var pop_before := float(nest["pop"])
	Events.rest_visitor_requested.emit(player.global_position, {"reason": "hunting", "species": nest["species"], "nest_id": nest["id"]}, true)
	await get_tree().physics_frame
	assert_eq(float(nest["pop"]), pop_before - 1.0, "vieras tulee pesästä (väestö pienenee)")
	var found := 0
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e.roamer_id != "":
			found += 1
			assert_true(Presence.is_valid(e.presence_reason, e.has_anchor), "vieraalla on syy ja ankkuri")
	assert_gt(found, 0, "vieras ilmestyi")
	# lähde, jota ei ole, ei tuota vierasta
	var count_before := get_tree().get_nodes_in_group("enemies").size()
	Events.rest_visitor_requested.emit(player.global_position, {"reason": "hunting", "species": "test_enemy", "nest_id": "ei_ole"}, true)
	await get_tree().physics_frame
	assert_eq(get_tree().get_nodes_in_group("enemies").size(), count_before, "ilman lähdettä ei yllättäjää")


func test_same_speed_pursuer_is_not_escaped_by_running_but_slower_one_falls_behind() -> void:
	# Mitataan pelkkä jahtinopeus: syöksyhyökkäys (lunge) pois, koska sen iskukierto (lataus, isku, toipuminen) muuttaa etäisyyksiä (oma testi test_lunge)
	var lunge_reach: float = DataDB.survival["lunge"]["default"]["reach_m"]
	DataDB.survival["lunge"]["default"]["reach_m"] = 0.0
	await _drop_world()
	GameState.world = null
	var tw: TestWorld = load("res://world/test_world/test_world.tscn").instantiate()
	add_child_autofree(tw)
	for _i in 5:
		await get_tree().physics_frame
	var p := tw.player
	p.global_position = Vector3(-25, 0.3, 25)
	p._yaw = 0.0   # eteenpäin = -z (poispäin jahtaajista); oletuskatse on nyt +z
	await get_tree().physics_frame
	var same := Enemy.new()
	same.monster_id = "test_enemy"
	same.region_id = "testworld"
	tw.add_child(same)
	same.global_position = Vector3(-25, 0.1, 29)
	same._speed_mult = float(DataDB.balance["player"]["run_speed"]) / float(DataDB.monsters["test_enemy"]["chase_speed"])
	var slow := Enemy.new()
	slow.monster_id = "test_enemy"
	slow.region_id = "testworld"
	tw.add_child(slow)
	slow.global_position = Vector3(-28, 0.1, 29)
	same.hunt_player()
	slow.hunt_player()
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for _i in 180:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var d_same := same.global_position.distance_to(p.global_position)
	var d_slow := slow.global_position.distance_to(p.global_position)
	assert_true(same.state != Enemy.S.SEARCH and same.state != Enemy.S.IDLE, "samannopeuksinen ei luovuta (tila %d)" % same.state)
	assert_lt(d_same, d_slow, "hitaampi jää jälkeen (%.1f vs %.1f)" % [d_same, d_slow])
	DataDB.survival["lunge"]["default"]["reach_m"] = lunge_reach


func _adv_run(with_wall: bool) -> Array:
	await _drop_world()
	GameState.world = null
	var tw: TestWorld = load("res://world/test_world/test_world.tscn").instantiate()
	add_child_autofree(tw)
	for _i in 5:
		await get_tree().physics_frame
	var p := tw.player
	p.global_position = Vector3(-25, 0.3, 14)
	if with_wall:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(30, 4, 0.6)
		cs.shape = bx
		body.add_child(cs)
		tw.add_child(body)
		body.global_position = Vector3(-25, 2, 11)
	var e := Enemy.new()
	e.monster_id = "skirmisher"
	e.region_id = "testworld"
	tw.add_child(e)
	e.global_position = Vector3(-25, 0.1, 8)
	e.set_presence("hunting", p.global_position)
	e.hunt_player()
	var adv_frames := 0
	for _i in 900:
		await get_tree().physics_frame
		p.global_position = Vector3(-25, 0.3, 14)   # pelaaja ja takaa-ajaja pysyvät 6 m päässä toisistaan
		e.global_position = Vector3(-25, e.global_position.y, 8)
		p.vitals.hp = p.vitals.max_hp
		if e.state == Enemy.S.ADV:
			adv_frames += 1
	return [adv_frames, e.advantage()]


func test_leap_is_warned_in_advance_and_cover_prevents_it() -> void:
	var open: Array = await _adv_run(false)
	assert_eq(open[1], "leap")
	var tele := float(DataDB.survival["advantages"]["leap"]["telegraph_s"])
	assert_gte(float(open[0]) / 60.0, tele * 0.9, "ponnahdus varoitetaan ennakkoon (%d kehystä)" % open[0])
	var covered: Array = await _adv_run(true)
	assert_eq(int(covered[0]), 0, "suoja estää ponnahduksen")
