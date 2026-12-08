extends GutTest
## Liian vahvat olennot (docs/core/decisions.md 19.11.): ei aluepomoa eikä areenaa. Jättiläisiä on vain muutama koko luolassa; suuret ovat tavallisia lajeja vahvempia ja elävät
## omassa elintilassaan. Aloitusalueella saa olla liian vahva olento, kunhan (1) sen tunnistaa vaarallisiksi ennen kontaktia, (2) sen ohi pääsee eikä se tuki ainoaa reittiä
## ja (3) sen elintilassa on jotain, mihin kannattaa palata.

var world: Node3D


func before_each() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	await get_tree().physics_frame
	await get_tree().physics_frame


func after_each() -> void:
	Fx.reset()


func _r1_species() -> Array:
	var d := DataDB.region_def("r1")
	var ids: Array = []
	for m in d["monsters"]:
		ids.append(str(m["type"]))
	for n in d["nests"]:
		ids.append(str(n["species"]))
		if n.has("leader"):
			ids.append(str(n["leader"]))
	for w in d.get("wanderers", []):
		ids.append(str(w["species"]))
	return ids


func _strong() -> Array:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	var out: Array = []
	for id in _r1_species():
		if not id in out and Ecology.strength_ratio(run, id) < 0.5:
			out.append(id)
	return out


func test_there_is_no_regional_boss_concept() -> void:
	for rid in DataDB.regions["regions"]:
		assert_false(DataDB.region_def(rid).has("guardian"), "%s: ei aluepomoa" % rid)
	for sid in DataDB.monsters:
		assert_false(DataDB.monsters[sid].has("boss"), "%s: ei pomo-määrettä (vain kokoluokka)" % sid)
	var sizes := {}
	for sid in DataDB.monsters:
		sizes[str(DataDB.monsters[sid].get("size", "normal"))] = true
	assert_true(sizes.has("giant") and sizes.has("large") and sizes.has("normal"))


func test_giants_are_few_have_hoards_and_felling_them_all_is_the_end_goal() -> void:
	var total := 0
	for rid in DataDB.regions["regions"]:
		for g in DataDB.region_def(rid).get("giants", []):
			total += 1
			assert_eq(str(DataDB.monsters[str(g["species"])]["size"]), "giant")
			assert_gt(int(g["hoard"]["equipment"]), 0, "kätkö jättiläisen elintilassa")
	assert_gte(total, 1)
	assert_lte(total, 4, "jättiläisiä vain muutama koko luolassa")
	var w := WorldState.create(5, "r1")
	assert_false(Region._all_giants_dead(w), "tavoite ei ole täynnä alussa")
	for rid in DataDB.regions["regions"]:
		for g in DataDB.region_def(rid).get("giants", []):
			var gl: Array = w.region(rid).get("giants_dead", [])
			gl.append(str(g["id"]))
			w.region(rid)["giants_dead"] = gl
	assert_true(Region._all_giants_dead(w), "kaikkien jättiläisten kaataminen täyttää tavoitteen")


func test_large_ones_are_unevenly_distributed_and_not_bosses() -> void:
	var per: Array = []
	for rid in DataDB.regions["regions"]:
		var d := DataDB.region_def(rid)
		var n := 0
		for nest in d["nests"]:
			if str(DataDB.monsters[str(nest["species"])].get("size", "")) == "large":
				n += 1
		for w in d.get("wanderers", []):
			if str(DataDB.monsters[str(w["species"])].get("size", "")) == "large":
				n += 1
		per.append(n)
	assert_gt(per.max(), 0, "suuria on")
	assert_true(per.min() != per.max(), "suuria ei ole tasan yksi per alue")
	assert_true(0 in per, "joillain alueilla ei ole yhtään")


func test_every_too_strong_creature_is_recognisable_before_contact() -> void:
	var strong := _strong()
	assert_gt(strong.size(), 0, "aloitusalueella on liian vahva olento (periaate sallii sen)")
	for id in strong:
		var p: Dictionary = DataDB.monsters[id]["presence"]
		assert_gte(float(p["cue_radius"]), 30.0, "%s: vihje kuuluu kauas" % id)
		assert_gt(float(p["cue_radius"]), float(p["wake_radius"]) * 3.0, "%s: vihje tulee selvästi ennen kontaktia" % id)


