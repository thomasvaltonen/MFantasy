extends GutTest
## F8-raportin tilamerkintä (CLAUDE.md, Bugiraportit).


func test_mark_sets_status_and_summary_and_list_shows_them() -> void:
	var tmp := "user://test_bugmark"
	BugReport.dir_override = tmp
	var dir := BugReport.capture(get_tree(), "merkintä")
	assert_ne(dir, "")
	assert_eq(str(BugReport.list()[0]["status"]), "Avoin", "oletus on avoin")
	assert_true(BugReport.mark(dir, "Korjattu, tarkistamatta pelissä", "Lyhyt tiivistelmä."))
	assert_false(BugReport.mark(dir, "tuntematon tila"))
	var it: Dictionary = BugReport.list()[0]
	assert_eq(str(it["status"]), "Korjattu, tarkistamatta pelissä")
	assert_eq(str(it["summary"]), "Lyhyt tiivistelmä.")
	DirAccess.remove_absolute(dir + "/report.json")
	DirAccess.remove_absolute(dir)
	BugReport.dir_override = ""
