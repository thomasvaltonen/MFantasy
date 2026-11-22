class_name LootChest
extends Node3D
## Aarrearkku tai aarre (pesän/vartijan palkinto). E avaa oman ruutunsa, jossa sisältö on listana. Sisältö säilyy WorldStatessa,
## joten jäljelle jätetyn voi hakea myöhemmin. Ensimmäinen avaus antaa kokemusta ja taitopisteen.

var world_id := -1
var region_id := ""
var kind := "chest"      # chest | cache
var label := "Arkku"
var opened := false
var reach := 2.6
const inspect_kind := "chest"


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")


func _state() -> Dictionary:
	if GameState.world == null:
		return {}
	for c in GameState.world.region(region_id)["chests"]:
		if int(c["id"]) == world_id:
			return c
	return {}


func contents() -> Array:
	var st := _state()
	return st.get("contents", []) if not st.is_empty() else _local_contents


var _local_contents: Array = []   # vain testeille/ilman maailmaa


func show_opened() -> void:
	opened = true
	for c in get_children():
		if c is Node3D and not (c is StaticBody3D) and c.has_meta("closed_model"):
			c.queue_free()
	if kind == "chest":
		var o := PropKit.make("chest_open", RandomNumberGenerator.new(), 0.95, "width")
		o.set_meta("opened_model", true)
		add_child(o)


## Lukitus (arkun tilan `lock`, ehtokieli): lukittu arkku ei aukea ennen kuin ehto täyttyy; jo avattua ei lukita.
func is_locked() -> bool:
	if opened:
		return false
	var lock: Dictionary = _state().get("lock", {})
	if lock.is_empty():
		return false
	return GameState.run == null or not Conditions.evaluate(lock, GameState.run.ctx())


func prompt() -> String:
	var n := contents().size()
	if not opened:
		if is_locked():
			return "Lukittu: %s" % label
		return "[E] Avaa: %s" % label
	if n > 0:
		return "[E] Tutki: %s (%d)" % [label, n]
	return ""


func interact(_player: Node) -> void:
	if is_locked():
		Events.message.emit("[Arkku on lukossa. Se ei aukea vielä sinulta.]", "warn")
		Sfx.play("ui_error", 0.1)
		return
	if not opened:
		var cfg: Dictionary = DataDB.balance["world"]["props"]["chest"]
		show_opened()
		var st := _state()
		if not st.is_empty():
			st["opened"] = true
		if GameState.run != null and kind == "chest":
			GameState.run.add_xp(float(cfg.get("xp", 0)))
			GameState.run.add_skill_points(int(cfg.get("skill_points", 0)))
		Events.counter.emit("chests_opened", 1.0)
		Sfx.play("chest_open", 0.2)
	Events.loot_opened.emit(self)


## Ottaa esineen arkusta reppuun. Palauttaa true, jos onnistui.
func take(index: int) -> bool:
	var list: Array = contents()
	if index < 0 or index >= list.size():
		return false
	var it: Dictionary = list[index]
	var run := GameState.run
	if str(it["kind"]) == "key":
		if str(it["id"]) == "map" and GameState.world != null:
			GameState.world.flags["map"] = true
			Events.message.emit("[Löysit kartan. M avaa sen.]", "highlight")
	elif str(it["kind"]) == "equip":
		run.equipment.add_item(str(it["id"]))
		Events.message.emit("[Otit: %s.]" % str(DataDB.equipment["items"][str(it["id"])]["name"]), "highlight")
	else:
		run.pouch[str(it["id"])] = int(run.pouch.get(str(it["id"]), 0)) + int(it.get("count", 1))
		Events.message.emit("[Otit: %s x%d.]" % [str(DataDB.items[str(it["id"])]["name"]), int(it.get("count", 1))], "info")
	list.remove_at(index)
	return true


func take_all() -> void:
	while not contents().is_empty():
		take(0)


func appraise_lines(level: int) -> Array:
	var lines: Array = [label]
	var n := contents().size()
	if level >= 2:
		lines.append("Avattu: " + ("kyllä" if opened else "ei"))
	if level >= 3 and opened:
		lines.append("Sisällä: %d kohdetta" % n if n > 0 else "Tyhjä.")
	if level >= 4 and not opened:
		lines.append("Raskas. Sisällä on jotain arvokasta.")
	if level >= 3 and is_locked():
		var hint := str(_state().get("lock_hint", ""))
		var q := "kehittyneempi muoto" if hint == "stat" else ("vahvempi taito" if hint == "skill" else ("saavutus" if hint == "counter" else "jokin, mitä sinulla ei vielä ole"))
		lines.append("Lukossa. Avaamiseen tarvitaan: %s" % q)
	return lines
