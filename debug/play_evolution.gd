extends Node
## Kehittäjäkäynnistin: näyttää vauvan kasvun valoesityksen uudestaan ja uudestaan. Ei tallenna mitään. Sulje ikkuna lopettaaksesi.
func _ready() -> void:
	GameState.dry_start = true
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	GameState.new_world(7)
	add_child(load("res://world/world.tscn").instantiate())
	var p: Player = null
	while p == null or not p.is_on_floor():
		await get_tree().process_frame
		p = get_tree().get_first_node_in_group("player") as Player
	while is_inside_tree():
		for x in get_tree().get_nodes_in_group("enemies"):
			(x as Enemy).queue_free()
		p.run.form_id = "goblin_baby"
		p.run.progression.cap_override = int(p.run.forms["goblin_baby"]["level_cap"])
		p.run.progression.level = p.run.progression.cap_override
		p._apply_form()
		await get_tree().create_timer(3.0).timeout
		p.start_evolution("goblin_weak")
		while p.evolving != "":
			await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
