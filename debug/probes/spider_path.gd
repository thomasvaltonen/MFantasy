extends Node
## Kehittäjätyökalu: navigointireitti vihollisesta pelaajaan raportin paikassa (jumittuuko kalteva taso?). Käyttö: godot --headless --path . debug/probes/spider_path.tscn -- <raporttikansio>

func _ready() -> void:
	var r := BugReport.read(OS.get_cmdline_user_args()[0])
	GameState.new_world(int(r["seed"]))
	GameState.world.current_region = str(r["region"])
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 8:
		await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("player") as Player
	var pos: Array = r["player_pos"]
	p.global_position = Vector3(pos[0], pos[1], pos[2])
	for _i in 4:
		await get_tree().physics_frame
	var map := p.get_world_3d().navigation_map
	print("pelaaja ", p.global_position, " lähin navpiste ", NavigationServer3D.map_get_closest_point(map, p.global_position))
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en.dormant or en.global_position.distance_to(p.global_position) > 40.0:
			continue
		var path := NavigationServer3D.map_get_path(map, en.global_position, p.global_position, true)
		var maxslope := 0.0
		for i in range(1, path.size()):
			var d := path[i] - path[i - 1]
			var h := Vector2(d.x, d.z).length()
			if h > 0.01:
				maxslope = maxf(maxslope, rad_to_deg(atan2(absf(d.y), h)))
		var endd: float = path[path.size() - 1].distance_to(p.global_position) if path.size() > 0 else -1.0
		print("%s %s nav-askelia %d, loppu %.1f m pelaajasta, jyrkin segmentin kulma %.0f°" % [en.monster_id, en.global_position, path.size(), endd, maxslope])
	get_tree().quit()
