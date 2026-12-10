extends GutTest
## Skills library filters: four classes, a separate active/passive filter, and "New" for skills never clicked.


func before_each() -> void:
	SkillsView.group = "all"
	SkillsView.kind = "any"


func after_all() -> void:
	SkillsView.group = "all"
	SkillsView.kind = "any"


func _view() -> SkillsView:
	var view := SkillsView.new()
	view.run = RunState.new(DataDB.balance, DataDB.skills)
	for id in ["crush", "shadow_step", "spore_burst"]:
		view.run.skills.grant(id, true)
	autofree(view)
	return view


func test_class_and_type_filters_combine() -> void:
	var view := _view()
	SkillsView.group = "magic"
	assert_true(view._matches("spore_burst"))
	assert_false(view._matches("crush"))
	SkillsView.kind = "passive"
	assert_false(view._matches("spore_burst"), "an active skill is hidden by the passive filter")


func test_new_lists_skills_until_clicked() -> void:
	var view := _view()
	SkillsView.group = "new"
	assert_true(view._matches("crush"))
	view._pick("crush")
	assert_false(view._matches("crush"))
	assert_true(view._matches("shadow_step"))


func test_seen_skills_survive_saving_and_old_saves_show_nothing_new() -> void:
	var run := _view().run
	run.forms = DataDB.forms
	run.skills.seen["crush"] = true
	var data := Save.serialize(run, 1)
	var loaded := RunState.new(DataDB.balance, DataDB.skills)
	loaded.forms = DataDB.forms
	Save.restore(loaded, data)
	assert_eq(loaded.skills.seen.keys(), ["crush"])
	data.erase("seen_skills")
	Save.restore(loaded, data)
	assert_true(loaded.skills.owned.keys().all(func(id: String) -> bool: return loaded.skills.seen.has(id)))
