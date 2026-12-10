class_name EvolutionView
extends VBoxContainer
## Evoluutioruutu: vasemmalla nykyinen muoto, keskellä sukupuu (aiemmat muodot, nykyinen, vaihtoehdot), oikealla valitun muodon
## tiedot (statit ennen ja jälkeen, uusi taito, tasokatto) ja suljetut polut. Alhaalla Evolve ja Postpone.
## Suljetut polut näkyvät Arvioinnin mukaan; piilotetut polut pelkkänä "???" kunnes Arviointi riittää.

signal evolve_requested(id: String)
signal postpone_requested
signal refresh_requested

const STATS := [["max_hp", "HP"], ["max_stamina", "Stamina"], ["max_mp", "MP"], ["attack", "Attack"], ["defense", "Defense"], ["speed", "Speed"], ["magic", "Magic"]]
const NODE := 96.0
const TREE := Vector2(560, 560)
const UP := Color("a8bc52")
const RED := Color(0.92, 0.42, 0.3)

static var picked := ""

var player: Player
var run: RunState
var choices: Array = []


## Kahdeksankulmainen puun solmu: muodon ikoni (tai "???"), valittuna hiillosreuna, suljettuna katkoviiva.
class TreeNode extends Button:
	var selected := false
	var locked := false
	var current := false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var s := size
		var c := s.x * 0.26
		var pts := PackedVector2Array([Vector2(c, 0), Vector2(s.x - c, 0), Vector2(s.x, c), Vector2(s.x, s.y - c), Vector2(s.x - c, s.y), Vector2(c, s.y), Vector2(0, s.y - c), Vector2(0, c)])
		draw_colored_polygon(pts, Color(0.075, 0.06, 0.045, 0.95))
		var closed := pts.duplicate()
		closed.append(pts[0])
		if locked:
			for i in pts.size():
				draw_dashed_line(closed[i], closed[i + 1], Noir.LINE, 2.0, 7.0)
			return
		if selected:
			draw_polyline(closed, Color(Noir.ACCENT.r, Noir.ACCENT.g, Noir.ACCENT.b, 0.3), 8.0)
		draw_polyline(closed, Noir.ACCENT if selected or current else (Noir.SEL if is_hovered() and not disabled else Noir.LINE), 3.0 if selected else 2.0)


## Puun yhdysviivat: pisteparit (alhaalta ylös), valittu polku hiilloksella.
class Links extends Control:
	var links: Array = []   # [from, to, selected, dashed]

	func _draw() -> void:
		for l in links:
			var a: Vector2 = l[0]
			var b: Vector2 = l[1]
			var col: Color = Noir.ACCENT if l[2] else Noir.LINE
			var mid := (a.y + b.y) * 0.5
			var pts := [a, Vector2(a.x, mid), Vector2(b.x, mid), b]
			for i in 3:
				if l[3]:
					draw_dashed_line(pts[i], pts[i + 1], col, 2.0, 7.0)
				else:
					draw_line(pts[i], pts[i + 1], col, 3.0 if l[2] else 2.0)


func _ready() -> void:
	run = GameState.run
	add_theme_constant_override("separation", 8)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var at_cap := run.progression.at_cap()
	choices = run.available_forms() if at_cap else []
	if not picked in choices:
		picked = str(choices[0]) if not choices.is_empty() else ""
	_build_title()
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	_build_current(body)
	_build_tree(body)
	_build_details(body)
	_build_locked(body)
	_build_buttons()


func _centered(text: String, size: int, color: Color, caps := false) -> Label:
	var l := SkillWidgets.label(text, size, color)
	if caps:
		l.add_theme_font_override("font", Noir.caps_font(3, 600))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _card(parent: Control, width: float, selected := false) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"PlaqueAlert" if selected else &"Card"
	pc.custom_minimum_size.x = width
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	return v


