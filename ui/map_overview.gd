class_name MapOverview
extends Control
## Yleiskartta: luolaston alueet korttina (pikkukuva, nimi) ja niiden yhteydet viivoina. Kortin painaminen avaa alueen oman kartan.
## Käymättömät alueet, joihin tunnettu alue johtaa, näkyvät "tuntemattomina"; muut piilossa.

signal region_chosen(region_id: String)

const CARD := Vector2(214, 176)
const THUMB := Vector2(190, 108)

var current_region := ""
var known: Dictionary = {}   # id -> "visited" | "unknown"
var _cards := {}   # id -> Control
var _edges: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var depth := _depths()
	var cols := {}
	for id in known:
		var d := int(depth.get(id, 0))
		if not cols.has(d):
			cols[d] = []
		cols[d].append(id)
	for id in known:
		for t in DataDB.region_def(id).get("transitions", []):
			var to := str(t["to"])
			if known.has(to) and id < to:
				_edges.append([id, to])
	for id in known:
		_cards[id] = _make_card(id)
		add_child(_cards[id])
	set_meta("cols", cols)
	resized.connect(_layout)
	_layout()


## Etäisyys alueesta r1 (leveyssuuntainen sijoitus).
func _depths() -> Dictionary:
	var depth := {"r1": 0}
	var queue: Array = ["r1"]
	while not queue.is_empty():
		var id: String = queue.pop_front()
		for t in DataDB.region_def(id).get("transitions", []):
			var to := str(t["to"])
			if not depth.has(to):
				depth[to] = int(depth[id]) + 1
				queue.append(to)
	return depth


func _layout() -> void:
	var cols: Dictionary = get_meta("cols", {})
	var ncols := cols.size()
	if ncols == 0:
		return
	var keys: Array = cols.keys()
	keys.sort()
	for ci in keys.size():
		var ids: Array = cols[keys[ci]]
		ids.sort()
		var x := size.x * (float(ci) + 0.5) / float(ncols)
		for ri in ids.size():
			var y := size.y * (float(ri) + 0.5) / float(ids.size())
			(_cards[ids[ri]] as Control).position = Vector2(x, y) - CARD * 0.5
	queue_redraw()


func _draw() -> void:
	for e in _edges:
		var a: Vector2 = (_cards[e[0]] as Control).position + CARD * 0.5
		var b: Vector2 = (_cards[e[1]] as Control).position + CARD * 0.5
		var unknown: bool = known[e[0]] != "visited" or known[e[1]] != "visited"
		var col := Color(Noir.LINE, 0.55 if unknown else 1.0)
		draw_line(a, b, Color(0, 0, 0, 0.6), 7.0, true)
		draw_line(a, b, col, 3.0, true)
		var mid := (a + b) * 0.5
		draw_circle(mid, 5.0, Color(0, 0, 0, 0.8))
		draw_circle(mid, 3.0, col)


func _make_card(id: String) -> Control:
	var visited: bool = known[id] == "visited"
	var def := DataDB.region_def(id)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Slot"
	card.custom_minimum_size = CARD
	card.size = CARD
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var thumb := Control.new()
	thumb.custom_minimum_size = THUMB
	thumb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(thumb)
	if visited:
		var art := CaveMapArt.new()
		thumb.add_child(art)
		art.setup(def)
		art.set_explored(id)
		art.fit(THUMB, 2.0)
	else:
		var q := Label.new()
		q.text = "?"
		q.add_theme_font_size_override("font_size", 44)
		q.add_theme_color_override("font_color", Noir.DIM)
		q.set_anchors_preset(Control.PRESET_FULL_RECT)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		thumb.add_child(q)
	var nm := Label.new()
	nm.text = str(def.get("name", id)) if visited else "Unknown area"
	nm.theme_type_variation = &"Caps"
	nm.add_theme_color_override("font_color", Noir.SEL if visited else Noir.MUTED)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nm)
	var st := Label.new()
	st.text = "You are here" if id == current_region else (" " if visited else "Not yet visited")
	st.theme_type_variation = &"Hint"
	st.add_theme_color_override("font_color", Noir.ACCENT if id == current_region else Noir.MUTED)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(st)
	if visited:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.pressed.connect(func() -> void: region_chosen.emit(id))
		b.mouse_entered.connect(func() -> void: card.modulate = Color(1.18, 1.12, 1.0))
		b.mouse_exited.connect(func() -> void: card.modulate = Color.WHITE)
		card.add_child(b)
	return card
