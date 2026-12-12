extends Node
## Bottiajo: godot --headless --path . debug/runs/bot_run.tscn -- [kierroksia per arkkityyppi] [siemen]
## Tulostaa ajan ensimmäiseen evoluutioon ja haarojen jakauman. Raportti myös tiedostoon user://bot_report.json.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 100
	var seed_value := int(args[1]) if args.size() > 1 else 1
	var rep := Sim.report(n, seed_value)
	print("=== BOTTIAJO (%d kierrosta / arkkityyppi, siemen %d) ===" % [n, seed_value])
	for a in rep:
		var r: Dictionary = rep[a]
		print("%-7s 1. evoluutio min: %s   2.: %s   jumissa: %d   haarat1: %s   haarat2: %s" % [a, str(r["first_evo_min"]), str(r["second_evo_min"]), int(r["stuck_before_first"]), str(r["tier1_forms"]), str(r["tier2_forms"])])
	var det := Detection.report(15.0, float(DataDB.balance["world"]["player_light"]["energy"]), 1.6, 9.0, DataDB.balance["world"]["detection"])
	print("=== HAVAINTO (perusnäkökantama 15 m) ===")
	for k in det:
		print("%-42s %.1f m" % [k, float(det[k])])
	rep["detection"] = det
	var dist := {}
	for rid in DataDB.regions["regions"]:
		var def := DataDB.region_def(rid)
		var w := WorldState.create(seed_value, rid)
		RegionGen.populate(w, rid, def, CaveSdf.new(def["cave"]))
		for nn in w.region(rid)["nests"]:
			var predator := not (Ecology.species(str(nn["species"])).get("prey", []) as Array).is_empty()
			var has_route := not (nn["route"] as Array).is_empty()
			var guards := mini(int(nn["guards"]), int(floor(float(nn["pop"]))))
			var rest := int(floor(float(nn["pop"]))) - guards
			dist["guarding"] = int(dist.get("guarding", 0)) + guards + (1 if bool(nn["leader_alive"]) else 0)
			var rr := Presence.resident_reason(false, false, has_route, predator)
			dist[rr] = int(dist.get(rr, 0)) + rest
		for n2 in w.region(rid)["nests"]:
			n2["pop"] = float(n2["cap"])
		for _h in 200:
			Ecosystem.step_hour(w.region(rid)["nests"])
			for r in Presence.roam_hour(w, rid):
				dist[r["reason"]] = int(dist.get(r["reason"], 0)) + 1
	print("=== LÄSNÄOLON SYYT (asukkaat alussa + kulkijat 200 h) ===")
	print(str(dist))
	rep["presence"] = dist
	var f := FileAccess.open("user://bot_report.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rep, "  "))
	get_tree().quit()
