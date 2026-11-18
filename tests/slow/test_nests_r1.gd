extends GutTest
## Aloitusalueen pesät: harvinaisia, lajin tarpeiden mukaisilla paikoilla (ei koskaan salin keskellä), vyöhykkeet kammion muodon mukaan,
## jäljet tihenevät pesää lähestyessä, elinkaaren tilat.

func _def() -> Dictionary:
	return DataDB.region_def("r1")


func _dist_links(a: String, b: String) -> int:
	var links: Array = _def()["space_links"]
	var seen := {a: 0}
	var q: Array = [a]
	while not q.is_empty():
		var k: String = q.pop_front()
		for l in links:
			var o := ""
			if l[0] == k:
				o = l[1]
			elif l[1] == k:
				o = l[0]
			if o != "" and not seen.has(o):
				seen[o] = int(seen[k]) + 1
				q.append(o)
	return int(seen.get(b, 99))


func test_nests_are_rare_and_never_in_the_middle_of_a_hall() -> void:
	var d := _def()
	var active := 0
	var spaces_with_nest := {}
	for n in d["nests"]:
		if str(n["status"]) != "abandoned":
			active += 1
		spaces_with_nest[n["space"]] = true
		for k in d["spaces"]:
			var h: Array = d["spaces"][k]["hall"]
			var dist := Vector2(float(n["pos"][0]) - float(h[0]), float(n["pos"][2]) - float(h[2])).length()
			assert_gt(dist, 0.9 * minf(float(h[3]), float(h[4])), "%s: pesä ei ole salin %s keskellä (%.1f m)" % [n["id"], k, dist])
	assert_lte(active, 2, "asuttuja pesiä enintään kaksi")
	assert_gte(active, 1)
	assert_lte(spaces_with_nest.size() * 2, (d["spaces"] as Dictionary).size(), "suurin osa tiloista on ilman pesää")


func test_every_nest_site_meets_the_needs_of_its_species() -> void:
	var d := _def()
	var predators: Array = []
	for n in d["nests"]:
		if str(n["status"]) != "abandoned" and not (Ecology.species(str(n["species"])).get("prey", []) as Array).is_empty():
			predators.append(n["space"])
	for n in d["nests"]:
		var h: Dictionary = Ecology.species(str(n["species"]))["habitat"]
		var at: Dictionary = d["spaces"][n["space"]]["attrs"]
		assert_gte(float(at["shelter"]), float(h.get("min_shelter", 0.0)), "%s: suojaisuus" % n["id"])
		if bool(h.get("dark", false)):
			assert_true(bool(at["dark"]), "%s: pimeys" % n["id"])
		if bool(h.get("warm", false)):
			assert_true(bool(at["warm"]), "%s: lämpö" % n["id"])
		if bool(h.get("rough_walls", false)):
			assert_true(bool(at["rough_walls"]), "%s: kiinnittymispinnat" % n["id"])
		if bool(h.get("high_ledge", false)):
			assert_true(bool(at["high_ledge"]), "%s: korkeus" % n["id"])
		if bool(h.get("water_near", false)):
			var wet := bool(at["water"])
			for k in d["spaces"]:
				if bool(d["spaces"][k]["attrs"]["water"]) and _dist_links(str(n["space"]), str(k)) <= 1:
					wet = true
			assert_true(wet, "%s: vesi lähellä" % n["id"])
		if str(n["status"]) != "abandoned" and int(h.get("min_link_dist_from_predators", 0)) > 0 and (Ecology.species(str(n["species"])).get("prey", []) as Array).is_empty():
			for ps in predators:
				assert_gte(_dist_links(str(n["space"]), str(ps)), int(h["min_link_dist_from_predators"]), "%s: etäisyys saalistajista" % n["id"])


func test_zones_follow_the_shape_of_the_chamber() -> void:
	var d := _def()
	var sdf := CaveSdf.new(d["cave"])
	for n in d["nests"]:
		var kinds := {}
		var dists: Array = []
		for z in n["zones"]:
			kinds[z["kind"]] = true
			var p := Vector3(float(n["pos"][0]) + float(z["off"][0]), float(n["pos"][1]) + 1.0, float(n["pos"][2]) + float(z["off"][1]))
			assert_lt(sdf.air(p), 0.0, "%s: vyöhyke %s on tilassa" % [n["id"], z["kind"]])
			dists.append(Vector2(float(z["off"][0]), float(z["off"][1])).length())
		assert_eq(kinds.size(), 4, "makuu, ruoka, jätökset, vartio")
		dists.sort()
		assert_gt(float(dists[-1]) - float(dists[0]), 0.8, "%s: vyöhykkeet eivät ole kiinteällä ympyrällä" % n["id"])


func test_traces_thicken_towards_the_nest_and_borders_are_marked() -> void:
	for n in _def()["nests"]:
		var bins := [0, 0, 0, 0]
		var marker := false
		for t in n["traces"]:
			if str(t["kind"]) == "marker":
				marker = true
				continue
			var s := float(t["s"])
			if s < 6.0:
				bins[0] += 1
			elif s < 12.0:
				bins[1] += 1
			elif s < 24.0:
				bins[2] += 1
			elif s < 48.0:
				bins[3] += 1
		var dens := [bins[0] / 6.0, bins[1] / 6.0, bins[2] / 12.0, bins[3] / 24.0]
		assert_gt(float(dens[0]), float(dens[2]), "%s: jälkiä enemmän pesän lähellä (%s)" % [n["id"], str(dens)])
		assert_gte(float(dens[1]), float(dens[3]), "%s: tiheys ei kasva etäisyyden mukana" % n["id"])
		assert_true(marker, "%s: reviirin rajalla on merkki" % n["id"])


func test_lifecycle_states_are_present_and_abandoned_nest_has_no_residents() -> void:
	var states := {}
	for n in _def()["nests"]:
		states[n["status"]] = true
		if str(n["status"]) == "abandoned":
			assert_eq(int(n["start"]), 0, "hylätyssä pesässä ei ole asukkaita")
	for s in ["new", "established"]:
		assert_true(states.has(s), "tila %s" % s)


func test_world_has_traces_and_every_nest_has_its_own_room() -> void:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r1", false)
	for _i in 3:
		await get_tree().physics_frame
	var traces := 0
	for t in get_tree().get_nodes_in_group("traces"):
		if r.is_ancestor_of(t):
			traces += 1
	assert_gt(traces, 15, "jälkiä syntyy (%d)" % traces)
	var rooms := 0
	for nn in get_tree().get_nodes_in_group("nest_rooms"):
		if r.is_ancestor_of(nn):
			rooms += 1
	assert_eq(rooms, (r.def["nests"] as Array).size(), "jokaisella pesällä on oma huone")
