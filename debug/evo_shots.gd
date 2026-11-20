extends Node
## Evoluution vaiheiden kuvat pelaajan kuvakulmasta (IKKUNALLINEN): debug/evo_shots/*.png. Käyttö: godot --path . debug/evo_shots.tscn
var _w: World
var _p: Player


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://debug/evo_shots/%s.png" % name)
	print("KUVA ", name)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _ready() -> void:
	GameState.new_world(321)
	GameState.autosave_enabled = false
	GameState.warm_neighbors = false
	_w = load("res://world/world.tscn").instantiate()
	add_child(_w)
	for _i in 30:
		await get_tree().physics_frame
	_p = _w.player
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	var run: RunState = GameState.run
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	await _wait(1.5)
	await _shot("0_ennen")
	print("alkaa: ", _p.start_evolution("goblin_brute"))
	await _wait(0.7)
	await _shot("1_kaatuu")
	await _wait(1.3)
	await _shot("2_pimea")
	await _wait(1.6)
	await _shot("3_kotelo")
	_p._evo_t = 0.05
	await _wait(1.2)
	await _shot("4_kaivautuu_alku")
	await _wait(1.3)
	await _shot("5_kaivautuu_puolivali")
	await _wait(2.2)
	await _shot("6_valmis")
	print("vaihe ", _p.evo_phase, " muoto ", run.form_id)
	# keskeytys
	run.form_id = run.form_id
	get_tree().quit()
