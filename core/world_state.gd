class_name WorldState
extends RefCounted
## Pysyvän maailman tila: yksi serialisoitava rakenne. Alueiden populaatiot, esineet, arkut ja muutokset säilyvät kuolemien yli.
## Ei solmuriippuvuuksia. Tiedosto: user://world.json (autosave).

const PATH := "user://world.json"
const VERSION := 1

var world_seed := 0
var current_region := ""
var regions: Dictionary = {}   # id -> {visited, generated, enemies, items, chests, guardian_alive, changes}
var flags: Dictionary = {}
var play_seconds := 0.0
var game_hours := 0.0          # pelikello tunteina (ekosysteemin aika)
var generation := 1            # kuinka mones goblin tässä maailmassa
var reputation: Dictionary = {}   # ryhmittymä -> maine (-100..100)
var traces: Array = []         # edellisten hahmojen jäljet: {region, pos, form, generation}
var next_id := 1
var name := ""                  # maailman nimi (maailmalista)
var last_played := 0            # viimeksi pelattu (unix-aika)


static func create(p_seed: int, start_region: String) -> WorldState:
	var w := WorldState.new()
	w.world_seed = p_seed
	w.current_region = start_region
	return w


func new_id() -> int:
	next_id += 1
	return next_id


func region(id: String) -> Dictionary:
	if not regions.has(id):
		regions[id] = {"visited": false, "generated": false, "nests": [], "last_sim": 0.0, "items": [], "chests": [], "guardian_alive": true, "changes": {}}
	return regions[id]


func nest(region_id: String, nest_id: String) -> Dictionary:
	for n in region(region_id)["nests"]:
		if str(n["id"]) == nest_id:
			return n
	return {}


## Pesän asukas kuoli: populaatio pienenee.
func nest_member_died(region_id: String, nest_id: String) -> void:
	var n := nest(region_id, nest_id)
	if not n.is_empty():
		n["pop"] = maxf(0.0, float(n["pop"]) - 1.0)


func item_moved(region_id: String, item_id: int, pos: Vector3) -> void:
	for it in region(region_id)["items"]:
		if int(it["id"]) == item_id:
			it["pos"] = [pos.x, pos.y, pos.z]
			return


func item_taken(region_id: String, item_id: int) -> void:
	var r := region(region_id)
	for it in r["items"]:
		if int(it["id"]) == item_id:
			(r["items"] as Array).erase(it)
			return


## Lisää aarresäiliön (arkku tai aarre) alueen tilaan. Palauttaa sen id:n.
func add_container(region_id: String, pos: Vector3, contents: Array, kind: String, label: String, yaw: float = 0.0) -> int:
	var id := new_id()
	(region(region_id)["chests"] as Array).append({"id": id, "pos": [pos.x, pos.y, pos.z], "yaw": yaw, "opened": false, "kind": kind, "label": label, "contents": contents})
	return id


func chest_opened(region_id: String, chest_id: int) -> void:
	for c in region(region_id)["chests"]:
		if int(c["id"]) == chest_id:
			c["opened"] = true


func add_trace(region_id: String, pos: Vector3, form: String) -> void:
	traces.append({"region": region_id, "pos": [pos.x, pos.y, pos.z], "form": form, "generation": generation, "looted": false})


func serialize() -> Dictionary:
	return {
		"version": VERSION, "seed": world_seed, "current_region": current_region, "regions": regions,
		"flags": flags, "reputation": reputation, "play_seconds": play_seconds, "game_hours": game_hours, "generation": generation, "traces": traces, "next_id": next_id,
		"name": name, "last_played": last_played,
	}


static func from_dict(d: Dictionary) -> WorldState:
	var w := WorldState.new()
	w.world_seed = int(d.get("seed", 0))
	w.current_region = str(d.get("current_region", ""))
	w.regions = d.get("regions", {})
	w.flags = d.get("flags", {})
	w.reputation = d.get("reputation", {})
	w.play_seconds = float(d.get("play_seconds", 0.0))
	w.game_hours = float(d.get("game_hours", 0.0))
	w.generation = int(d.get("generation", 1))
	w.traces = d.get("traces", [])
	w.next_id = int(d.get("next_id", 1))
	w.name = str(d.get("name", ""))
	w.last_played = int(d.get("last_played", 0))
	w._normalize_ids()
	return w


# --- Levy ----------------------------------------------------------------------------

static var path_override := ""


static func _path() -> String:
	return path_override if path_override != "" else PATH


static func exists() -> bool:
	return FileAccess.file_exists(_path())


func write() -> bool:
	last_played = int(Time.get_unix_time_from_system())
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(serialize()))
	return true


## Palauttaa null, jos tiedostoa ei ole tai se on rikki.
static func read() -> WorldState:
	if not FileAccess.file_exists(_path()):
		return null
	var f := FileAccess.open(_path(), FileAccess.READ)
	var j := JSON.new()
	if j.parse(f.get_as_text()) != OK or not (j.data is Dictionary) or int((j.data as Dictionary).get("version", 0)) != VERSION:
		return null
	return from_dict(j.data)


static func delete() -> void:
	if FileAccess.file_exists(_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path()))


## JSON lukee kokonaisluvut liukuluvuiksi: palautetaan id:t kokonaisluvuiksi.
func _normalize_ids() -> void:
	for rid in regions:
		var r: Dictionary = regions[rid]
		for key in ["items", "chests"]:
			for e in r.get(key, []):
				e["id"] = int(e["id"])
		for n in r.get("nests", []):
			n["guards"] = int(n["guards"])
