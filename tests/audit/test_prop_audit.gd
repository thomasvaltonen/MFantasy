extends GutTest
## Tarkistusryhmä (ei nopea eikä hidas ryhmä): propit usealla siemenellä kullakin alueella. Ajetaan ennen vientiä ja propsi- tai sijoittelumuutosten jälkeen
## (`node tools/run_tests.js audit`), ei jokaisen muutoksen jälkeen. Mittaa upotuksen maailmaan, päällekkäisyyden toisten proppien kanssa ja kiinnityksen
## (core/prop_audit.gd); rajat proppityypeittäin `data/prop_rules.json` (jokaisella poikkeuksella perustelu).

const SEEDS := 6
const FIRST_SEED := 1000
## Old open findings, listed one by one, so that a new finding in the same area still fails. Rewrite only after reviewing the
## findings: PROP_BASELINE_WRITE=1 node tools/run_tests.js audit test_prop_audit.gd
const BASELINE := "res://tests/audit/prop_baseline.json"
const BASELINE_TOLERANCE := 0.5   # metres


static func _key(f: Dictionary) -> String:
	return "%d|%s|%s|%s" % [int(f["seed"]), f["kind"], f["role"], f["other"]]


static func _load_baseline() -> Dictionary:
	if not FileAccess.file_exists(BASELINE):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(BASELINE))
	return data if data is Dictionary else {}


## Findings that no baseline row covers; each row excuses one finding.
static func _unlisted(found: Array, rows: Array) -> Array:
	var left := rows.duplicate()
	var out: Array = []
	for f in found:
		var hit := -1
		for i in left.size():
			var p: Array = left[i]["pos"]
			if str(left[i]["key"]) == _key(f) and (f["pos"] as Vector3).distance_to(Vector3(p[0], p[1], p[2])) <= BASELINE_TOLERANCE:
				hit = i
				break
		if hit < 0:
			out.append(f)
		else:
			left.remove_at(hit)
	return out


static func _write_baseline(rid: String, found: Array) -> void:
	var data := _load_baseline()
	data[rid] = found.map(func(f: Dictionary) -> Dictionary:
		var p: Vector3 = (f["pos"] as Vector3).snapped(Vector3.ONE * 0.01)
		return {"key": _key(f), "pos": [p.x, p.y, p.z]})
	var out := FileAccess.open(BASELINE, FileAccess.WRITE)
	out.store_string(JSON.stringify(data, " "))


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
	if OS.get_environment("PROP_BASELINE_WRITE") == "1":
		_write_baseline(rid, fs)
	var total := fs.size()
	fs = _unlisted(fs, _load_baseline().get(rid, []))
	if total > fs.size():
		print("PROPPITARKISTUS %s: %d vanhaa löydöstä listalla (prop_baseline.json)" % [rid, total - fs.size()])
	var lines: Array = []
	for f in fs.slice(0, 12):
		lines.append("siemen %d %s %s%s %.2f (%s) %s" % [f["seed"], f["kind"], f["role"], (" x " + str(f["other"])) if f["other"] != "" else "", float(f["depth"]), str((f["pos"] as Vector3).snapped(Vector3(0.1, 0.1, 0.1))), str(f.get("group", ""))])
	print("PROPPITARKISTUS %s: %d löydöstä %d siemenellä" % [rid, fs.size(), SEEDS])
	for l in lines:
		print("   ", l)
	assert_eq(fs.size(), 0, "%s: uusia proppilöydöksiä (ks. tulostus, data/prop_rules.json ja prop_baseline.json)" % rid)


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
