class_name PlaytestLog
extends RefCounted
## Kirjaa kierrokset tiedostoon user://playtest-log.json.

const PATH := "user://playtest-log.json"


static func record(entry: Dictionary) -> void:
	var entries: Array = []
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Array:
			entries = parsed
	entries.append(entry)
	var out := FileAccess.open(PATH, FileAccess.WRITE)
	out.store_string(JSON.stringify(entries, "  "))
