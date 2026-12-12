extends Node
## r1:n hautakummun lajien taistelutaulukko (core/matchup.gd): `godot --headless --path . debug/runs/den_balance.tscn`.

const ROWS := [["goblin_weak", 1], ["goblin_weak", 5], ["goblin_weak", 10], ["goblin_brute", 10], ["goblin_shadow", 10], ["goblin_brute", 15], ["goblin_shadow", 15]]
const SPECIES := ["rattling_skeleton", "helmed_skeleton", "horned_boneguard", "hooded_skeleton", "grave_lich", "death_knight"]


func _ready() -> void:
	for row in ROWS:
		var st := Matchup.stats_of(row[0], row[1])
		var parts: Array = []
		for sp in SPECIES:
			var r := Matchup.evaluate(row[0], row[1], sp)
			parts.append("%s %d/%.0f/%.0f" % [sp.substr(0, 8), r["survives"], r["fair"] * 100.0, r["surprise"] * 100.0])
		print("%-13s L%-2d hp %3.0f | %s" % [row[0], row[1], st["max_hp"], "  ".join(parts)])
	print("sarakkeet: kestetyt iskut / reilu voitto % / yllätysvoitto %")
	get_tree().quit()