func _build_title() -> void:
	var title := _centered("Evolution", 40, Noir.SEL)
	title.add_theme_font_override("font", Noir.caps_font(8, 700))
	add_child(title)
	add_child(Noir.ornament())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	row.add_child(SkillWidgets.label(run.form_name(), UiStyle.F_SUB, UiStyle.TEXT))
	row.add_child(SkillWidgets.label("Level %d" % run.progression.level, UiStyle.F_SUB, UiStyle.MUTED))
	add_child(row)


func _build_current(body: Control) -> void:
	var v := _card(body, 308)
	var p := FormPortrait.make(run, run.form_id, Vector2(288, 470), true, 2.1)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	v.add_child(p)
	v.add_child(_centered(run.form_name(), 20, Noir.SEL, true))
	v.add_child(_centered("You, now", UiStyle.F_SMALL, UiStyle.MUTED))


## Solmu puuhun: muodon ikoni solmun sisällä ja nimi alla.
func _node(tree: Control, form_id: String, pos: Vector2, label: String, silhouette: bool) -> TreeNode:
	var n := TreeNode.new()
	n.position = pos
	n.size = Vector2(NODE, NODE)
	tree.add_child(n)
	if form_id != "":
		var p := FormIcon.new(form_id, NODE - 8.0)   # puussa ikoni; koko hahmo vain isoissa ruuduissa
		p.position = Vector2(4, 4)
		if silhouette:
			p.tint = Color(0.55, 0.46, 0.36)
		n.add_child(p)
	else:
		var q := _centered("???", 22, UiStyle.MUTED)
		q.position = Vector2(0, NODE * 0.5 - 15.0)
		q.size = Vector2(NODE, 30)
		n.add_child(q)
	var l := _centered(label, UiStyle.F_BODY, Noir.SEL if not silhouette and form_id != "" else UiStyle.TEXT)
	l.position = pos + Vector2(-24, NODE + 4.0)
	l.size = Vector2(NODE + 48.0, 20)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = label
	tree.add_child(l)
	return n


func _build_tree(body: Control) -> void:
	var col := _card(body, TREE.x + 16.0)
	var tree := Control.new()
	tree.name = "Tree"
	tree.custom_minimum_size = TREE
	tree.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tree.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	col.add_child(tree)
	var lines := Links.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size = TREE
	tree.add_child(lines)
	var history: Array = run.form_history.slice(0, run.form_history.size() - 1)
	var past: Array = history.slice(maxi(history.size() - 2, 0))
	var mid := TREE.x * 0.5
	var current_y := 220.0
	var current := _node(tree, run.form_id, Vector2(mid - NODE * 0.5, current_y), run.form_name(), false)
	current.current = true
	current.disabled = true
	var y := current_y
	for i in past.size():
		var fid := str(past[past.size() - 1 - i])
		var next_y := y + 160.0
		var old := _node(tree, fid, Vector2(mid - NODE * 0.5, next_y), str(run.forms[fid]["name"]) if run.forms.has(fid) else fid, false)
		old.disabled = true
		old.modulate = Color(0.78, 0.74, 0.68)
		lines.links.append([Vector2(mid, next_y), Vector2(mid, y + NODE + 28.0), true, false])
		y = next_y
	var count := maxi(choices.size(), 1)
	var step := minf((TREE.x - NODE) / maxf(count - 1, 1), 150.0)
	var first := mid - step * (count - 1) * 0.5
	for i in count:
		var cx := first + step * i
		var id := str(choices[i]) if i < choices.size() else ""
		var node := _node(tree, id, Vector2(cx - NODE * 0.5, 16.0), str(run.forms[id]["name"]) if id != "" else "Not yet", id != picked)
		if id == "":
			node.locked = true
			node.disabled = true
		else:
			node.name = "Choice_" + id
			node.selected = id == picked
			node.pressed.connect(func() -> void:
				picked = id
				refresh_requested.emit())
		lines.links.append([Vector2(mid, current_y), Vector2(cx, 16.0 + NODE + 28.0), id != "" and id == picked, id == ""])


