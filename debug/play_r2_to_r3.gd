extends Node
## Kehittäjäkäynnistin: ajaa r2 -> r3 -alue siirtymän kuin pelaajan E-painallus.
func _ready() -> void:
	Intro.prologue_enabled = false
	Instinct.enabled = false
	RunState.start_form = "goblin_weak"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.world.current_region = "r2"
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	var guard := 0
	while (w.region == null or w.player == null) and guard < 8000:
		guard += 1
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var target: Transition = null
	for node in get_tree().get_nodes_in_group("transitions"):
		var tr := node as Transition
		if tr != null and str(tr.def.get("id", "")) == "to_r3":
			target = tr
			break
	if target == null:
		push_error("r2 -> r3 -siirtymää ei löytynyt")
		return
	w._on_transition(target)
