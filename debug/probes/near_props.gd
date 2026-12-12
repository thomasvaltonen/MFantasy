extends Node
## Kehittäjätyökalu: raportin paikan lähellä olevat rekvisiitat (rooli, paikka, koko, etäisyys). Käyttö: godot --headless --path . debug/probes/near_props.tscn -- <raporttikansion koko polku> [säde]
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var r := BugReport.read(args[0])
	var radius := float(args[1]) if args.size() > 1 else 9.0
	GameState.new_world(int(r["seed"]))
	GameState.world.current_region = str(r["region"])
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var reg: Region = w.get("region")
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var pp: Array = r["player_pos"]
	var pos := Vector3(pp[0], pp[1], pp[2])
	print("NEAR alue %s, pelaaja %s" % [r["region"], pos])
	for rec in PropAudit.collect(reg):
		var d: float = rec.center.distance_to(pos)
		if d < radius:
			print("NEAR %s ryhmä %s keskipiste %s puolikoko %s etäisyys %.1f polku %s" % [rec.role, rec.group_name, rec.center.snapped(Vector3.ONE * 0.1), rec.half.snapped(Vector3.ONE * 0.1), d, str(rec.node.get_path())])
	get_tree().quit()