## Statit ennen ja jälkeen valitun muodon (varusteiden lisät mukana).
func stat_rows(id: String) -> Array:
	var after: Dictionary = run.preview_evolution(id)
	var rows: Array = []
	var vit := {"max_hp": player.vitals.max_hp, "max_stamina": player.vitals.max_stamina, "max_mp": player.vitals.max_mp} if player != null else {}
	for pair in STATS:
		var k: String = pair[0]
		var base := run.stat(k)
		var extra: float = (float(vit[k]) - base) if vit.has(k) else 0.0
		var now := base + extra
		var then := float(after.get(k, base)) + extra
		var whole := vit.has(k)
		var a := "%d" % int(now) if whole else "%.1f" % now
		var b := "%d" % int(then) if whole else "%.1f" % then
		rows.append([str(pair[1]), a, b, 0 if a == b else (1 if then > now else -1)])
	return rows


func _build_details(body: Control) -> void:
	var v := _card(body, 350, picked != "")
	v.name = "Details"
	if picked == "":
		var msg := "Evolution opens when your level is capped (%d / %d)." % [run.progression.level, run.progression.level_cap()] if not run.progression.at_cap() else "No evolution paths yet: no form is available."
		var l := SkillWidgets.label(msg, UiStyle.F_BODY, UiStyle.TEXT, 320)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
		v.add_child(l)
		return
	var f: Dictionary = run.forms[picked]
	var p := FormPortrait.make(run, picked, Vector2(300, 170), true, 1.9)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(p)
	v.add_child(_centered(str(f["name"]), 22, Noir.SEL, true))
	var desc := SkillWidgets.label(str(f["desc"]), UiStyle.F_BODY, UiStyle.TEXT, 320)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)
	v.add_child(HSeparator.new())
	v.add_child(_centered("Stat changes", 13, UiStyle.MUTED, true))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 0)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	for r in stat_rows(picked):
		var color: Color = Noir.SEL if r[3] == 0 else (UP if r[3] > 0 else RED)
		var n := SkillWidgets.label(r[0], 16, UiStyle.TEXT)
		n.custom_minimum_size.x = 120
		grid.add_child(n)
		for cell in [[r[1], 52.0, color], ["→" if r[3] != 0 else "", 18.0, color], [r[2] if r[3] != 0 else "", 44.0, color]]:
			var c := SkillWidgets.label(cell[0], 16, cell[2])
			c.custom_minimum_size.x = cell[1]
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(c)
	v.add_child(HSeparator.new())
	var skills: Array = f.get("skills", [])
	if not skills.is_empty():
		v.add_child(_centered("New skill", 13, UiStyle.MUTED, true))
		for sid in skills:
			v.add_child(_centered(run.name_of(sid), 18, Noir.SEL))
	var lessons := route_lessons(picked)
	if not lessons.is_empty():
		v.add_child(_centered("This path learns", 13, UiStyle.MUTED, true))
		var l := SkillWidgets.label(", ".join(lessons), UiStyle.F_BODY, UiStyle.TEXT, 320)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var cap := HBoxContainer.new()
	cap.alignment = BoxContainer.ALIGNMENT_CENTER
	cap.add_theme_constant_override("separation", 16)
	cap.add_child(SkillWidgets.label("Level cap", UiStyle.F_BODY, UiStyle.MUTED))
	cap.add_child(SkillWidgets.label(str(int(f["level_cap"])), 18, Noir.ACCENT))
	v.add_child(cap)


## The skills a form's route picks up at full speed (skills.json `learn`). Hidden skills stay "???" until learned.
func route_lessons(id: String) -> Array:
	var routes: Array = run.forms[id].get("routes", [])
	if routes.size() != 1:
		return []
	var out: Array = []
	for sid in run.defs:
		var d: Dictionary = run.defs[sid]
		if d.has("learn") and routes[0] in d["learn"].get("routes", []):
			out.append("???" if bool(d.get("hidden", false)) and not run.skills.owns(sid) else run.name_of(sid))
	return out


