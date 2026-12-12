extends Node
## Merkitsee F8-raportin tilan. Käyttö: godot --headless --path . debug/bugs/bug_mark.tscn -- <kansionimi> <tila: avoin|tarkistettu|tarkistamatta|odottaa> "<tiivistelmä>"
## Useita kerralla: kansionimet pilkulla erotettuna (2026-11-19_17-01-16,2026-11-19_17-02-50).

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var status: String = {"avoin": "Avoin", "tarkistettu": "Korjattu, tarkistettu", "tarkistamatta": "Korjattu, tarkistamatta pelissä", "odottaa": "Odottaa vahvistusta"}.get(a[1] if a.size() > 1 else "", "") as String
	for d in (a[0] if a.size() > 0 else "").split(","):
		var ok: bool = status != "" and BugReport.mark("%s/%s" % [BugReport.base_dir(), d], status, a[2] if a.size() > 2 else "")
		print("%s: %s" % [d, "merkitty" if ok else "EPÄONNISTUI"])
	get_tree().quit()
