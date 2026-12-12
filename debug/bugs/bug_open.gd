extends Node
## Avaa F8-bugiraportin sijainnin pelissä: lataa maailman siemenestä, siirtää pelaajan raportin paikkaan ja kameran samaan suuntaan.
## Käyttö: godot --path . debug/bugs/bug_open.tscn -- [raporttikansio]   (oletus: uusin user://bugreports/-raportti)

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
	var early := get_tree().get_first_node_in_group("player") as Player
	if args.size() > 1 and early != null:
		early.immortal = true   # kuvatarkistus: uusi hahmo herää altaassa ja ehti hukkua alueen rakentumisen aikana
	if args.size() > 1:   # kuvatarkistus: odota, että alue on rakennettu (luola, propit, viholliset), ennen kuin kuva otetaan
		var reg: Variant = w.get("region")
		var done := [false]
		if reg != null:
			(reg as Region).build_finished.connect(func() -> void: done[0] = true)
		var guard := 0
		while not done[0] and guard < 6000:
			guard += 1
			await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var pos: Array = r["player_pos"]
		p.global_position = Vector3(pos[0], pos[1], pos[2])
		p._yaw = float(r["player_yaw"])
		p._pitch = float(r["player_pitch"])
	print("Avattu raportti %s: alue %s, siemen %s, sijainti %s" % [dir, r["region"], r["seed"], str(r["player_pos"])])
	print("Teksti: %s" % str(r.get("note", "")))
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	var l := Label.new()
	l.text = "Raportti: %s" % (str(r.get("note", "")) if str(r.get("note", "")) != "" else "(ei tekstiä)")
	l.position = Vector2(24, 60)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	layer.add_child(l)
	# valinnainen toinen argumentti: tallenna kuva tähän polkuun ja lopeta (agentin kuvatarkistus)
	if args.size() > 1:
		for _i in 30:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str(args[1]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png(args[1])
		get_tree().quit()
