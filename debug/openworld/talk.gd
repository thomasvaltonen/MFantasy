extends Node
## Stand next to every talker and every site of the open world and check that E reaches it.
## godot --headless --path . debug/openworld/talk.tscn -- --no-enemies


func _out_png() -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/openworld"))
	return "res://debug/output/openworld/dialogue.png"


func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	GameState.world.play_seconds = 4.0 * float(DataDB.ecology["clock"]["seconds_per_hour"])
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var data: Dictionary = DataDB.openworld
	var targets: Array = []
	for f in data["folk"]:
		if f.has("dialogue"):
			targets.append([str(f["name"]), OpenLayout._v2(f["position"]), "[E] Talk: %s" % f["name"]])
	for id in data["sites"]:
		targets.append([id, OpenLayout._v2(data["sites"][id]["position"]), "[E] Examine: %s" % data["sites"][id]["label"]])
	if "shot" in OS.get_cmdline_user_args():   # windowed: one picture of the longest dialogue window
		var f: Vector2 = targets[0][1]
		var q := f + Vector2(1.6, 1.2)
		w.player.global_position = w.region.floor_at(q.x, q.y) + Vector3(0, 0.3, 0)
		for _i in 500:
			await get_tree().process_frame
		w.hud._on_dialogue_requested("ow_captain", "Gate Captain")
		for _i in 120:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out_png())
		get_tree().quit()
		return
	var bad := 0
	for t in targets:
		var at: Vector2 = t[1]
		var ways := 0
		var watch: VillageWatch = w.region.get_node("VillageWatch")
		for n in get_tree().get_nodes_in_group("enemies"):   # nothing still chasing from the last stop
			n.queue_free()
		await get_tree().physics_frame
		watch._end_alarm()
		var raised := false
		for k in 8:
			var p := at + Vector2.from_angle(TAU * k / 8.0) * 2.0
			w.player.global_position = w.region.floor_at(p.x, p.y) + Vector3(0, 0.3, 0)
			w.player.velocity = Vector3.ZERO
			for _i in (300 if k == 0 else 14):   # long enough for a watcher to recognise a bare head
				await get_tree().physics_frame
			var near: Node3D = w.player._nearest_interactable(3.0)
			var moved := Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(p)
			if near != null and near.prompt() == t[2] and moved < 1.0:
				ways += 1
				if ways == 1 and (t[2] as String).begins_with("[E] Talk"):
					near.interact(w.player)
					await get_tree().process_frame
					var panel: Node = w.hud._dialogue
					if panel == null or not is_instance_valid(panel):
						print("TALK no window for ", t[0])
						bad += 1
					else:
						panel.free()
		if watch.alarmed:
			raised = true
			print("TALK alarm at ", t[0])
		if ways < 3:
			bad += 1
		print("TALK %s %s ways %d/8" % ["ok " if ways >= 3 else "BAD", t[0], ways])
	print("TALK TOTAL bad %d of %d" % [bad, targets.size()])
	get_tree().quit()
