extends GutTest
## The open world's people and tasks (data/openworld.json folk and sites, quests.json, dialogue.json):
## every talker can give and take back every task of theirs, and every task can actually be finished.


func before_each() -> void:
	GameState.new_world(5)


func _talkers() -> Array:
	return (DataDB.openworld["folk"] as Array).filter(func(f: Dictionary) -> bool: return f.has("dialogue"))


func _effects(dialogue_id: String) -> Array:
	var out: Array = []
	for node in DataDB.dialogue["dialogues"][dialogue_id]["nodes"].values():
		for c in (node as Dictionary).get("choices", []):
			out.append_array((c as Dictionary).get("do", []))
	return out


func _giver_dialogue(giver: String) -> String:
	for f in _talkers():
		if str(f["name"]) == giver:
			return str(f["dialogue"])
	return ""


func test_each_talker_matches_its_dialogue() -> void:
	assert_gt(_talkers().size(), 8)
	for f in _talkers():
		assert_true(Dialogue.exists(str(f["dialogue"])), str(f["dialogue"]))
		assert_eq(str(DataDB.dialogue["dialogues"][f["dialogue"]]["speaker"]), str(f["name"]))


func test_each_task_is_offered_and_claimed_by_its_giver() -> void:
	var count := 0
	for id in Quests.defs():
		var giver := str(Quests.defs()[id].get("giver", ""))
		var dialogue := _giver_dialogue(giver)
		if dialogue == "":
			continue
		count += 1
		var accept := false
		var claim := false
		for e in _effects(dialogue):
			if str(e.get("quest", "")) == id:
				if str(e.get("action", "accept")) == "claim":
					claim = true
				else:
					accept = true
		assert_true(accept and claim, "%s can be taken and returned at the %s" % [id, giver])
	assert_gt(count, 11)


func test_story_goals_can_be_reached() -> void:
	for id in Quests.defs():
		var q: Dictionary = Quests.defs()[id]
		var dialogue := _giver_dialogue(str(q.get("giver", "")))
		if dialogue == "" or str(q["goal"]["type"]) != "story":
			continue
		var key := str(q["goal"]["story"])
		var steps := (DataDB.openworld["sites"] as Dictionary).values().filter(func(s: Dictionary) -> bool: return str(s.get("story", "")) == key).size()
		for f in _talkers():
			for e in _effects(str(f["dialogue"])):
				if str(e.get("story", "")) == key:
					steps = maxi(steps, int(e.get("set", 1)))
		assert_gte(steps, int(q["goal"].get("value", 1)), "%s: enough ways to mark %s" % [id, key])


func test_kill_goals_have_something_to_hunt() -> void:
	var living := {}
	for e in DataDB.openworld["encounters"].values():
		living[str(e["species"])] = int(living.get(str(e["species"]), 0)) + 1
	for id in Quests.defs():
		var q: Dictionary = Quests.defs()[id]
		if _giver_dialogue(str(q.get("giver", ""))) == "" or str(q["goal"]["type"]) != "kill":
			continue
		assert_gte(int(living.get(str(q["goal"]["species"]), 0)), int(q["goal"].get("count", 1)), "%s has its prey on the open surface" % id)


func test_examining_the_lamps_marks_the_deed_once_each() -> void:
	var marked := 0
	for id in DataDB.openworld["sites"]:
		var site: Dictionary = DataDB.openworld["sites"][id]
		if str(site.get("story", "")) != "mere_lamps":
			continue
		var found := OutdoorDiscovery.new()
		add_child_autofree(found)
		found.configure(id, site, GameState.world)
		found.interact(null)
		found.interact(null)
		marked += 1
		assert_eq(float(GameState.world.flags["story"]["mere_lamps"]), float(marked))
		assert_true(found.has_node("Glow"), "the lamp burns")
	assert_eq(marked, 3)
	assert_eq(Quests.state(GameState.world, GameState.run, "three_lamps"), Quests.READY, "lamps lit before meeting the Tender still count")


func test_every_area_has_a_looping_day_and_night_sound() -> void:
	var ambience := AreaAmbience.new()
	add_child_autofree(ambience)
	for id in DataDB.audio["ambience"]:
		for night in [false, true]:
			ambience.set_area(id, night)
			var stream: AudioStreamWAV = null
			for p: AudioStreamPlayer in ambience.get_children():
				if p.playing and p.stream.resource_path.ends_with("%s_cc0.wav" % ambience.current):
					stream = p.stream
			assert_not_null(stream, "%s %s plays" % [id, "night" if night else "day"])
			if stream != null:
				assert_gt(stream.get_length(), 15.0)
				assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	ambience._process(10.0)
