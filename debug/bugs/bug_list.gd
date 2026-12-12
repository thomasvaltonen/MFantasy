extends Node
## Listaa kaikki F8-bugiraportit (aika, alue, teksti, kansio), jotta ne voi käydä läpi kerralla.
## Käyttö: godot --headless --path . debug/bugs/bug_list.tscn

func _ready() -> void:
	var items := BugReport.list()
	print("=== BUGIRAPORTIT (%d) kansiossa %s ===" % [items.size(), ProjectSettings.globalize_path(BugReport.base_dir())])
	for it in items:
		print("%s | %s | [%s] | %s | %s%s" % [it["time"], it["region"], it["status"], it["note"] if it["note"] != "" else "(ei tekstiä)", it["dir"].get_file(), ("  => " + it["summary"]) if it["summary"] != "" else ""])
	get_tree().quit()
