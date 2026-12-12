extends GutTest
## Dialogue system (core/dialogue.gd, data/dialogue.json): data validity, conditions on choices, effects, and ending.

var _counters: Dictionary = {}


func _ctx() -> Dictionary:
	return {"counters": _counters, "skills": {}, "stats": {}}


func _on_counter(name: String, amount: float) -> void:
	_counters[name] = float(_counters.get(name, 0.0)) + amount


func before_each() -> void:
	_counters = {}
	Events.counter.connect(_on_counter)
	GameState.new_world(5)


func after_each() -> void:
	Events.counter.disconnect(_on_counter)


func test_dialogue_data_is_valid() -> void:
	assert_eq(Dialogue.validate_all(DataDB.dialogue), [], "all gotos, conditions and effects are valid")
	assert_true(Dialogue.exists("ember_scout"))
	assert_false(Dialogue.exists("nobody"))


func test_choices_follow_conditions_and_effects_open_new_choices() -> void:
	var d := Dialogue.new("ember_scout", _ctx)
	assert_false(d.ended)
	assert_eq(d.speaker(), "Ember Scout")
	var first := d.choices()
	assert_eq(first.size(), 2, "before the first answer only 'pit' and 'leave' are offered")
	d.choose(0)   # "I was thrown into the pit..."
	assert_eq(d.node_id, "pit")
	assert_eq(float(_counters.get("talked_scout", 0.0)), 1.0, "the counter effect ran")
	d.choose(1)   # "I will remember that." -> back to start
	assert_eq(d.node_id, "start")
	assert_eq(d.choices().size(), 5, "after talking, the chief, why and need choices unlock")
	assert_gt(float(GameState.world.reputation.get("hearth", 0.0)), 3.0, "reputation effect applied")


func test_choice_without_goto_ends_the_talk() -> void:
	var d := Dialogue.new("ember_scout", _ctx)
	d.choose(1)   # "Nothing. I am leaving."
	assert_true(d.ended)
	assert_eq(d.choices().size(), 0)


func test_once_choice_hides_only_itself() -> void:
	# two `once` choices lead to the same node and a third has no goto: each disappears only after it was picked itself
	var d := Dialogue.new("ember_scout", _ctx)
	d.def = {"nodes": {"start": {"text": "Hm.", "choices": [
		{"text": "A", "goto": "more", "once": true},
		{"text": "B", "goto": "more", "once": true},
		{"text": "C", "once": true}]},
		"more": {"text": "More.", "choices": [{"text": "Back", "goto": "start"}]}}}
	d.node_id = "start"
	d.ended = false
	assert_eq(d.choices().size(), 3)
	d.choose(0)
	d.choose(0)   # back
	var left := d.choices().map(func(c: Dictionary) -> String: return str(c["text"]))
	assert_eq(left, ["B", "C"], "only A is gone after picking A")
	d.choose(1)   # C ends the talk
	assert_true(d.ended)
	d.ended = false
	d.node_id = "start"
	assert_eq(d.choices().map(func(c: Dictionary) -> String: return str(c["text"])), ["B"], "C is gone too, though it had no goto")


func test_unknown_dialogue_is_ended_immediately() -> void:
	var d := Dialogue.new("no_such_talk", _ctx)
	assert_true(d.ended)
	assert_eq(d.text(), "")


func test_trigger_prompt_and_event() -> void:
	var t := DialogueTrigger.new()
	t.dialogue_id = "ember_scout"
	t.speaker = "Ember Scout"
	add_child_autofree(t)
	assert_eq(t.prompt(), "[E] Talk: Ember Scout")
	var got := []
	var cb := func(id: String, who: String) -> void: got.append([id, who])
	Events.dialogue_requested.connect(cb)
	t.interact(null)
	Events.dialogue_requested.disconnect(cb)
	assert_eq(got, [["ember_scout", "Ember Scout"]])
	var none := DialogueTrigger.new()
	none.dialogue_id = "missing"
	add_child_autofree(none)
	assert_eq(none.prompt(), "", "no prompt for a missing dialogue")


