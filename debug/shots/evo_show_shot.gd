extends Node
## Kehittäjätyökalu: kuvat evoluution valoesityksen vaiheista. Käyttö: godot --path . debug/shots/evo_show_shot.tscn -- <kansio> [lähtömuoto] [kohdemuoto]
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
	p.run.progression.cap_override = int(p.run.forms[from]["level_cap"])
	p.run.progression.level = p.run.progression.cap_override
	p._apply_form()
	p.run.forms[to]["conditions"] = {}   # kuvaus ei vaadi ehtojen täyttämistä
	p.run.forms[to]["from"] = [from]
	await get_tree().create_timer(2.0).timeout
	if not p.start_evolution(to):
		printerr("evoluutio ei alkanut, on_floor=", p.is_on_floor())
		get_tree().quit(1)
		return
	var times := [0.3, 2.0, 3.8, 5.3, 5.75, 6.3, 7.2, 8.8, 10.5, 14.0]
	var t := 0.0
	var n := 0
	while n < times.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= float(times[n]):
			DirAccess.make_dir_recursive_absolute(str("%s/evo_%d.png" % [a[0], n]).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png("%s/evo_%d.png" % [a[0], n])
			print("kuva ", n, " t=", snappedf(t, 0.1), " vaihe=", p.evo_phase, " muoto=", p.run.form_id)
			n += 1
	get_tree().quit()
