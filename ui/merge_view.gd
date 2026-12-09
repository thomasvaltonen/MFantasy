class_name MergeView
extends VBoxContainer
## Yhdistämisnäkymä (Taidot-välilehdeltä): vasemmalla yhdistettävät taidot, keskellä sulatusalusta (kaksi lähdettä, tulos, iso Merge-painike),
## oikealla reseptin tarkastelu. Reseptin tulos näytetään vasta, kun pelaaja omistaa molemmat lähteet.

signal refresh_requested
signal back_requested

const TRAY := Vector2(470, 500)

static var selected := ""   # reseptin (yhdistetyn taidon) tunnus
static var picked := ""     # vasemmalta valittu lähdetaito

var run: RunState


## Viivat lähteistä tulokseen; hiillos, kun yhdistäminen on mahdollinen.
class FlowLines extends Control:
	var ready_now := false

	func _draw() -> void:
		var col := Noir.ACCENT if ready_now else Noir.LINE
		var join := Vector2(size.x * 0.5, 214)
		for x in [96.0, size.x - 96.0]:
			var pts := PackedVector2Array([Vector2(x, 146), Vector2(x, 164), Vector2(join.x, join.y)])
			if ready_now:
				draw_polyline(pts, Color(col.r, col.g, col.b, 0.25), 9.0)
			draw_polyline(pts, col, 2.5)
		draw_line(join, Vector2(join.x, 246), col, 2.5)
		draw_colored_polygon(PackedVector2Array([Vector2(join.x - 7, 240), Vector2(join.x + 7, 240), Vector2(join.x, 252)]), col)


func _ready() -> void:
	run = GameState.run
	add_theme_constant_override("separation", 8)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ingredients: Array = run.skills.owned.keys().filter(func(id: String) -> bool: return not SkillWidgets.recipes_using(run, id).is_empty())
	_settle_selection(ingredients)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cols)
	_build_list(cols, ingredients)
	_build_tray(cols)
	_build_recipe(cols)
	var back := SkillWidgets.framed_button("←  Back to skills")
	back.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
	back.name = "Back"
	back.custom_minimum_size = Vector2(220, 38)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func() -> void: back_requested.emit())
	add_child(back)


## Valinta pysyy järkevänä: ensisijaisesti nyt mahdollinen yhdistäminen, muuten ensimmäinen lähdetaito.
func _settle_selection(ingredients: Array) -> void:
	if selected != "" and (not run.defs.has(selected) or run.skills.owns(selected)):
		selected = ""
	if not picked in ingredients:
		picked = ""
	if picked == "" and selected == "":
		var options := run.skills.merge_options()
		if not options.is_empty():
			selected = options[0]
			picked = run.defs[selected]["merge"]["from"][0]
		elif not ingredients.is_empty():
			picked = ingredients[0]
	if picked != "":
		var uses := SkillWidgets.recipes_using(run, picked)
		if not selected in uses:
			selected = ""
			for rid in uses:
				if selected == "" or SkillWidgets.recipe_known(run, rid):
					selected = rid


