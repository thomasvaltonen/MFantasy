extends Node
## Kehittäjätyökalu: avaa testihuoneen, avaa taitovalikon ja tallentaa ruutukaappauksen.
## Käyttö: godot --path . debug/shot.tscn -- <tulostiedosto> [valikko|peli]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://shot.png"
	var mode: String = args[1] if args.size() > 1 else "valikko"
	var room: Node = load("res://world/test_room.tscn").instantiate()
	add_child(room)
	await get_tree().create_timer(1.0).timeout
	var run: RunState = GameState.run
	run.add_xp(run.progression.xp_needed() * 3.0)
	run.add_counter("attacks_light", 12.0)
	run.add_counter("sneak_seconds", 10.0)
	if mode == "valikko":
		for c in room.get_children():
			if c is Hud:
				c._set_menu(true)
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
