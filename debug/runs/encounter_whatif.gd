extends Node
## Quick what-if for a nest or group composition without loading the world (docs/plans/ecology/suunnitelma_ekosysteemi.md V5):
##   godot --headless --path . debug/runs/encounter_whatif.tscn -- "slag_spider@0,slag_spider@1.5,glow_spider@3" [cycle_s]
## Each entry is species@arrival_s; the measured in-game attack rhythm (about 1 s) is used unless given. Prints the class per profile
## of balance.json encounter.profiles. Not a replacement for the census: who really joins comes from debug/runs/encounter_probe.tscn.


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var cycle := float(args[1]) if args.size() > 1 else 1.0
	for spec in str(args[0]).replace("\"", "").split(";"):
		var roster: Array = []
		for part in spec.split(","):
			var p := part.strip_edges().split("@")
			if not DataDB.monsters.has(p[0]):
				print("unknown species ", p[0])
				continue
			roster.append({"species": p[0], "at": float(p[1]) if p.size() > 1 else 0.0, "cycle": cycle})
		var line := spec + "\t"
		for prof in DataDB.balance["encounter"]["profiles"]:
			var r := Encounter.evaluate(str(prof[0]), int(prof[1]), roster)
			line += "%s %d: %s %d%%\t" % [prof[0], prof[1], str(r["class"]).substr(0, 4), roundi(float(r["win"]) * 100.0)]
		print(line)
	get_tree().quit()