func _column(parent: Control, title: String, width: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = width
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	col.add_child(SkillWidgets.heading(title))
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"Card"
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	return v


func _build_list(parent: Control, ingredients: Array) -> void:
	var v := _column(parent, "Mergeable skills", 440)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	SkillWidgets.scroller(v, grid)
	var options := run.skills.merge_options()
	var sources: Array = run.defs[selected]["merge"]["from"] if selected != "" and SkillWidgets.recipe_known(run, selected) else [picked]
	for id in ingredients:
		var b := SkillWidgets.slot(id, 72.0, run.skills.level(id), id in sources)
		b.name = "Ingredient_" + id
		b.tooltip_text = run.name_of(id)
		if SkillWidgets.recipes_using(run, id).any(func(r: String) -> bool: return r in options):
			var m := SkillWidgets.label("M", CharacterMenu.DETAIL_FONT_SIZE, Noir.ACCENT)
			m.position = Vector2(8, 4)
			b.add_child(m)
		var key: String = id
		b.pressed.connect(func() -> void:
			picked = key
			selected = ""
			refresh_requested.emit())
		grid.add_child(b)
	if ingredients.is_empty():
		v.add_child(SkillWidgets.label("None of your skills can be merged yet.", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED, 400))


func _at(parent: Control, node: Control, pos: Vector2, size: Vector2) -> void:
	node.position = pos
	node.custom_minimum_size = size
	node.size = size
	parent.add_child(node)


func _centered(parent: Control, text: String, y: float, x: float, width: float, font_size: int, color: Color) -> void:
	var l := SkillWidgets.label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	_at(parent, l, Vector2(x, y), Vector2(width, font_size + 8))


func _build_tray(parent: Control) -> void:
	var v := _column(parent, "Fusion tray", TRAY.x + 20)
	var tray := Control.new()
	tray.custom_minimum_size = TRAY
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tray)
	var known := selected != "" and SkillWidgets.recipe_known(run, selected)
	var ready := known and selected in run.skills.merge_options()
	var lines := FlowLines.new()
	lines.ready_now = ready
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(tray, lines, Vector2.ZERO, TRAY)
	var inputs: Array = ["", ""]
	if known:
		inputs = run.defs[selected]["merge"]["from"]
	elif picked != "":
		inputs = [picked, ""]
	for i in 2:
		var cx := 96.0 if i == 0 else TRAY.x - 96.0
		_centered(tray, "Input skill %d" % (i + 1), 0, cx - 90, 180, CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED)
		var id: String = inputs[i]
		var slot := SkillWidgets.slot(id, 96.0, run.skills.level(id) if id != "" else 0)
		if id == "":
			slot.text = "?"
		_at(tray, slot, Vector2(cx - 48, 26), Vector2(96, 96))
		_centered(tray, run.name_of(id) if id != "" else "Unknown", 124, cx - 90, 180, CharacterMenu.BODY_FONT_SIZE, UiStyle.GOLD if id != "" else UiStyle.MUTED)
	var mid := TRAY.x * 0.5
	var result := SkillWidgets.slot(selected if known else "", 112.0, 0, ready)
	if not known:
		result.text = "?"
	_at(tray, result, Vector2(mid - 56, 254), Vector2(112, 112))
	if known:
		var def: Dictionary = run.defs[selected]
		var maxl := run.skills.max_level(selected)
		var start := clampi(int(def["merge"].get("start_level", 1)), 1, maxl)
		_centered(tray, str(def["name"]), 372, 0, TRAY.x, UiStyle.F_SUB, UiStyle.GOLD)
		_centered(tray, "%s  %d / %d" % [UiStyle.pips(start, maxl), start, maxl], 400, 0, TRAY.x, CharacterMenu.DETAIL_FONT_SIZE, UiStyle.BRONZE)
		_centered(tray, "%s  +  %s" % [run.name_of(inputs[0]), run.name_of(inputs[1])], 426, 0, TRAY.x, CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED)
	else:
		_centered(tray, "Result unknown", 372, 0, TRAY.x, UiStyle.F_SUB, UiStyle.MUTED)
	var merge := SkillWidgets.framed_button("MERGE", ready)
	merge.name = "Merge"
	merge.add_theme_font_override("font", Noir.caps_font(6, 700))
	merge.add_theme_font_size_override("font_size", UiStyle.F_TITLE)
	merge.disabled = not ready
	_at(tray, merge, Vector2(20, 454), Vector2(TRAY.x - 40, 46))
	merge.pressed.connect(func() -> void:
		run.skills.merge(selected)
		run.changed.emit()
		SkillsView.selected = selected
		selected = ""
		picked = ""
		refresh_requested.emit())


func _build_recipe(parent: Control) -> void:
	var v := _column(parent, "Recipe inspector", 420)
	v.get_parent().get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var body := VBoxContainer.new()
	body.name = "RecipeBody"
	body.add_theme_constant_override("separation", 8)
	SkillWidgets.scroller(v, body)
	if selected == "":
		body.add_child(SkillWidgets.label("Select a skill on the left to see what it can become.", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED, 370))
		return
	var def: Dictionary = run.defs[selected]
	var m: Dictionary = def["merge"]
	var known := SkillWidgets.recipe_known(run, selected)
	if known:
		body.add_child(SkillWidgets.label(str(def["desc"]), CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT, 370))
	else:
		body.add_child(SkillWidgets.label("This skill is part of a fusion. The other half is still unknown to you.", CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT, 370))
	body.add_child(HSeparator.new())
	body.add_child(SkillWidgets.label("Skill requirements", UiStyle.F_SUB, UiStyle.GOLD))
	var need := int(m["level"])
	for src in m["from"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		if not run.skills.owns(src):
			row.add_child(SkillWidgets.label("Unknown skill", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED))
			continue
		row.add_child(SkillIcon.new(src, 36.0))
		var have := run.skills.level(src)
		var l := SkillWidgets.label("%s  Lv %d  (you have %d)" % [run.name_of(src), need, have], CharacterMenu.BODY_FONT_SIZE, UiStyle.GREEN if have >= need else UiStyle.TEXT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	if known:
		body.add_child(HSeparator.new())
		body.add_child(SkillWidgets.label("Expected result", UiStyle.F_SUB, UiStyle.GOLD))
		var start := clampi(int(m.get("start_level", 1)), 1, run.skills.max_level(selected))
		body.add_child(SkillWidgets.label("%s  Lv %d" % [str(def["name"]), start], CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT))
		var eff := SkillWidgets.effects_text(def, start)
		if eff != "":
			body.add_child(UiStyle.parts_row(eff, CharacterMenu.DETAIL_FONT_SIZE, UiStyle.GREEN, 370.0))
		body.add_child(SkillWidgets.label("The two source skills are used up.", CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED, 370))
