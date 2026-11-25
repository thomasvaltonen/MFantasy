class_name CharacterMenu
extends VBoxContainer
## Tab-valikko: välilehdet Inventaario (hahmonukke, varustepaikat, repun sisältö, tilastot), Taidot (omat taidot, kehittäminen, opittavissa) ja Asetukset.

signal tab_changed(tab: String)
signal refresh_requested

const TABS := [["inv", "Inventory"], ["skills", "Skills"], ["settings", "Settings"]]
const TIER_COLORS := [Color(0.72, 0.68, 0.6), Color(0.45, 0.78, 1.0), Color(1.0, 0.75, 0.3)]

## Button whose hover tooltip is a game-style item card that pops up next to the mouse.
class TipButton extends Button:
	var item_id := ""
	var hint := ""

	func _make_custom_tooltip(_for_text: String) -> Object:
		if item_id == "" or not DataDB.equipment["items"].has(item_id):
			return null
		var d: Dictionary = DataDB.equipment["items"][item_id]
		var panel := PanelContainer.new()
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		panel.add_child(box)
		var tier_col: Color = CharacterMenu.TIER_COLORS[clampi(int(d.get("tier", 1)) - 1, 0, 2)]
		var t := Label.new()
		t.text = str(d["name"])
		t.add_theme_font_size_override("font_size", UiStyle.F_SUB)
		t.add_theme_color_override("font_color", tier_col)
		box.add_child(t)
		var sl := Label.new()
		sl.text = str(DataDB.equipment["slot_names"][d["slot"]])
		sl.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
		sl.add_theme_color_override("font_color", UiStyle.MUTED)
		box.add_child(sl)
		box.add_child(CharacterMenu.effects_flow(GameState.run.equipment, item_id, UiStyle.F_BODY, UiStyle.TEXT, 260.0))
		var ds := Label.new()
		ds.text = str(d["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size.x = 260
		ds.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
		ds.add_theme_color_override("font_color", UiStyle.MUTED)
		box.add_child(ds)
		if hint != "":
			var h := Label.new()
			h.text = hint
			h.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
			h.add_theme_color_override("font_color", UiStyle.GOLD)
			box.add_child(h)
		return panel


var tab := "inv"
var player: Player
var _viewport: SubViewport


func _ready() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 0.12)   # item cards appear quickly
	add_theme_constant_override("separation", 8)
	_build()


func _build() -> void:
	var run := GameState.run
	add_child(_header(run))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	for t in TABS:
		var b := Button.new()
		b.theme_type_variation = &"TabButtonOn" if t[0] == tab else &"TabButton"
		b.text = t[1]
		b.custom_minimum_size = Vector2(176, 40)
		b.add_theme_font_size_override("font_size", UiStyle.F_SUB)
		b.focus_mode = Control.FOCUS_NONE
		if t[0] == tab:
			b.toggle_mode = true
			b.button_pressed = true
		var id: String = t[0]
		b.pressed.connect(func() -> void: tab_changed.emit(id))
		bar.add_child(b)
	add_child(_rule())
	match tab:
		"inv":
			_build_inventory()
		"skills":
			_build_skills()
		_:
			_build_settings()
	add_child(_rule())
	add_child(_label("%s or Esc closes the menu" % KeyBindings.key_name("menu"), UiStyle.F_SMALL, UiStyle.MUTED))


## Otsikkolaatikko valikon yläreunassa: olennon nimi, taso ja taitopisteet (valikon tärkein tieto, siksi oma laatikkonsa).
func _header(run: RunState) -> Control:
	var box := PanelContainer.new()
	box.name = "Header"
	box.theme_type_variation = &"Plaque"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	box.add_child(row)
	var name_l := _label(run.form_name(), UiStyle.F_TITLE, UiStyle.GOLD)
	name_l.add_theme_font_override("font", UiStyle.title_font())
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_l)
	for pair in [["Level", str(run.progression.level)], ["Skill points", str(run.progression.skill_points)]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var cap := _label(pair[0], UiStyle.F_SMALL, UiStyle.MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(cap)
		var val := _label(pair[1], UiStyle.F_TITLE, UiStyle.TEXT)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.custom_minimum_size.x = 96
		col.add_child(val)
		row.add_child(col)
	return box


# --- Apuja ----------------------------------------------------------------------------------

func _label(text: String, size := 16, color := UiStyle.TEXT, wrap := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap
	return l


func _rule() -> Control:
	var s := HSeparator.new()
	return s


func _scroll(width: float, height: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(width, height)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	_cols.add_child(sc)
	return v


var _cols: HBoxContainer


func _card(parent: Control, border: Color = UiStyle.CARD_BORDER) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"Card"
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	return v


func _tier_color(item_id: String) -> Color:
	return TIER_COLORS[clampi(int(DataDB.equipment["items"][item_id]["tier"]) - 1, 0, 2)]


# --- Inventaario ---------------------------------------------------------------------------------

func _build_inventory() -> void:
	var run := GameState.run
	var eq := run.equipment
	_cols = HBoxContainer.new()
	_cols.add_theme_constant_override("separation", 16)
	add_child(_cols)
	# Vasen: tilastot
	var stats := _scroll(290, 470)
	stats.add_child(_label("Stats", UiStyle.F_SUB, UiStyle.GOLD))
	var rows := [
		["HP", "%d" % int(player.vitals.max_hp)], ["Stamina", "%d" % int(player.vitals.max_stamina)], ["MP", "%d" % int(player.vitals.max_mp)],
		["Attack", "%.1f" % run.stat("attack")], ["Defense", "%.1f" % run.stat("defense")],
		["Speed", "%.1f" % run.stat("speed")], ["Magic", "%.1f" % run.stat("magic")],
	]
	for r in rows:
		var row := HBoxContainer.new()
		var n := _label(r[0], UiStyle.F_BODY, UiStyle.TEXT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var rv := _label(r[1], UiStyle.F_BODY, UiStyle.GOLD)
		rv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rv.custom_minimum_size.x = 56
		row.add_child(rv)
		var help := str(DataDB.equipment.get("stat_help", {}).get(r[0], ""))
		for lab in [n, rv]:
			lab.mouse_filter = Control.MOUSE_FILTER_STOP
			lab.tooltip_text = help
		stats.add_child(row)
	stats.add_child(_rule())
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 6)
	stats.add_child(_detail)
	_show_bonuses()
	# Keski: hahmonukke
	_cols.add_child(_doll())
	# Oikea: reppu
	var bag := _scroll(430, 470)
	bag.add_child(_label("Backpack", UiStyle.F_SUB, UiStyle.GOLD))
	if not run.pouch.is_empty():
		bag.add_child(_label("Food and gifts", UiStyle.F_BODY, UiStyle.BRONZE.lightened(0.2)))
		for pid in run.pouch:
			var prow := HBoxContainer.new()
			prow.add_theme_constant_override("separation", 12)
			bag.add_child(prow)
			prow.add_child(ItemIcon.new(str(pid), 44.0))
			var pl := _label("%s  x%d" % [str(DataDB.items[str(pid)]["name"]), int(run.pouch[pid])], UiStyle.F_BODY, UiStyle.TEXT)
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prow.add_child(pl)
			var eat := Button.new()
			eat.text = "Eat"
			eat.focus_mode = Control.FOCUS_NONE
			var pid_s := str(pid)
			eat.pressed.connect(func() -> void:
				player.eat_from_pouch(pid_s)
				refresh_requested.emit())
			prow.add_child(eat)
		bag.add_child(_rule())
	if eq.bag.is_empty():
		bag.add_child(_label("The backpack is empty. Gear can be found in chests, dens, and out in the cave.", UiStyle.F_SMALL, UiStyle.MUTED, 290))
	# Repun varusteet ovat kuvakkeita ruudukossa (kuvake näkyy aina: valmis kuva tai vektoripiirto); tiedot sivulaatikossa hiiren tai kohdistuksen alla, napsautus pukee
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	bag.add_child(grid)
	for id in eq.bag:
		var d: Dictionary = DataDB.equipment["items"][id]
		var tile := TipButton.new()
		tile.item_id = id
		tile.hint = "Click to equip"
		tile.theme_type_variation = &"DarkButton"
		tile.custom_minimum_size = Vector2(72, 72)
		tile.focus_mode = Control.FOCUS_ALL
		tile.tooltip_text = "%s (%s)" % [str(d["name"]), str(DataDB.equipment["slot_names"][d["slot"]])]
		var ic := ItemIcon.new(id, 60.0)
		ic.position = Vector2(6, 6)
		tile.add_child(ic)
		var item_id: String = id
		tile.mouse_entered.connect(func() -> void: _show_item(item_id))
		tile.focus_entered.connect(func() -> void: _show_item(item_id))
		tile.mouse_exited.connect(_show_bonuses)
		tile.pressed.connect(func() -> void:
			eq.equip(item_id)
			refresh_requested.emit())
		grid.add_child(tile)


var _detail: VBoxContainer


func _clear_detail() -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()


## Oletussisältö: varusteiden yhteenlasketut bonukset.
func _show_bonuses() -> void:
	if _detail == null or not is_instance_valid(_detail):
		return
	_clear_detail()
	var eq := GameState.run.equipment
	_detail.add_child(_label("Equipment bonuses", UiStyle.F_BODY, UiStyle.BRONZE.lightened(0.2)))
	var helps: Dictionary = DataDB.equipment.get("label_help", {})
	var any := false
	for k in DataDB.equipment["labels"]:
		var total := eq.modifier(k)
		if absf(total) < 0.0001:
			continue
		any = true
		var l := _label("%s  %s%s" % [DataDB.equipment["labels"][k], "+" if total > 0.0 else "−", _fmt(k, total)], UiStyle.F_BODY, UiStyle.GREEN if total > 0.0 else Color(0.9, 0.45, 0.3))
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = str(helps.get(k, ""))
		_detail.add_child(l)
	if not any:
		_detail.add_child(_label("No equipment worn.", UiStyle.F_SMALL, UiStyle.MUTED))
	_detail.add_child(_label("Hover over a backpack item to see its details.", UiStyle.F_SMALL, UiStyle.MUTED, 270))


## Hiiren alla olevan esineen tiedot sivulaatikossa.
func _show_item(id: String) -> void:
	if _detail == null or not is_instance_valid(_detail):
		return
	_clear_detail()
	var d: Dictionary = DataDB.equipment["items"][id]
	_detail.add_child(_label(str(d["name"]), UiStyle.F_SUB, _tier_color(id), 270))
	_detail.add_child(_label(str(DataDB.equipment["slot_names"][d["slot"]]), UiStyle.F_SMALL, UiStyle.MUTED))
	_detail.add_child(effects_flow(GameState.run.equipment, id, UiStyle.F_BODY, UiStyle.TEXT, 270.0))
	_detail.add_child(_label(str(d["desc"]), UiStyle.F_SMALL, UiStyle.MUTED, 270))
	_detail.add_child(_label("Click to equip.", UiStyle.F_SMALL, UiStyle.GOLD))


## Esineen vaikutukset omina teksteinään; jokaisen päällä hiiren vihje, joka selittää luvun merkityksen.
static func effects_flow(eq: Equipment, id: String, size: int, color: Color, width: float) -> Control:
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = width
	flow.add_theme_constant_override("h_separation", 18)
	flow.add_theme_constant_override("v_separation", 2)
	for p in eq.describe_parts(id):
		var l := Label.new()
		l.text = str(p["text"])
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", color)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = str(p["help"])
		flow.add_child(l)
	return flow


## Hahmonukke: 3D-esikatselu nykyisestä muodosta ja varustepaikat sen ympärillä.
func _doll() -> Control:
	var run := GameState.run
	var eq := run.equipment
	var root := Control.new()
	root.custom_minimum_size = Vector2(430, 470)
	var back := PanelContainer.new()
	back.theme_type_variation = &"Slot"
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.position = Vector2(105, 70)
	svc.size = Vector2(220, 330)
	root.add_child(svc)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(220, 330)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(_viewport)
	_setup_preview(run)
	var layout := {
		"head": Vector2(157, 4), "boots": Vector2(157, 376),
		"amulet": Vector2(8, 4), "hands": Vector2(8, 100), "ring1": Vector2(8, 196), "ring2": Vector2(8, 292),
		"weapon": Vector2(306, 4), "torso": Vector2(306, 100), "belt": Vector2(306, 196),
	}
	for slot in DataDB.equipment["slots"]:
		root.add_child(_slot_button(slot, layout.get(slot, Vector2.ZERO), eq))
	return root


func _slot_button(slot: String, pos: Vector2, eq: Equipment) -> Control:
	var b := TipButton.new()
	b.theme_type_variation = &"DarkButton"
	b.position = pos
	b.custom_minimum_size = Vector2(116, 92)
	b.size = Vector2(116, 92)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
	b.clip_text = false
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var slot_name := str(DataDB.equipment["slot_names"][slot])
	if eq.worn.has(slot):
		var id: String = eq.worn[slot]
		b.text = "\n\n\n%s" % str(DataDB.equipment["items"][id]["name"])
		var ic := ItemIcon.new(id, 44.0)
		ic.position = Vector2(36, 6)
		b.add_child(ic)
		var col := _tier_color(id)
		b.add_theme_color_override("font_color", col)
		b.item_id = id
		b.hint = "Click to unequip"
		b.tooltip_text = str(DataDB.equipment["items"][id]["name"])
		b.pressed.connect(func() -> void:
			eq.unequip(slot)
			refresh_requested.emit())
	else:
		b.text = "%s\n—" % slot_name
		b.add_theme_color_override("font_color", UiStyle.MUTED)
		b.tooltip_text = "Empty slot: %s" % slot_name
		b.disabled = false
	return b


func _setup_preview(run: RunState) -> void:
	if DisplayServer.get_name() == "headless":
		return  # ei piirtoa ilman ikkunaa (testit)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	_viewport.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.2
	_viewport.add_child(sun)
	var form: Dictionary = run.forms[run.form_id]
	var mid := str(form.get("model", ""))
	if mid != "" and DataDB.models.has(mid):
		# muodon oma malli sellaisenaan (ei goblin-rigin sävyä, hehkua tai osia)
		var em := EnemyModel.create(mid, Color.WHITE, 1.0)
		_viewport.add_child(em.root)
		em.root.rotation.y = PI + 0.35
		em.play("idle")
	else:
		var model := GoblinRig.create(Color.WHITE)
		_viewport.add_child(model)
		GoblinRig.apply_appearance(model, form["appearance"], Player.MODEL_SCALE)
		GoblinRig.set_posture(model, Posture.for_form(run.form_id), true)
		model.rotation.y = PI + 0.35
		var anim := GoblinRig.anim_player(model)
		if anim != null:
			anim.play("Idle")
	var cam := Camera3D.new()
	cam.fov = 34.0
	_viewport.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.62, 3.2), Vector3(0, 0.6, 0))
	cam.current = true


# --- Taidot --------------------------------------------------------------------------------------

func _build_skills() -> void:
	var run := GameState.run
	var sk := run.skills
	var prog := run.progression
	_cols = HBoxContainer.new()
	_cols.add_theme_constant_override("separation", 16)
	add_child(_cols)
	var left := _scroll(600, 470)
	left.add_child(_label("Mastery", UiStyle.F_SUB, UiStyle.GOLD))
	left.add_child(_label("Passive in use %d / %d   ·   Active in use %d / %d" % [sk.slots_used("passive"), sk.slot_limit("passive"), sk.slots_used("active"), sk.slot_limit("active")], UiStyle.F_SMALL, UiStyle.BRONZE))
	for id in sk.owned:
		var def: Dictionary = run.defs[id]
		var lvl := sk.level(id)
		var maxl := sk.max_level(id)
		var type_fi: String = {"active": "active", "passive": "passiivinen", "resistance": "vastustus"}[def["type"]]
		var card := _card(left)
		var top := HBoxContainer.new()
		top.add_child(SkillIcon.new(id, 48.0))
		var nm := _label(str(def["name"]), UiStyle.F_SUB, UiStyle.GOLD)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		top.add_theme_constant_override("separation", 16)
		if def.get("boon", false):
			top.add_child(_label("discovery", UiStyle.F_SMALL, UiStyle.MUTED))
		top.add_child(_label(type_fi, UiStyle.F_SMALL, UiStyle.MUTED))
		card.add_child(top)
		if not sk.is_permanent(id):
			var on := sk.is_equipped(id)
			var tog := Button.new()
			tog.text = "In use – click to disable" if on else "Enable"
			tog.disabled = not on and not sk.can_equip(id)
			tog.focus_mode = Control.FOCUS_NONE
			tog.pressed.connect(func() -> void:
				if on:
					sk.unequip(id)
				else:
					sk.equip(id)
				run.changed.emit()
				refresh_requested.emit())
			card.add_child(tog)
		var lv_row := HBoxContainer.new()
		lv_row.add_theme_constant_override("separation", 16)
		lv_row.add_child(_label(UiStyle.pips(mini(lvl, maxl), maxl), UiStyle.F_SMALL, UiStyle.BRONZE))
		lv_row.add_child(_label("%d / %d" % [lvl, maxl], UiStyle.F_SMALL, UiStyle.BRONZE))
		card.add_child(lv_row)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(0, 7)
		pb.show_percentage = false
		pb.max_value = maxf(sk.mastery_needed(id), 1.0)
		pb.value = 0.0 if lvl >= maxl else float(sk.owned[id]["mastery"])
		card.add_child(pb)
		card.add_child(_label(str(def["desc"]), UiStyle.F_SMALL, UiStyle.MUTED, 540))
		var eff := _effects_text(def, lvl)
		if eff != "":
			card.add_child(UiStyle.parts_row(eff, UiStyle.F_SMALL, UiStyle.GREEN, 540.0))
		if not def.get("boon", false) and lvl < maxl:
			var up := UiStyle.split_button("Advance to level %d" % (lvl + 1), "%d p" % run.upgrade_cost(id), not run.can_upgrade(id))
			up.focus_mode = Control.FOCUS_NONE
			up.pressed.connect(func() -> void:
				run.try_upgrade(id)
				refresh_requested.emit())
			card.add_child(up)
	var right := _scroll(380, 470)
	var merges := sk.merge_options()
	if not merges.is_empty():
		right.add_child(_label("Can be merged", UiStyle.F_SUB, UiStyle.GOLD))
		for mid in merges:
			var mdef: Dictionary = run.defs[mid]
			var mcard := _card(right)
			var srcs: Array = []
			for s in mdef["merge"]["from"]:
				srcs.append(str(run.defs[s]["name"]))
			mcard.add_child(_label("%s  (%s)" % [str(mdef["name"]), " + ".join(srcs)], UiStyle.F_BODY, UiStyle.GOLD, 340))
			mcard.add_child(_label(str(mdef["desc"]), UiStyle.F_SMALL, UiStyle.MUTED, 330))
			var mb := Button.new()
			mb.text = "Merge"
			mb.focus_mode = Control.FOCUS_NONE
			mb.pressed.connect(func() -> void:
				sk.merge(mid)
				run.changed.emit()
				refresh_requested.emit())
			mcard.add_child(mb)
	right.add_child(_label("Learnable", UiStyle.F_SUB, UiStyle.GOLD))
	var buyable := sk.buyable(run.ctx())
	if buyable.is_empty():
		right.add_child(_label("Nothing new to learn right now. More unlocks as you grow.", UiStyle.F_SMALL, UiStyle.MUTED, 340))
	for id in buyable:
		var def: Dictionary = run.defs[id]
		var cost := int(def["buy"]["cost"])
		var card := _card(right)
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 10)
		brow.add_child(SkillIcon.new(id, 40.0))
		var bn := _label(str(def["name"]), UiStyle.F_BODY, UiStyle.GOLD)
		bn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		brow.add_child(bn)
		card.add_child(brow)
		card.add_child(_label(str(def["desc"]), UiStyle.F_SMALL, UiStyle.MUTED, 330))
		var btn := UiStyle.split_button("Learn", "%d p" % cost, prog.skill_points < cost)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			run.try_buy(id)
			refresh_requested.emit())
		card.add_child(btn)


