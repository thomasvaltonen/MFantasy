extends SceneTree
func _init() -> void:
	await process_frame
	var gs = root.get_node("/root/GameState")
	gs.new_world(3)
	var run = gs.run
	var t0 := Time.get_ticks_usec()
	for i in 200:
		run.ctx()
	print("ctx x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	t0 = Time.get_ticks_usec()
	for i in 200:
		run.add_counter("dark_seconds", 1.0)
	print("add_counter x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	t0 = Time.get_ticks_usec()
	for i in 200:
		run.available_forms()
	print("available_forms x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	var w = gs.world
	t0 = Time.get_ticks_usec()
	for i in 200:
		Quests.states(w, run)
	print("quests x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	t0 = Time.get_ticks_usec()
	for i in 200:
		Community.ctx(w)
	print("community x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	t0 = Time.get_ticks_usec()
	for i in 200:
		Quests.supplies_ready(w, "ember"); Quests.supplies_ready(w, "rite"); Quests.rank(w)
	print("supplies+rank x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	gs.world = null
	t0 = Time.get_ticks_usec()
	for i in 200:
		run.ctx()
	print("ctx noworld x200: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
	quit()
