class_name Worlds
extends RefCounted
## Useita tallennettuja maailmoja: jokaisella oma kansio user://worlds/<id>/ (world.json, save.json, meta.json).
## Valittu maailma ohjaa WorldStaten ja Saven polut (path_override), joten muu koodi ei tiedä maailmoista.
## Sukupolvi-kuolema on maailmakohtainen: maailman tallennusta ei voi palauttaa kuoleman kumoamiseksi.

const ROOT := "user://worlds/"
const LEGACY := ["world.json", "save.json", "meta.json"]

static var current_id := ""
static var pending_name := ""
static var _base: Array = []   # polkujen oletukset ennen ensimmäistä valintaa (testit asettavat omansa)


static func dir_of(id: String) -> String:
	return ROOT + id + "/"


static func ids() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(ROOT)
	if d == null:
		return out
	for n in d.get_directories():
		if FileAccess.file_exists(dir_of(n) + "world.json"):
			out.append(n)
	return out


## Kaikki tallennetut maailmat: {id, name, last_played}, viimeksi pelattu ensin.
static func list() -> Array[Dictionary]:
	migrate_legacy()
	var out: Array[Dictionary] = []
	for id in ids():
		var f := FileAccess.open(dir_of(id) + "world.json", FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			out.append({"id": id, "name": _display_name(str(parsed.get("name", ""))), "last_played": int(parsed.get("last_played", 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["last_played"]) > int(b["last_played"]))
	return out


## Näytettävä nimi: aiemmat oletusnimet ("Maailma N") näytetään englanniksi; pelaajan omat nimet sellaisinaan.
static func _display_name(stored: String) -> String:
	if stored == "":
		return "Saved world"
	if stored.begins_with("Maailma ") and stored.trim_prefix("Maailma ").is_valid_int():
		return "World " + stored.trim_prefix("Maailma ")
	return stored


## Valitsee maailman: WorldStaten ja Saven tiedostot osoittavat sen kansioon.
static func select(id: String) -> void:
	if _base.is_empty():
		_base = [WorldState.path_override, Save.path_override]
	current_id = id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_of(id)))
	WorldState.path_override = dir_of(id) + "world.json"
	Save.path_override = dir_of(id) + "save.json"


## Luo uuden maailman (tyhjä kansio) ja valitsee sen. Nimi on "World N", ellei toisin anneta.
static func create(world_name: String = "") -> String:
	migrate_legacy()
	var id := "w%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 1000]
	pending_name = world_name if world_name != "" else "World %d" % (ids().size() + 1)
	select(id)
	return id


## Nimeää tallennetun maailman uudelleen (world.json:n nimikenttä); tyhjä nimi hylätään. Palauttaa true, jos nimi tallentui.
static func rename(id: String, new_name: String) -> bool:
	new_name = new_name.strip_edges().left(40)
	var path := dir_of(id) + "world.json"
	if new_name == "" or not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return false
	parsed["name"] = new_name
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(parsed))
	f.close()
	return true


static func delete(id: String) -> void:
	var path := ProjectSettings.globalize_path(dir_of(id))
	var d := DirAccess.open(dir_of(id))
	if d != null:
		for f in d.get_files():
			DirAccess.remove_absolute(path + f)
	DirAccess.remove_absolute(path)
	if current_id == id:
		clear_selection()


static func clear_selection() -> void:
	current_id = ""
	if not _base.is_empty():
		WorldState.path_override = _base[0]
		Save.path_override = _base[1]


## Vanha yhden maailman tallennus (user://world.json ym.) siirretään ensimmäiseksi maailmaksi.
static func migrate_legacy() -> void:
	if not FileAccess.file_exists("user://world.json") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ROOT + "legacy")):
		return
	var dst := ProjectSettings.globalize_path(dir_of("legacy"))
	DirAccess.make_dir_recursive_absolute(dst)
	for f in LEGACY:
		if FileAccess.file_exists("user://" + f):
			DirAccess.rename_absolute(ProjectSettings.globalize_path("user://" + f), dst + f)
