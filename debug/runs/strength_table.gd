extends Node
## Tulostaa pelaajan vahvuuden eri vaiheissa ja jokaisen lajin varovaisuuden (jatkuva reaktio). godot --headless --path . debug/runs/strength_table.tscn

func _ready() -> void:
	var states: Array = []
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	states.append(["taso 1", Ecology.player_strength(run)])
	for lv in [3, 5, 8]:
		while run.progression.level < lv:
			run.add_xp(run.progression.xp_needed())
		states.append(["taso %d" % lv, Ecology.player_strength(run)])
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	var f1 := ""
	for id in run.available_forms():
		f1 = id
		break
	if f1 != "" and run.evolve(f1):
		states.append(["1. aste (%s)" % f1, Ecology.player_strength(run)])
	print("PELAAJA: ", states)
	var rows: Array = []
	for sid in DataDB.ecology["species"]:
		var row := [sid, snappedf(Ecology.species_strength(sid), 0.1)]
		for st in states:
			row.append(snappedf(Ecology.caution(float(st[1]) / Ecology.species_strength(sid)), 0.01))
		rows.append(row)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) < float(b[1]))
	for r in rows:
		print("LAJI ", r)
	get_tree().quit()
