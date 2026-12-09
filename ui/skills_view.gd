class_name SkillsView
extends HBoxContainer
## Taidot-välilehti: käytössä olevat taidot (4 aktiivista, 10 passiivista), taitokirjasto suodattimineen, valitun taidon tarkastelu,
## yhdistämisnäkymän painike ja oikealla opittavat taidot.

signal refresh_requested
signal merge_requested

const FILTERS := [["all", "All"], ["equipped", "Equipped"], ["active", "Active"], ["passive", "Passive"], ["upgrade", "Can upgrade"], ["merge", "Can merge"]]
const SLOT := 64.0

## Valinta ja suodatin säilyvät, kun valikko rakennetaan uudelleen.
static var selected := ""
static var filter := "all"

var run: RunState


func _ready() -> void:
	run = GameState.run
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not run.skills.owns(selected):
		selected = str(run.skills.owned.keys()[0]) if not run.skills.owned.is_empty() else ""
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	add_child(left)
	_build_equipped(left)
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 14)
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(lower)
	_build_library(lower)
	_build_inspector(lower)
	_build_learnable()


func _pick(id: String) -> void:
	selected = id
	refresh_requested.emit()


# --- Käytössä olevat -----------------------------------------------------------------------------

func _build_equipped(parent: Control) -> void:
	var sk := run.skills
	parent.add_child(SkillWidgets.heading("Equipped skills", "%d slots max" % (sk.slot_limit("active") + sk.slot_limit("passive"))))
	var frame := SkillWidgets.box(parent)
	frame.add_theme_constant_override("separation", 6)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 48)
	frame.add_child(top)
	_slot_group(top, "active", "Active skills", 4)
	var permanent: Array = sk.owned.keys().filter(func(id: String) -> bool: return sk.is_permanent(id))
	if not permanent.is_empty():
		var col := VBoxContainer.new()
		col.add_child(SkillWidgets.label("Always on", CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for id in permanent:
			row.add_child(_equipped_slot(id))
		col.add_child(row)
		top.add_child(col)
	_slot_group(frame, "passive", "Passive skills", 10)


func _slot_group(parent: Control, kind: String, title: String, columns: int) -> void:
	var sk := run.skills
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	parent.add_child(col)
	var limit := sk.slot_limit(kind)
	col.add_child(SkillWidgets.label("%s (%d/%d)" % [title, sk.slots_used(kind), limit], CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT))
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	var ids: Array = sk.equipped.filter(func(id: String) -> bool: return sk.owns(id) and sk.kind_of(id) == kind)
	for i in limit:
		if i < ids.size():
			grid.add_child(_equipped_slot(ids[i]))
		else:
			var empty := SkillWidgets.slot("", SLOT)
			empty.tooltip_text = "Empty slot: show skills that fit it"
			empty.pressed.connect(func() -> void:
				filter = kind
				refresh_requested.emit())
			grid.add_child(empty)


func _equipped_slot(id: String) -> Button:
	var b := SkillWidgets.slot(id, SLOT, run.skills.level(id), id == selected)
	b.tooltip_text = run.name_of(id)
	b.pressed.connect(_pick.bind(id))
	return b


# --- Kirjasto -------------------------------------------------------------------------------------

func _matches(id: String) -> bool:
	var sk := run.skills
	match filter:
		"equipped":
			return sk.is_equipped(id)
		"active", "passive":
			return sk.kind_of(id) == filter
		"upgrade":
			return run.can_upgrade(id) and not run.defs[id].get("boon", false)
		"merge":
			var options := sk.merge_options()
			return SkillWidgets.recipes_using(run, id).any(func(r: String) -> bool: return r in options)
	return true


func _build_library(parent: Control) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	col.add_child(SkillWidgets.heading("Skills library", "%d available" % run.skills.owned.size()))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	col.add_child(bar)
	for f in FILTERS:
		var b := Button.new()
		b.theme_type_variation = &"TabButtonOn" if f[0] == filter else &"TabButton"
		b.text = f[1]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size.y = 34
		var key: String = f[0]
		b.pressed.connect(func() -> void:
			filter = key
			refresh_requested.emit())
		bar.add_child(b)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	SkillWidgets.scroller(col, grid)
	for id in run.skills.owned:
		if _matches(id):
			grid.add_child(_library_card(id))
	if grid.get_child_count() == 0:
		grid.add_child(SkillWidgets.label("No skills match this filter.", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED))


func _library_card(id: String) -> Button:
	var def: Dictionary = run.defs[id]
	var b := SkillWidgets.framed_button("", id == selected)
	b.name = "Card_" + id
	b.custom_minimum_size = Vector2(0, 68)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_pick.bind(id))
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -10
	row.offset_top = 6
	row.offset_bottom = -6
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var icon := SkillIcon.new(id, 46.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := SkillWidgets.label(run.name_of(id), CharacterMenu.BODY_FONT_SIZE, UiStyle.GOLD)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(nm)
	var type_text: String = SkillWidgets.TYPE_NAMES.get(def["type"], str(def["type"]))
	names.add_child(SkillWidgets.label(type_text + ("  (in use)" if run.skills.is_equipped(id) else ""), CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED))
	row.add_child(names)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 0)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := SkillWidgets.merge_badge(run, id)
	if badge != null:
		right.add_child(badge)
	var upgrade: bool = run.can_upgrade(id) and not def.get("boon", false)
	var status := SkillWidgets.label("+ Upgrade" if upgrade else "Lv %d/%d" % [run.skills.level(id), run.skills.max_level(id)], CharacterMenu.DETAIL_FONT_SIZE, UiStyle.GREEN if upgrade else UiStyle.MUTED)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(status)
	row.add_child(right)
	return b


# --- Tarkastelu ----------------------------------------------------------------------------------

func _build_inspector(parent: Control) -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 370
	col.add_theme_constant_override("separation", 8)
	parent.add_child(col)
	var ready := run.skills.merge_options().size()
	var merge := SkillWidgets.framed_button("", ready > 0)
	merge.name = "MergeSkills"
	merge.custom_minimum_size = Vector2(0, 58)
	merge.pressed.connect(func() -> void: merge_requested.emit())
	var texts := VBoxContainer.new()
	texts.set_anchors_preset(Control.PRESET_FULL_RECT)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merge.add_child(texts)
	var t := SkillWidgets.label("MERGE SKILLS  →", UiStyle.F_SUB, UiStyle.GOLD)
	t.add_theme_font_override("font", Noir.caps_font(2, 600))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texts.add_child(t)
	var s := SkillWidgets.label("%d ready to merge" % ready if ready > 0 else "Open merging", CharacterMenu.DETAIL_FONT_SIZE, Noir.ACCENT if ready > 0 else UiStyle.MUTED)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texts.add_child(s)
	col.add_child(merge)
	var pc := PanelContainer.new()
	pc.name = "Inspector"
	pc.theme_type_variation = &"Card"
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	if selected == "":
		v.add_child(SkillWidgets.label("Select a skill to see it here.", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED, 320))
		return
	var id := selected
	var sk := run.skills
	var def: Dictionary = run.defs[id]
	var lvl := sk.level(id)
	var maxl := sk.max_level(id)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	SkillWidgets.scroller(v, body)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.add_child(SkillIcon.new(id, 56.0))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 0)
	title.add_child(SkillWidgets.label(str(def["name"]), UiStyle.F_SUB, UiStyle.GOLD))
	var type_text: String = SkillWidgets.TYPE_NAMES.get(def["type"], str(def["type"]))
	title.add_child(SkillWidgets.label(type_text + ("  (discovery)" if def.get("boon", false) else ""), CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED))
	head.add_child(title)
	body.add_child(head)
	var levels := HBoxContainer.new()
	levels.add_theme_constant_override("separation", 12)
	levels.add_child(SkillWidgets.label(UiStyle.pips(mini(lvl, maxl), maxl), CharacterMenu.DETAIL_FONT_SIZE, UiStyle.BRONZE))
	levels.add_child(SkillWidgets.label("%d / %d" % [lvl, maxl], CharacterMenu.DETAIL_FONT_SIZE, UiStyle.BRONZE))
	body.add_child(levels)
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, 7)
	pb.show_percentage = false
	pb.max_value = maxf(sk.mastery_needed(id), 1.0)
	pb.value = 0.0 if lvl >= maxl else float(sk.owned[id]["mastery"])
	pb.tooltip_text = "Mastery toward the next level"
	body.add_child(pb)
	body.add_child(SkillWidgets.label(str(def["desc"]), CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT, 330))
	var eff := SkillWidgets.effects_text(def, lvl)
	if eff != "":
		body.add_child(UiStyle.parts_row(eff, CharacterMenu.DETAIL_FONT_SIZE, UiStyle.GREEN, 330.0))
	if not sk.is_permanent(id):
		var on := sk.is_equipped(id)
		var tog := SkillWidgets.framed_button("Remove from use" if on else ("Take into use" if sk.can_equip(id) else "No free slot"))
		tog.name = "Toggle"
		tog.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
		tog.custom_minimum_size = Vector2(0, 40)
		tog.disabled = not on and not sk.can_equip(id)
		tog.pressed.connect(func() -> void:
			if on:
				sk.unequip(id)
			else:
				sk.equip(id)
			run.changed.emit()
			refresh_requested.emit())
		v.add_child(tog)
	if not def.get("boon", false) and lvl < maxl:
		var up := SkillWidgets.framed_button("Advance to level %d  (%d p)" % [lvl + 1, run.upgrade_cost(id)])
		up.name = "Advance"
		up.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
		up.custom_minimum_size = Vector2(0, 44)
		up.disabled = not run.can_upgrade(id)
		up.pressed.connect(func() -> void:
			run.try_upgrade(id)
			refresh_requested.emit())
		v.add_child(up)


