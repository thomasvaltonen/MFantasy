extends Node
## Bottiajo: godot --headless --path . debug/bot_run.tscn -- [kierroksia per arkkityyppi] [siemen]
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
	var f := FileAccess.open("user://bot_report.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rep, "  "))
	get_tree().quit()