func test_the_cue_is_felt_at_a_distance() -> void:
	var target: Enemy = null
	var strong := _strong()
	for e in get_tree().get_nodes_in_group("enemies"):
		if world.region.is_ancestor_of(e) and (e as Enemy).cfg.has("presence") and (e as Enemy).monster_id in strong:
			if target == null or (e as Enemy).max_hp > target.max_hp:
				target = e
	assert_not_null(target, "liian vahva olento elää aloitusalueella")
	var spot := Vector3.ZERO
	for k in DataDB.region_def("r1")["spaces"]:
		var h: Array = DataDB.region_def("r1")["spaces"][k]["hall"]
		var dd := Vector2(float(h[0]), float(h[2])).distance_to(Vector2(target.global_position.x, target.global_position.z))
		if dd > 18.0 and dd < float(target.cfg["presence"]["cue_radius"]) - 2.0:
			var fp: Vector3 = world.region.floor_at(float(h[0]), float(h[2]))
			if fp.y != -INF:
				spot = fp
				break
	assert_ne(spot, Vector3.ZERO, "löytyi sali sopivalla etäisyydellä")
	world.player.global_position = spot + Vector3(0, 0.3, 0)
	var before: int = world.region.presence_cues
	for _i in 3600:
		await get_tree().physics_frame
		if world.region.presence_cues > before:
			break
	assert_gt(world.region.presence_cues, before, "vihje tuntuu ennen kontaktia")
	assert_eq(target.threat_text(), "overwhelming", "Arviointi tunnistaa vaarallisuuden")


func test_strong_creatures_do_not_block_the_only_route() -> void:
	var d := DataDB.region_def("r1")
	var strong := _strong()
	var checked := 0
	# jokaisen liian vahvan kulkijan elintila erikseen: sen salit kiertämällä muut tilat yhdistyvät yhä keskenään
	for w in d["wanderers"]:
		if not str(w["species"]) in strong:
			continue
		var halls: Array = [str(w["space"]), str(w.get("route_to", w["space"]))]
		var links: Array = d["space_links"]
		var keys: Array = (d["spaces"] as Dictionary).keys()
		for h in halls:
			keys.erase(h)
		var seen := {str(keys[0]): true}
		var q: Array = [str(keys[0])]
		while not q.is_empty():
			var k2: String = q.pop_front()
			for l in links:
				if str(l[0]) in halls or str(l[1]) in halls:
					continue
				var other := ""
				if str(l[0]) == k2:
					other = str(l[1])
				elif str(l[1]) == k2:
					other = str(l[0])
				if other != "" and not seen.has(other):
					seen[other] = true
					q.append(other)
		var cut: Array = keys.filter(func(k: String) -> bool: return not seen.has(k))
		assert_eq(cut.size(), 0, "%s (%s): elintilan salien ohi pääsee, katkeavat tilat %s" % [w["species"], w["space"], str(cut)])
		checked += 1
	assert_gt(checked, 0)


func test_something_worth_returning_for_lies_in_the_creatures_territory() -> void:
	var d := DataDB.region_def("r1")
	var w := WorldState.create(77, "r1")
	RegionGen.populate(w, "r1", d, CaveSdf.new(d["cave"]))
	var found := 0
	for wd in d["wanderers"]:
		for gs in wd.get("grazing", []):
			var near := 0
			for it in w.region("r1")["items"]:
				if str(it["type"]) == "mineral" and Vector2(float(it["pos"][0]) - float(gs[0]), float(it["pos"][2]) - float(gs[1])).length() < 4.0:
					near += 1
			assert_gt(near, 0, "laidunpaikalla on kivi-ainesta %s" % str(gs))
			found += 1
	assert_gt(found, 0)


func test_sentinel_stands_still_guards_a_hoard_and_is_not_a_chase_arena() -> void:
	var d := DataDB.region_def("r1")
	assert_gt((d.get("sentinels", []) as Array).size(), 0, "aloitusalueella on paikallaan seisova suuri")
	var w := WorldState.create(78, "r1")
	RegionGen.populate(w, "r1", d, CaveSdf.new(d["cave"]))
	for sn in d["sentinels"]:
		var cfg: Dictionary = DataDB.monsters[str(sn["species"])]
		assert_eq(str(cfg["size"]), "large")
		assert_lt(float(cfg["chase_time"]), 30.0, "ei loputonta takaa-ajoa")
		assert_lt(float(cfg["fov_deg"]), 180.0, "ei 360 asteen näköä")
		var cache := 0
		for c in w.region("r1")["chests"]:
			if str(c.get("kind", "")) == "cache" and Vector2(float(c["pos"][0]) - float(sn["hoard_pos"][0]), float(c["pos"][2]) - float(sn["hoard_pos"][1])).length() < 1.0:
				cache += 1
		assert_eq(cache, 1, "kammiossa on kätkö")
		var live := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if world.region.is_ancestor_of(e) and (e as Enemy).has_meta("sentinel_id"):
				live += 1
		assert_gt(live, 0, "vartija on paikallaan alueella")
