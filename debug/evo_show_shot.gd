extends Node
## Kehittäjätyökalu: kuvat evoluution valoesityksen vaiheista. Käyttö: godot --path . debug/evo_show_shot.tscn -- <kansio> [lähtömuoto] [kohdemuoto]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var from: String = a[1] if a.size() > 1 else "goblin_baby"
	var to: String = a[2] if a.size() > 2 else "goblin_weak"
	GameState.dry_start = true
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	GameState.new_world(7)
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var p: Player = null
	var guard := 0
	while guard < 6000:   # alue rakentuu usean kuvan aikana
		guard += 1
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group("player") as Player
		if p != null and p.is_on_floor():
			break
	await get_tree().create_timer(3.0).timeout
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).queue_free()
	p.run.form_id = from
	p.run.progression.level = int(p.run.forms[from]["level_cap"])
	p._apply_form()
	await get_tree().create_timer(2.0).timeout
	if not p.start_evolution(to):
		printerr("evoluutio ei alkanut, on_floor=", p.is_on_floor())
		get_tree().quit(1)
		return
	var times := [0.3, 2.0, 3.8, 5.3, 5.75, 6.3, 7.2, 8.8, 10.5]
	var t := 0.0
	var n := 0
	while n < times.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= float(times[n]):
			get_viewport().get_texture().get_image().save_png("%s/evo_%d.png" % [a[0], n])
			print("kuva ", n, " t=", snappedf(t, 0.1), " vaihe=", p.evo_phase)
			n += 1
	var h := func() -> float:
		var top := -INF
		var low := INF
		for mi in p._model.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).is_visible_in_tree():
				var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
				top = maxf(top, bb.end.y)
				low = minf(low, bb.position.y)
		return top - low
	await get_tree().create_timer(1.0).timeout
	var after: float = h.call()
	p.run.form_id = from
	p._apply_form()
	await get_tree().create_timer(1.0).timeout
	print("kuva korkeus lähtömuoto=", snappedf(h.call(), 0.01), " kohdemuoto=", snappedf(after, 0.01))
	get_tree().quit()
