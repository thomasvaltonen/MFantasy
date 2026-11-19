extends GutTest
## Aloitusalueen liian vahvat olennot (docs/decisions.md 19.11.): saavat olla, kunhan (1) ne tunnistaa vaarallisiksi ennen kontaktia, (2) niiden ohi pääsee
## eivätkä ne tuki ainoaa reittiä ja (3) niiden takana on jotain, mihin kannattaa palata.

var world: Node3D


func before_each() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	await get_tree().physics_frame
	await get_tree().physics_frame


func after_each() -> void:
	Fx.reset()


func _strong_species() -> Array:
	var d := DataDB.region_def("r1")
	var out: Array = []
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	var ids: Array = []
	for m in d["monsters"]:
		ids.append(str(m["type"]))
	for n in d["nests"]:
		ids.append(str(n["species"]))
		if n.has("leader"):
			ids.append(str(n["leader"]))
	for w in d.get("wanderers", []):
		ids.append(str(w["species"]))
	if d.has("guardian"):
		ids.append(str(d["guardian"]["type"]))
	for id in ids:
		if not id in out and Ecology.strength_ratio(run, id) < 0.5:
			out.append(id)
	return out


func test_every_too_strong_creature_is_recognisable_before_contact() -> void:
	var strong := _strong_species()
	assert_gt(strong.size(), 0, "aloitusalueella on liian vahva olento (periaate sallii sen)")
	for id in strong:
		var m: Dictionary = DataDB.monsters[id]
		assert_true(m.has("presence"), "%s: läsnäolon vihje ennen kontaktia" % id)
		var p: Dictionary = m["presence"]
		assert_gte(float(p["cue_radius"]), 30.0, "%s: vihje kuuluu kauas" % id)
		assert_gt(float(p["cue_radius"]), float(p["wake_radius"]) * 3.0, "%s: vihje tulee selvästi ennen heräämistä" % id)


func test_the_cue_is_felt_at_a_distance_and_the_creature_does_not_wake() -> void:
	var g: Dictionary = DataDB.region_def("r1")["guardian"]
	var gp: Vector3 = world.region._guardian_pos
	# pelaaja seisoo vartijan salin naapurisalissa (lähin sali, jonka keskipiste on 15-35 m päässä)
	var spot := Vector3.ZERO
	for k in DataDB.region_def("r1")["spaces"]:
		var h: Array = DataDB.region_def("r1")["spaces"][k]["hall"]
		var dd := Vector2(float(h[0]), float(h[2])).distance_to(Vector2(float(g["pos"][0]), float(g["pos"][1])))
		if dd > 15.0 and dd < 35.0:
			var fp: Vector3 = world.region.floor_at(float(h[0]), float(h[2]))
			if fp.y != -INF:
				spot = fp
				break
	assert_ne(spot, Vector3.ZERO, "löytyi naapurisali")
	world.player.global_position = spot + Vector3(0, 0.3, 0)
	var before: int = world.region.presence_cues
	for _i in 1000:
		await get_tree().physics_frame
	assert_gt(world.region.presence_cues, before, "vihje tuntuu 28 m päässä")
	assert_true(world.region.guardian.dormant, "olento ei herää kaukana (ohi pääsee)")
	assert_gt(world.player.global_position.distance_to(gp), 20.0)
	var tt: String = world.region.guardian.threat_text()
	assert_eq(tt, "ylivoimainen", "Arviointi tunnistaa vaarallisuuden")


func test_strong_creatures_do_not_block_the_only_route() -> void:
	var d := DataDB.region_def("r1")
	var gpos := Vector2(float(d["guardian"]["pos"][0]), float(d["guardian"]["pos"][1]))
	var best := ""
	var best_d := INF
	for k in d["spaces"]:
		var h: Array = d["spaces"][k]["hall"]
		var dist := Vector2(float(h[0]), float(h[2])).distance_to(gpos)
		if dist < best_d:
			best_d = dist
			best = str(k)
	# poistetaan vartijan sali: kaikki muut tilat pysyvät yhteydessä keskenään
	var links: Array = d["space_links"]
	var keys: Array = (d["spaces"] as Dictionary).keys()
	keys.erase(best)
	var seen := {str(keys[0]): true}
	var q: Array = [str(keys[0])]
	while not q.is_empty():
		var k2: String = q.pop_front()
		for l in links:
			if str(l[0]) == best or str(l[1]) == best:
				continue
			var other := ""
			if str(l[0]) == k2:
				other = str(l[1])
			elif str(l[1]) == k2:
				other = str(l[0])
			if other != "" and not seen.has(other):
				seen[other] = true
				q.append(other)
	assert_eq(seen.size(), keys.size(), "vartijan salia (%s) ei tarvitse käyttää: muut tilat yhdistyvät" % best)
	# ja siirtymä (poistuminen) on muualla kuin vartijan salissa
	var t: Dictionary = (d["transitions"] as Array)[0]
	assert_gt(Vector2(float(t["pos"][0]), float(t["pos"][1])).distance_to(gpos), 25.0, "vartija ei sijaitse siirtymän luona")


func test_something_worth_returning_for_lies_behind_the_creature() -> void:
	var g: Dictionary = DataDB.region_def("r1")["guardian"]
	assert_true(g.has("reward"), "vartijan takana on palkinto")
	assert_gte(int(g["reward"]["equipment"]), 1)
