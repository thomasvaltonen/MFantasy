class_name MapScreen
extends VBoxContainer
## Karttaikkuna: välilehdet "Overview" ja jokaiselle tunnetulle alueelle oma kartta. Yleiskartta näyttää luolaston alueet ja niiden yhteydet,
## ja alueen painaminen avaa sen oman kartan. Avautuu pelaajan nykyisen alueen kartalle.

const TAB_OVERVIEW := "_overview"
const OUTER_MAP := "outer_map"   # story mark: the map of the outer country (the cave's map is the world flag "map")

var player: Player
var debug_def: Dictionary = {}   # kehitystyökalut: yksittäinen paikkamerkkikartta ilman välilehtiä
var tab := ""
var _body: Control
var _tabs: HBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_tabs)
	_body = Control.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.clip_contents = true
	add_child(_body)
	var hint := Label.new()
	hint.text = "%s or Esc closes" % KeyBindings.key_name("map")
	var here := _current_region()
	var uncovered: bool = debug_def.is_empty() and DataDB.regions["regions"].has(here) and not covers(here)
	if uncovered:
		var note := Label.new()
		note.name = "Uncovered"
		note.text = "Your map shows only the caves." if here == str(DataDB.openworld.get("region", "")) else "Your map does not show the caves."
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(note)
	hint.theme_type_variation = &"Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	if not debug_def.is_empty():
		_tabs.visible = false
		_show_region_def(debug_def, "", true)
		return
	select(here if DataDB.regions["regions"].has(here) and not uncovered else TAB_OVERVIEW)


func _current_region() -> String:
	var w := GameState.world
	return w.current_region if w != null else "r1"


## The cave map covers the cave areas only; the open country needs its own.
static func covers(region_id: String) -> bool:
	var w := GameState.world
	if w == null:
		return false
	if region_id == str(DataDB.openworld.get("region", "")):
		return float((w.flags.get("story", {}) as Dictionary).get(OUTER_MAP, 0.0)) >= 1.0
	return w.flags.has("map")


static func has_any_map() -> bool:
	return DataDB.regions["regions"].keys().any(func(id: Variant) -> bool: return covers(str(id)))


## Tunnetut alueet: käydyt, sekä käytyjen naapurit (ne näkyvät "tuntemattomana").
static func known_regions() -> Dictionary:
	var out := {}   # id -> "visited" | "unknown"
	var w := GameState.world
	var ids: Array = DataDB.regions["regions"].keys()
	for id in ids:
		if covers(str(id)) and bool(w.region(str(id)).get("visited", false)):
			out[str(id)] = "visited"
	if w != null and covers(w.current_region) and not out.has(w.current_region):
		out[w.current_region] = "visited"
	for id in out.keys().duplicate():
		for t in DataDB.region_def(id).get("transitions", []):
			var to := str(t["to"])
			if not out.has(to) and Exploration.is_explored(id, Vector2(float(t["pos"][0]), float(t["pos"][1]))):
				out[to] = "unknown"   # naapuri näkyy vasta, kun siirtymän luona on käyty
	return out


func select(id: String) -> void:
	tab = id
	_rebuild_tabs()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if id == TAB_OVERVIEW:
		var ov := MapOverview.new()
		ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		ov.current_region = _current_region()
		ov.known = known_regions()
		ov.region_chosen.connect(func(rid: String) -> void: select.call_deferred(rid))
		_body.add_child(ov)
	else:
		_show_region_def(DataDB.region_def(id), id, id == _current_region())


func _rebuild_tabs() -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	var entries: Array = [[TAB_OVERVIEW, "Overview"]]
	var known := known_regions()
	for id in DataDB.regions["regions"]:
		if known.get(str(id), "") == "visited":
			entries.append([str(id), str(DataDB.region_def(str(id)).get("name", id))])
	for e in entries:
		var b := Button.new()
		b.theme_type_variation = &"TabButtonOn" if e[0] == tab else &"TabButton"
		b.text = e[1]
		b.custom_minimum_size = Vector2(0, 36)
		b.focus_mode = Control.FOCUS_NONE
		var id: String = e[0]
		b.pressed.connect(func() -> void: select.call_deferred(id))
		_tabs.add_child(b)


func _show_region_def(def: Dictionary, region_id: String, here: bool) -> void:
	if region_id != "" and region_id == str(DataDB.openworld.get("region", "")):
		var world_map := WorldMapView.new()
		world_map.set_anchors_preset(Control.PRESET_FULL_RECT)
		world_map.show_player = here and player != null
		if world_map.show_player:
			world_map.player_pos = player.global_position
			world_map.player_dir = Vector2(player.forward().x, player.forward().z)
		_body.add_child(world_map)
		return
	var mv := MapView.new()
	mv.set_anchors_preset(Control.PRESET_FULL_RECT)
	mv.def = def
	mv.region_id = region_id
	mv.show_player = here and player != null
	if mv.show_player:
		mv.player_pos = player.global_position
		mv.player_dir = Vector2(player.forward().x, player.forward().z)   # sama suunta, johon hahmo liikkuu eteenpäin
	var open_by_target := {}
	if here:
		for t in get_tree().get_nodes_in_group("transitions"):
			open_by_target[str(t.def["to"])] = t.is_open()
	if region_id != "":
		for t in def.get("transitions", []):
			var to := str(t["to"])
			var gp := Vector2(float(t["pos"][0]), float(t["pos"][1]))
			if Exploration.is_explored(region_id, gp):   # siirtymä näkyy vasta, kun sen luona on käyty
				mv.gates.append({"pos": gp, "open": bool(open_by_target.get(to, true)), "label": str(DataDB.region_def(to).get("name", to))})
	else:
		for t in get_tree().get_nodes_in_group("transitions"):
			mv.gates.append({"pos": Vector2(t.global_position.x, t.global_position.z), "open": t.is_open(), "label": ""})
	_body.add_child(mv)