# --- Opittavat -----------------------------------------------------------------------------------

func _build_learnable() -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 330
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	col.add_child(SkillWidgets.heading("Learnable skills"))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	SkillWidgets.scroller(col, list)
	var buyable := run.skills.buyable(run.ctx())
	if buyable.is_empty():
		list.add_child(SkillWidgets.label("Nothing new to learn right now. More unlocks as you grow.", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED, 300))
	for id in buyable:
		var def: Dictionary = run.defs[id]
		var cost := int(def["buy"]["cost"])
		var card := SkillWidgets.box(list)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var icon := SkillIcon.new(id, 46.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var lock := SkillWidgets.Lock.new()
		lock.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(lock)
		row.add_child(icon)
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 2)
		texts.add_child(SkillWidgets.label(str(def["name"]), CharacterMenu.BODY_FONT_SIZE, UiStyle.GOLD))
		texts.add_child(SkillWidgets.label(str(def["desc"]), CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED, 230))
		row.add_child(texts)
		var btn := SkillWidgets.framed_button("Learn  %d p" % cost)
		btn.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
		btn.custom_minimum_size = Vector2(180, 34)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.disabled = run.progression.skill_points < cost
		btn.pressed.connect(func() -> void:
			run.try_buy(id)
			selected = id
			refresh_requested.emit())
		card.add_child(btn)
