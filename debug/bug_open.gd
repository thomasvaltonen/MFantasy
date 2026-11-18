extends Node
## Avaa F8-bugiraportin sijainnin pelissä: lataa maailman siemenestä, siirtää pelaajan raportin paikkaan ja kameran samaan suuntaan.
## Käyttö: godot --path . debug/bug_open.tscn -- [raporttikansio]   (oletus: uusin user://bugreports/-raportti)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else BugReport.latest()
	var r := BugReport.read(dir)
	if r.is_empty():
		push_error("Raporttia ei löydy: %s" % dir)
		get_tree().quit(1)
		return
	GameState.new_world(int(r["seed"]))
	GameState.world.current_region = str(r["region"])
	GameState.world.play_seconds = float(r["play_seconds"])
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 6:
		await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var pos: Array = r["player_pos"]
		p.global_position = Vector3(pos[0], pos[1], pos[2])
		p._yaw = float(r["player_yaw"])
		p._pitch = float(r["player_pitch"])
	print("Avattu raportti %s: alue %s, siemen %s, sijainti %s" % [dir, r["region"], r["seed"], str(r["player_pos"])])
