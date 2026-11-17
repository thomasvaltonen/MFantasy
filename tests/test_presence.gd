extends GutTest
## Läsnäolon syy: jokaisella viholliselle on kelvollinen syy ja ankkuri; pesän ulkopuoliset syntyvät simulaation tapahtumista.

var room: Node3D


func _check_all_enemies(where: String) -> int:
	var n := 0
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e.is_dead:
			continue
		n += 1
		assert_true(Presence.is_valid(e.presence_reason, e.has_anchor), "%s: %s:llä on syy ja ankkuri (syy '%s')" % [where, e.monster_id, e.presence_reason])
		if e.has_anchor:
			assert_true(is_finite(e.presence_anchor.x) and is_finite(e.presence_anchor.y) and is_finite(e.presence_anchor.z), "ankkuri on kelvollinen")
	return n


func test_data_is_valid_and_reasons_cover_residents_and_visitors() -> void:
	assert_eq(DataDB.errors.size(), 0, str(DataDB.errors))
	for r in ["home", "guarding", "feeding", "patrol", "hunting", "scavenging", "migration", "raid"]:
		assert_true(DataDB.presence["reasons"].has(r), "syy %s" % r)
	for ev in DataDB.presence["events"]:
		assert_eq(Conditions.validate(ev["when"], "t").size(), 0)


func test_every_enemy_in_the_loaded_world_has_a_reason_and_anchor() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 3:
		await get_tree().physics_frame
	assert_gt(_check_all_enemies("r1"), 3, "alueella on vihollisia")


func test_roamers_come_from_simulation_events_and_have_reasons() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 3:
		await get_tree().physics_frame
	var w: WorldState = GameState.world
	var rid: String = room.region.id
	for n in w.region(rid)["nests"]:
		n["pop"] = float(n["cap"])
	var before := get_tree().get_nodes_in_group("enemies").size()
	room.region._hour_t = 1.0e6
	await get_tree().process_frame
	await get_tree().process_frame
	var roamers: Array = w.region(rid)["roamers"]
	assert_gt(roamers.size(), 0, "ylikansoitus synnytti kulkijan")
	var found := 0
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e.roamer_id != "":
			found += 1
			assert_eq(e.nest_id, "", "kulkijalla ei ole pesää")
	assert_gt(found, 0, "kulkija on kentällä")
	assert_gte(get_tree().get_nodes_in_group("enemies").size(), before - 0, "ei katoa tyhjästä")
	_check_all_enemies("kulkijoiden jälkeen")


func test_abstract_simulation_never_creates_reasonless_roamers() -> void:
	var seen := {}
	for rid in DataDB.regions["regions"]:
		var def := DataDB.region_def(rid)
		var w := WorldState.create(77, rid)
		RegionGen.populate(w, rid, def, CaveSdf.new(def["cave"]))
		for n in w.region(rid)["nests"]:
			n["pop"] = float(n["cap"])
		for _h in 200:
			Ecosystem.step_hour(w.region(rid)["nests"])
			for r in Presence.roam_hour(w, rid):
				seen[r["reason"]] = int(seen.get(r["reason"], 0)) + 1
				assert_true(Presence.is_valid(str(r["reason"]), (r["anchor"] as Array).size() == 3), "kulkijalla on kelvollinen syy ja ankkuri")
				assert_true(DataDB.ecology["species"].has(r["species"]))
				assert_false(w.nest(rid, str(r["source"])).is_empty(), "lähtöpesä on olemassa")
			assert_lte((w.region(rid)["roamers"] as Array).size(), int(DataDB.presence["max_roamers"]))
	assert_gt(seen.size(), 0, "tapahtumia syntyi (%s)" % str(seen))
