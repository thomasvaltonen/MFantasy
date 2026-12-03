extends GutTest
## Oma yhteisö: tila, valta ja sen portaat, ehtolähde ja dialogivaikutukset (core/community.gd, data/community.json).


func before_each() -> void:
	GameState.saving_enabled = false
	GameState.new_world(21)


func after_each() -> void:
	GameState.saving_enabled = true


func _site() -> String:
	return str((DataDB.community["sites"] as Dictionary).keys()[0]) if not (DataDB.community["sites"] as Dictionary).is_empty() else ""


func test_influence_climbs_the_ranks_and_shows_in_conditions() -> void:
	var w := GameState.world
	assert_eq(Community.rank(w), 0)
	Community.add_influence(w, 4.0)
	assert_eq(Community.rank(w), 2)
	assert_true(Conditions.evaluate({"community": "rank", "gte": 2}, GameState.run.ctx()))
	assert_false(Conditions.evaluate({"community": "founded", "eq": 1}, GameState.run.ctx()))


func test_found_invite_and_decide_through_dialogue_effects() -> void:
	var site := _site()
	if site == "":
		pass_test("no sites yet")
		return
	var w := GameState.world
	var d := Dialogue.new(str(DataDB.dialogue["dialogues"].keys()[0]))
	d.apply_effect({"community": "found", "site": site})
	assert_true(Community.founded(w))
	assert_false(Community.found(w, site), "vain kerran")
	var rid := str((DataDB.community["residents"] as Dictionary).keys()[0])
	d.apply_effect({"community": "invite", "resident": rid})
	assert_true(Community.has_resident(w, rid))
	assert_gte(int(Community.state(w)["stage"]), 1)
	assert_ne(str(Community.state(w)["path"]), "")
	d.apply_effect({"community": "decide", "decision": "x", "option": 2})
	d.apply_effect({"community": "decide", "decision": "x", "option": 3})
	assert_eq(Community.decision(w, "x"), 2, "päätös on pysyvä")
	assert_true(Conditions.evaluate({"community": "decision:x", "eq": 2}, GameState.run.ctx()))


func test_unknown_action_is_a_data_error() -> void:
	var errs := Dialogue._check_effect({"community": "nonsense"}, "t")
	assert_eq(errs.size(), 1)
