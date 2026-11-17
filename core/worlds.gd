class_name Worlds
extends RefCounted
## Useita tallennettuja maailmoja: jokaisella oma kansio user://worlds/<id>/ (world.json, save.json, meta.json).
## Valittu maailma ohjaa WorldStaten, Saven ja Metan polut (path_override), joten muu koodi ei tiedä maailmoista.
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


## Kaikki tallennetut maailmat: {id, name, generation, last_played}, viimeksi pelattu ensin.
static func list() -> Array[Dictionary]:
	migrate_legacy()
	var out: Array[Dictionary] = []
	for id in ids():
		var f := FileAccess.open(dir_of(id) + "world.json", FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			out.append({"id": id, "name": str(parsed.get("name", "")) if str(parsed.get("name", "")) != "" else "Tallennettu maailma", "generation": int(parsed.get("generation", 1)), "last_played": int(parsed.get("last_played", 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["last_played"]) > int(b["last_played"]))
	return out


## Valitsee maailman: WorldStaten, Saven ja Metan tiedostot osoittavat sen kansioon.
static func select(id: String) -> void:
	if _base.is_empty():
		_base = [WorldState.path_override, Save.path_override, Meta.path_override]
	current_id = id
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_of(id)))
	WorldState.path_override = dir_of(id) + "world.json"
	Save.path_override = dir_of(id) + "save.json"
	Meta.path_override = dir_of(id) + "meta.json"
	Meta.reset_cache()


## Luo uuden maailman (tyhjä kansio) ja valitsee sen. Nimi on "Maailma N", ellei toisin anneta.
static func create(world_name: String = "") -> String:
	migrate_legacy()
	var id := "w%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 1000]
	pending_name = world_name if world_name != "" else "Maailma %d" % (ids().size() + 1)
	select(id)
	return id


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
		Meta.path_override = _base[2]
	Meta.reset_cache()


## Vanha yhden maailman tallennus (user://world.json ym.) siirretään ensimmäiseksi maailmaksi.
static func migrate_legacy() -> void:
	if not FileAccess.file_exists("user://world.json") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ROOT + "legacy")):
		return
	var dst := ProjectSettings.globalize_path(dir_of("legacy"))
	DirAccess.make_dir_recursive_absolute(dst)
	for f in LEGACY:
		if FileAccess.file_exists("user://" + f):
			DirAccess.rename_absolute(ProjectSettings.globalize_path("user://" + f), dst + f)
