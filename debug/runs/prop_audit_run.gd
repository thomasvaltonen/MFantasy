extends Node
## Proppitarkistus usealla siemenellä ja alueella (työkalu; tarkistusryhmä tests/audit käyttää samaa PropAuditia).
## Käyttö: godot --headless --path . debug/runs/prop_audit_run.tscn -- [siemeniä] [alueet pilkulla] [ensimmäinen siemen]
## Tulostaa löydöksien määrät alueittain ja lajeittain sekä yleisimmät proppityypit; kirjoittaa debug/output/prop_audit/report.json.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var n_seeds := int(a[0]) if a.size() > 0 else 4
	var regions: Array = (a[1].split(",") if a.size() > 1 and a[1] != "" else DataDB.regions["regions"].keys())
	var first := int(a[2]) if a.size() > 2 else 1000
	GameState.warm_neighbors = false
	GameState.autosave_enabled = false
	var all: Array = []
	var per_region: Dictionary = {}
	var props_total := 0
	var legacy_n := 0
	for rid in regions:
		for k in n_seeds:
			var seed_v := first + k * 7919
			GameState.new_world(seed_v)
			var vp := SubViewport.new()
			vp.own_world_3d = true
			add_child(vp)
			var r := Region.new()
			vp.add_child(r)
			r.build(rid, false)
			for _i in 4:
				await get_tree().physics_frame
			await get_tree().create_timer(0.4).timeout
			var recs := PropAudit.collect(r)
			props_total += recs.size()
			var fs_all := PropAudit.run(r, r.get_world_3d().direct_space_state)
			var fs: Array = []
			for f in fs_all:
				if not PropAudit.is_legacy(f, rid):
					fs.append(f)
			legacy_n += fs_all.size() - fs.size()
			for f in fs:
				f["region"] = rid
				f["seed"] = seed_v
			all.append_array(fs)
			per_region[rid] = int(per_region.get(rid, 0)) + fs.size()
			print("  %s siemen %d: %d propia, %d löydöstä" % [rid, seed_v, recs.size(), fs.size()])
			vp.queue_free()
			await get_tree().process_frame
	print("=== PROPPITARKISTUS: %d siementä, %d propia tarkistettu, %d löydöstä (+ %d tunnettua avointa vanhoissa pesissä) ===" % [n_seeds, props_total, all.size(), legacy_n])
	for rid in regions:
		var kinds := {}
		for f in all:
			if f["region"] == rid:
				kinds[f["kind"]] = int(kinds.get(f["kind"], 0)) + 1
		print("%s: %d  %s" % [rid, int(per_region.get(rid, 0)), str(kinds)])
	var by_role := {}
	for f in all:
		var key := "%s | %s%s  [%s]" % [f["kind"], f["role"], (" x " + f["other"]) if f["other"] != "" else "", f.get("group", "")]
		if not by_role.has(key):
			by_role[key] = {"n": 0, "max": 0.0}
		by_role[key]["n"] += 1
		by_role[key]["max"] = maxf(float(by_role[key]["max"]), float(f["depth"]))
	var keys := by_role.keys()
	keys.sort_custom(func(x: Variant, y: Variant) -> bool: return int(by_role[x]["n"]) > int(by_role[y]["n"]))
	for key in keys.slice(0, 40):
		print("  %5d  max %.2f  %s" % [int(by_role[key]["n"]), float(by_role[key]["max"]), key])
	var out: Array = []
	for f in all:
		var p: Vector3 = f["pos"]
		out.append({"region": f["region"], "seed": f["seed"], "kind": f["kind"], "role": f["role"], "other": f["other"], "depth": snappedf(float(f["depth"]), 0.01), "pos": [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)], "path": f["path"], "group": f.get("group", ""), "other_path": f.get("other_path", ""), "other_pos": [snappedf((f.get("other_pos", Vector3.ZERO) as Vector3).x, 0.1), snappedf((f.get("other_pos", Vector3.ZERO) as Vector3).y, 0.1), snappedf((f.get("other_pos", Vector3.ZERO) as Vector3).z, 0.1)]})
	var fh := FileAccess.open("res://debug/output/prop_audit/report.json", FileAccess.WRITE)
	fh.store_string(JSON.stringify(out, " "))
	fh.close()
	get_tree().quit()
