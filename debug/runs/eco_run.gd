extends Node
## Bottiajo: simuloi maailman ekosysteemiä satoja tunteja ilman pelaajaa ja raportoi tasapainon.
## Käyttö: godot --headless --path . debug/runs/eco_run.tscn -- [tunnit] [siemen]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var hours := int(args[0]) if args.size() > 0 else 500
	var seed_v := int(args[1]) if args.size() > 1 else 7
	var ok := true
	var reasons := {}
	for rid in DataDB.regions["regions"]:
		var w := WorldState.create(seed_v, rid)
		var def := DataDB.region_def(rid)
		RegionGen.populate(w, rid, def, CaveSdf.new(def["cave"]))
		var nests: Array = w.region(rid)["nests"]
		var lo := {}
		var hi := {}
		for h in hours:
			Ecosystem.step_hour(nests)
			for r in Presence.roam_hour(w, rid):
				reasons[r["reason"]] = int(reasons.get(r["reason"], 0)) + 1
			if h >= 48:
				for n in nests:
					var k := str(n["id"])
					lo[k] = minf(float(lo.get(k, 99.0)), float(n["pop"]))
					hi[k] = maxf(float(hi.get(k, 0.0)), float(n["pop"]))
		var line := "%s: " % rid
		for n in nests:
			var k := str(n["id"])
			var stable := float(lo[k]) > 0.5 and float(hi[k]) <= float(n["cap"]) + 0.001
			if not stable:
				ok = false
			line += "%s(%s) %.1f–%.1f/%d%s  " % [k, n["species"], lo[k], hi[k], int(n["cap"]), "" if stable else " EPÄVAKAA"]
		print(line)
	print("LÄSNÄOLON SYYT (kulkijat %d h): %s" % [hours, str(reasons)])
	print("EKOSYSTEEMI %d h: %s" % [hours, "vakaa" if ok else "EPÄVAKAA"])
	get_tree().quit(0 if ok else 1)