## Suljetut polut: [id, näytetäänkö nimi ja vihje]. Tyhjä lista, jos Arviointi ei vielä paljasta mitään.
func locked_paths() -> Array:
	var appraisal := int(run.mod("appraisal_level"))
	var out: Array = []
	for id in run.forms:
		var f: Dictionary = run.forms[id]
		if not (run.form_id in f.get("from", [])) or not run.route_allows(id) or id in run.available_forms():
			continue
		if appraisal < 3:
			continue
		out.append([id, not bool(f.get("hidden", false)) or appraisal >= 5])
	return out


func _build_locked(body: Control) -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 200
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	body.add_child(col)
	var paths := locked_paths()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	SkillWidgets.scroller(col, box)
	if paths.is_empty():
		var v := SkillWidgets.box(box)
		v.add_child(_centered("???", 22, UiStyle.MUTED))
		var l := SkillWidgets.label("Closed paths stay unknown until you can inspect more closely.", UiStyle.F_SMALL, UiStyle.MUTED, 170)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		return
	for entry in paths:
		var id: String = entry[0]
		var known: bool = entry[1]
		var v := SkillWidgets.box(box)
		v.add_child(_centered(str(run.forms[id]["name"]) if known else "???", UiStyle.F_SUB, UiStyle.TEXT))
		if known:
			var p := FormIcon.new(id, 96.0)
			p.tint = Color(0.45, 0.38, 0.3)
			p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(p)
		var lock := SkillWidgets.Lock.new()
		lock.custom_minimum_size = Vector2(36, 32)
		lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(lock)
		var hint := SkillWidgets.label(str(run.forms[id].get("hint", "The conditions are not yet met.")) if known else "Path locked", UiStyle.F_SMALL, UiStyle.MUTED, 170)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hint)
		if known:
			for progress in _diet_progress(run.forms[id].get("conditions", {})):
				var detail := SkillWidgets.label(progress, UiStyle.F_SMALL, UiStyle.MUTED, 170)
				detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				v.add_child(detail)


func _diet_progress(condition: Dictionary) -> Array[String]:
	var progress: Array[String] = []
	for branch in condition.get("all", condition.get("any", [])):
		progress.append_array(_diet_progress(branch))
	var counter := str(condition.get("counter", ""))
	if counter.begins_with("ate_from_") and condition.has("gte"):
		var family := counter.trim_prefix("ate_from_")
		var meals: Dictionary = DataDB.survival["heavy_eating"]["family_effects"]
		var label := str(meals.get(family, {}).get("diet_label", ""))
		if label != "":
			var target := int(condition["gte"])
			progress.append("%s: %d / %d" % [label, mini(int(run.counters.get(counter, 0)), target), target])
	return progress


func _build_buttons() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	add_child(row)
	var evolve := SkillWidgets.framed_button("EVOLVE", picked != "")
	evolve.name = "Evolve"
	evolve.add_theme_font_override("font", Noir.caps_font(8, 700))
	evolve.add_theme_font_size_override("font_size", 28)
	evolve.custom_minimum_size = Vector2(360, 62)
	evolve.disabled = picked == ""
	evolve.pressed.connect(func() -> void: evolve_requested.emit(picked))
	row.add_child(evolve)
	var later := SkillWidgets.framed_button("POSTPONE")
	later.name = "Postpone"
	later.add_theme_font_override("font", Noir.caps_font(6, 600))
	later.add_theme_font_size_override("font_size", 22)
	later.custom_minimum_size = Vector2(260, 62)
	later.tooltip_text = "Experience keeps accumulating (%s or Esc)" % KeyBindings.key_name("evolve")
	later.pressed.connect(func() -> void: postpone_requested.emit())
	row.add_child(later)
	add_child(_centered("The body is helpless while it changes.", UiStyle.F_BODY, UiStyle.MUTED))
