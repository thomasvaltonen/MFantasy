extends Node
## Prints the fight table (core/matchup.gd) per form and size class: `godot --headless --path . debug/runs/matchup_report.tscn`.

const ROWS := [["goblin_baby", 1], ["goblin_weak", 1], ["goblin_weak", 20], ["goblin_brute", 20], ["goblin_shadow", 20], ["goblin_crusher", 24], ["goblin_warlord", 32], ["goblin_titan", 40]]


func _ready() -> void:
	for row in ROWS:
		var st := Matchup.stats_of(row[0], row[1])
		print("== %s L%d  hp %.0f atk %.1f def %.1f" % [row[0], row[1], st["max_hp"], st["attack"], st["defense"]])
		for cls in ["small", "peer", "large", "giant"]:
			var parts: Array = []
			for sp in Matchup.of_class(cls):
				var r := Matchup.evaluate(row[0], row[1], sp)
				parts.append("%s %d/%.0f/%.0f" % [sp, r["survives"], r["fair"] * 100.0, r["surprise"] * 100.0])
			print("  %-5s %s" % [cls, "  ".join(parts)])
	print("columns: hits survived / fair win % / surprise win %")
	get_tree().quit()
