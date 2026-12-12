extends Node
## Kehittäjäkäynnistin: avaa pelin (aloitusalue) niin, että pelaaja seisoo annetun lajin yksilön edessä (8 m päässä, katse yksilöön), tallennus pois.
## Käyttö: tools\godot.cmd --path . debug/play/play_at_species.tscn -- <lajin tunnus>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var sp: String = a[0] if a.size() > 0 else "skirmisher"
	GameState.new_world(194454)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var target: Node3D = null
	var waited := 0
	while target == null and waited < 6000:
		await get_tree().physics_frame
		waited += 1
		for e in get_tree().get_nodes_in_group("enemies"):
			if str(e.get("monster_id")) == sp and not bool(e.get("is_dead")):
				target = e
				break
	if target == null:
		push_error("lajia ei löytynyt: " + sp)
		return
	for _i in 30:
		await get_tree().physics_frame
	var reg: Region = null
	for n in w.get_children():
		if n is Region:
			reg = n
	var p := get_tree().get_first_node_in_group("player") as Player
	var tp := target.global_position
	for k in 16:
		var ang := TAU * float(k) / 16.0
		var q := Vector2(tp.x + cos(ang) * 8.0, tp.z + sin(ang) * 8.0)
		var f: Vector3 = reg.floor_at(q.x, q.y)
		if f.y != -INF and absf(f.y - tp.y) < 1.2:
			p.global_position = f + Vector3(0, 0.6, 0)
			p._yaw = atan2(tp.x - q.x, tp.z - q.y) + PI
			if a.size() > 1:   # toinen parametri: kuvatiedosto (otetaan kuva ja suljetaan)
				for _i in 90:
					await get_tree().physics_frame
				p.global_position = f + Vector3(0, 0.6, 0)
				for _i in 20:
					await get_tree().process_frame
				DirAccess.make_dir_recursive_absolute(str(a[1]).get_base_dir())   # output folders under debug/output are created on demand
				get_viewport().get_texture().get_image().save_png(a[1])
				get_tree().quit()
			return
	push_error("sopivaa paikkaa ei löytynyt")
