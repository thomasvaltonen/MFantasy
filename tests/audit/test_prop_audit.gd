extends GutTest
## Tarkistusryhmä (ei nopea eikä hidas ryhmä): propit usealla siemenellä kullakin alueella. Ajetaan ennen vientiä ja propsi- tai sijoittelumuutosten jälkeen
## (`node tools/run_tests.js audit`), ei jokaisen muutoksen jälkeen. Mittaa upotuksen maailmaan, päällekkäisyyden toisten proppien kanssa ja kiinnityksen
## (core/prop_audit.gd); rajat proppityypeittäin `data/prop_rules.json` (jokaisella poikkeuksella perustelu).

const SEEDS := 6
const FIRST_SEED := 1000


func _audit_region(rid: String) -> Array:
	GameState.warm_neighbors = false
	var all: Array = []
	for k in SEEDS:
		var seed_v := FIRST_SEED + k * 7919
		GameState.new_world(seed_v)
		var vp := SubViewport.new()
		vp.own_world_3d = true
		add_child_autofree(vp)
		var r := Region.new()
		vp.add_child(r)
		var done := [false]
		r.build_finished.connect(func() -> void: done[0] = true)
		r.build(rid, false)
		var g := 0
		while not done[0] and g < 6000:   # alue rakentuu viipaleina: tarkistus vasta valmiista alueesta
			g += 1
			await get_tree().physics_frame
		await get_tree().create_timer(0.4).timeout
		var fs := PropAudit.run(r, r.get_world_3d().direct_space_state)
		for f in fs:
			f["seed"] = seed_v
		all.append_array(fs)
		vp.queue_free()
		await get_tree().process_frame
	return all


func _check(rid: String) -> void:
	var all: Array = await _audit_region(rid)
	var fs: Array = []
	var legacy := 0
	for f in all:
		if PropAudit.is_legacy(f, rid):
			legacy += 1
		else:
			fs.append(f)
	if legacy > 0:
		print("PROPPITARKISTUS %s: %d tunnettua avointa löydöstä vanhoissa pesissä (uusitaan aluetyössä)" % [rid, legacy])
	var lines: Array = []
	for f in fs.slice(0, 12):
		lines.append("siemen %d %s %s%s %.2f (%s) %s" % [f["seed"], f["kind"], f["role"], (" x " + str(f["other"])) if f["other"] != "" else "", float(f["depth"]), str((f["pos"] as Vector3).snapped(Vector3(0.1, 0.1, 0.1))), str(f.get("group", ""))])
	print("PROPPITARKISTUS %s: %d löydöstä %d siemenellä" % [rid, fs.size(), SEEDS])
	for l in lines:
		print("   ", l)
	assert_eq(fs.size(), 0, "%s: proppilöydöksiä (ks. tulostus ja data/prop_rules.json)" % rid)


func test_r1_props() -> void:
	await _check("r1")


func test_r2_props() -> void:
	await _check("r2")


func test_r3_props() -> void:
	await _check("r3")


func test_r4_props() -> void:
	await _check("r4")


func test_r5_props() -> void:
	await _check("r5")


func test_r6_props() -> void:
	await _check("r6")


func test_rules_are_documented() -> void:
	var rr: Dictionary = PropAudit.rules()["roles"]
	for k in rr:
		assert_true(str((rr[k] as Dictionary).get("why", "")).length() > 20, "%s: poikkeuksella on perustelu (why)" % k)
