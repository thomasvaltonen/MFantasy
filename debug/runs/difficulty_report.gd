extends Node
## Vaikeuden jakautuminen alueittain (lajien kiinteistä arvoista): keskiuhka (sqrt(HP x vahinko), painotettu), vahvin laji, vartija ja helpon saaliin osuus
## (lajit, jotka 8. tason pelaaja saa varomaan). godot --headless --path . debug/runs/difficulty_report.tscn

func _ready() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	while run.progression.level < 8:
		run.add_xp(run.progression.xp_needed())
	for rid in ["r1", "r2", "r3", "r4", "r5", "r6"]:
		var d := DataDB.region_def(rid)
		var tot := 0.0
		var wsum := 0.0
		var easy := 0.0
		var top := 0.0
		for m in d["monsters"]:
			var t := Ecology.species_strength(str(m["type"]))
			var w := float(m["weight"])
			tot += t * w
			wsum += w
			top = maxf(top, t)
			if Ecology.caution(Ecology.strength_ratio(run, str(m["type"]))) > 0.5:
				easy += w
		var g := Ecology.species_strength(str(d["guardian"]["type"])) if d.has("guardian") else 0.0
		print("ALUE %s keskiuhka %.1f vahvin %.1f vartija %.1f helppoa saalista %d %%" % [rid, tot / wsum, top, g, int(round(100.0 * easy / wsum))])
	get_tree().quit()