## Taidon nykyinen vaikutus tasolla lvl sanoin (passiiviset vaikutukset).
func _effects_text(def: Dictionary, lvl: int) -> String:
	var parts: Array = []
	var labels: Dictionary = DataDB.equipment["labels"]
	var pct: Array = DataDB.equipment["pct"]
	for k in def.get("effects", {}):
		if not labels.has(k):
			continue
		var v := float(def["effects"][k]) * lvl
		parts.append("%s %s%s" % [labels[k], "+" if v > 0.0 else "−", _fmt(k, v)])
	return "  ·  ".join(parts)


# --- Asetukset -----------------------------------------------------------------------------------

func _build_settings() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	for entry in [["master", "Volume"], ["sfx", "Effects"], ["ambient", "Ambience"], ["mouse_sens", "Mouse sensitivity"]]:
		var key: String = entry[0]
		grid.add_child(_label(entry[1], UiStyle.F_BODY, UiStyle.TEXT))
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 2.0 if key == "mouse_sens" else 1.0
		sl.step = 0.05
		sl.value = Settings.get_value(key)
		sl.custom_minimum_size = Vector2(320, 26)
		sl.focus_mode = Control.FOCUS_NONE
		var val := _label("%d %%" % int(round(sl.value * (50.0 if key == "mouse_sens" else 100.0))), 15, UiStyle.GOLD)
		sl.value_changed.connect(func(v: float) -> void: val.text = "%d %%" % int(round(v * (50.0 if key == "mouse_sens" else 100.0))))
		sl.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
		var holder := HBoxContainer.new()
		holder.add_theme_constant_override("separation", 12)
		holder.add_child(sl)
		holder.add_child(val)
		grid.add_child(holder)
	var fs := CheckBox.new()
	fs.text = "Fullscreen (F11)"
	fs.button_pressed = Settings.get_value("fullscreen") >= 0.5
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", 1.0 if on else 0.0))
	add_child(fs)
	add_child(_rule())
	add_child(_label("Controls", UiStyle.F_SUB, UiStyle.GOLD))
	var ksc := ScrollContainer.new()
	ksc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ksc.custom_minimum_size = Vector2(0, 250)
	ksc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var kl := KeybindList.new(2)
	kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ksc.add_child(kl)
	add_child(ksc)


## Vaikutusluku sanoin: prosentteina tai kokonaislukuna (pienet arvot desimaalilla).
func _fmt(key: String, v: float) -> String:
	if key in DataDB.equipment["pct"]:
		return "%d %%" % int(round(absf(v) * 100.0))
	if absf(v) < 1.0:
		return "%.1f" % absf(v)
	return "%d" % int(round(absf(v)))