func test_panel_sits_at_the_bottom_inside_the_screen_and_choices_work() -> void:
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child_autofree(host)
	var p := DialoguePanel.open(host, "ember_scout")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gte(p.size.x, 600.0, "wide enough to read")
	assert_lte(p.position.y + p.size.y, 1080.0, "inside the screen")
	assert_gt(p.position.y, 300.0, "in the lower part of the screen")
	var buttons := 0
	for c in p._box.get_children():
		if c is Button:
			buttons += 1
	assert_gte(buttons, 2, "the two story choices, plus a task when one is offered")
	p._pick(0)
	assert_eq(p.dialogue.node_id, "pit")
	p.close()
	assert_false(get_tree().paused, "closing resumes the game")


func test_first_exit_beats_are_well_formed() -> void:
	var beats: Array = DataDB.dialogue.get("first_exit", [])
	assert_gt(beats.size(), 1, "there is a first-exit scene")
	for b in beats:
		assert_eq((b as Array).size(), 3, "[delay, text, kind]")
		assert_gt(float(b[0]), 0.0)
		assert_true(str(b[1]).length() > 10)
		assert_true(str(b[2]) in ["info", "milestone", "highlight", "system", "warn"], "known message kind")


func test_flag_condition_and_hood_choice() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	assert_false(Conditions.evaluate({"flag": "hooded", "eq": 1}, run.ctx()), "hood is down at the start")
	run.flags["hooded"] = true
	assert_true(Conditions.evaluate({"flag": "hooded", "eq": 1}, run.ctx()))
	assert_eq(Conditions.validate({"flag": "hooded", "eq": 1}, "t"), [], "flag is a valid condition source")
	var d := Dialogue.new("village_guard", run.ctx)
	var texts: Array = []
	for c in d.choices():
		texts.append(str(c["text"]))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("(Hood up)")), "hood-up choice is offered when hooded")
	assert_false(texts.any(func(t: String) -> bool: return t.begins_with("(Hood down)")), "hood-down choice is hidden when hooded")


func test_alt_text_reacts_to_form_and_hood() -> void:
	var stats := {"tier": 0.0}
	var flags := {"hooded": true}
	var ctx := func() -> Dictionary: return {"counters": {}, "skills": {}, "stats": stats, "flags": flags, "quests": {}, "rank": 0}
	var d := Dialogue.new("village_hunter", ctx)
	var plain: String = d.text()
	assert_eq(plain, str(DataDB.dialogue["dialogues"]["village_hunter"]["nodes"]["start"]["text"]), "no reaction: the node's own text")
	flags["hooded"] = false
	assert_ne(d.text(), plain, "a bare face changes the greeting")
	var bare: String = d.text()
	stats["tier"] = 2.0
	assert_ne(d.text(), bare, "a grown form is noticed before the face (first matching alt wins)")
	var e := Dialogue.new("ember_scout", ctx)
	assert_ne(e.text(), str(DataDB.dialogue["dialogues"]["ember_scout"]["nodes"]["start"]["text"]), "the camp notices the change too")


func test_dialogue_holds_controls_without_pausing_and_closes_when_hit() -> void:
	GameState.new_run(1)
	var player := Player.new()
	add_child_autofree(player)
	var layer := Control.new()
	add_child_autofree(layer)
	await wait_physics_frames(3)

	var panel := DialoguePanel.open(layer, "ember_scout")
	assert_false(get_tree().paused, "the world keeps running")
	Input.action_press("attack_light")
	await wait_physics_frames(3)
	assert_eq(player.state, Player.State.MOVE, "a click on an answer does not swing")
	Input.action_release("attack_light")

	Events.took_damage.emit("physical", 1.0)
	assert_true(panel.is_queued_for_deletion(), "being hit closes the window")
	await wait_physics_frames(5)
	Input.action_press("attack_light")
	await wait_physics_frames(2)
	assert_eq(player.state, Player.State.ATTACK, "controls return after closing")
	Input.action_release("attack_light")
