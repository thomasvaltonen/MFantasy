class_name SafeFile
extends RefCounted
## Crash-safe text files for saves and settings.
##
## A save used to be written straight over the old one. A crash, a power cut or a full disk in the middle of the write left
## a cut-off JSON, the reader treated it as "no save", and the start screen then made a new world in its place: one bad
## write lost the whole world. Now the text goes to `<path>.tmp` first, is read back, and only then replaces the file; the
## previous good copy stays as `<path>.bak`, and the readers here fall back to it when the main file is missing or broken.


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)


## Writes `text` to `path` so that the old file is replaced only by a complete new one. Returns false if nothing was replaced.
static func write_text(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp) != text:   # short write (disk full) or an unreadable file: keep the old save
		DirAccess.remove_absolute(_abs(tmp))
		return false
	var bak := path + ".bak"
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(_abs(bak))
		if DirAccess.rename_absolute(_abs(path), _abs(bak)) != OK:
			DirAccess.remove_absolute(_abs(tmp))
			return false
	if DirAccess.rename_absolute(_abs(tmp), _abs(path)) != OK:
		if FileAccess.file_exists(bak) and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(_abs(bak), _abs(path))   # put the old one back
		return false
	return true


static func write_json(path: String, data: Variant, indent := "") -> bool:
	return write_text(path, JSON.stringify(data, indent))


## The file's text, or the backup's when the file is missing; "" when neither exists.
static func read_text(path: String) -> String:
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_string(path)
	if FileAccess.file_exists(path + ".bak"):
		return FileAccess.get_file_as_string(path + ".bak")
	return ""


## Parses `path` as a JSON object; a missing or broken file falls back to its backup. {} when neither is a valid object.
static func read_json_dict(path: String) -> Dictionary:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary:
			return j.data
	return {}


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


## Removes the file and its backup and any leftover temporary copy.
static func delete(path: String) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(_abs(p))
