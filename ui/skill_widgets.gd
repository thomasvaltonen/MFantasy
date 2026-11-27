class_name SkillWidgets
extends RefCounted
## Taitonäkymien (SkillsView, MergeView) yhteiset osat: tekstit, laatikot, taitoruudut ja yhdistämisreseptit. Tyyli tulee teemasta (noir).

const TYPE_NAMES := {"active": "Active", "passive": "Passive", "resistance": "Resistance"}


static func label(text: String, size := UiStyle.F_BODY, color := UiStyle.TEXT, wrap := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap
	return l


static func heading(text: String, note := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var t := label(text, UiStyle.F_SUB, UiStyle.GOLD)
	t.add_theme_font_override("font", Noir.caps_font(2, 600))
	row.add_child(t)
	if note != "":
		var n := label(note, UiStyle.F_BODY, UiStyle.MUTED)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
	return row


## Pieni riippulukko opittavan taidon kuvan päälle.
class Lock extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var body := Rect2(c.x - 9, c.y - 2, 18, 14)
		draw_circle(c + Vector2(0, 2), 15.0, Color(0, 0, 0, 0.55))
		draw_arc(Vector2(c.x, c.y - 2), 6.0, PI, TAU, 12, Noir.SEL, 2.5)
		draw_rect(body, Noir.SEL)
		draw_circle(Vector2(c.x, c.y + 4), 2.0, Color(0.1, 0.08, 0.05))


## Kehystetty laatikko; palauttaa sen sisällön pystylaatikon (kehys on paluuarvon vanhempi).
static func box(parent: Control, variation := &"Card") -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = variation
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	return v


## Vierityslaatikko, joka täyttää jäljellä olevan tilan; palauttaa sisällön.
static func scroller(parent: Control, content: Container) -> Container:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	parent.add_child(sc)
	return content


## Kehystetty painike (sama viistetty ruutu kuin varustepaikoilla); valittuna hiillosreuna.
static func framed_button(text := "", selected := false) -> Button:
	var b := Button.new()
	b.theme_type_variation = &"DarkButton"
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if selected:
		var hot := Noir.make_theme().get_stylebox("hover", "DarkButton")
		b.add_theme_stylebox_override("normal", hot)
		b.add_theme_color_override("font_color", Noir.SEL)
	return b


## Taitoruutu: ikoni kehyksessä ja tason numero alareunassa. Tyhjä tunnus = tyhjä paikka (+).
static func slot(id: String, size: float, level := 0, selected := false) -> Button:
	var b := framed_button("", selected)
	b.custom_minimum_size = Vector2(size, size)
	if id == "":
		b.text = "+"
		b.add_theme_font_size_override("font_size", int(size * 0.42))
		b.add_theme_color_override("font_color", UiStyle.MUTED)
		return b
	var icon := SkillIcon.new(id, size - 12.0)
	icon.position = Vector2(6, 6)
	b.add_child(icon)
	if level > 0:
		var badge := PanelContainer.new()
		badge.theme_type_variation = &"Slot"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.custom_minimum_size = Vector2(26, 18)
		badge.position = Vector2(size - 28.0, size - 20.0)
		var n := label(str(level), UiStyle.F_SMALL, Noir.SEL)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_child(n)
		b.add_child(badge)
	return b


## Resepti = yhdistetty taito, jonka lähteissä `id` on. Palauttaa yhdistettyjen taitojen tunnukset, joita pelaaja ei vielä omista.
static func recipes_using(run: RunState, id: String) -> Array:
	var out: Array = []
	for rid in run.defs:
		var m: Variant = run.defs[rid].get("merge")
		if m is Dictionary and id in m["from"] and not run.skills.owns(rid):
			out.append(rid)
	return out


## Resepti näytetään kokonaan vain, kun pelaaja omistaa kaikki lähteet (muuten tulos ja puuttuva lähde pysyvät salassa).
static func recipe_known(run: RunState, rid: String) -> bool:
	for src in run.defs[rid]["merge"]["from"]:
		if not run.skills.owns(src):
			return false
	return true


## Yhdistämismerkki "M": hiillos, kun yhdistäminen on mahdollista nyt; himmeä, kun taito kuuluu reseptiin. null, jos ei kumpaakaan.
static func merge_badge(run: RunState, id: String) -> Control:
	var uses := recipes_using(run, id)
	if uses.is_empty():
		return null
	var ready := false
	var options := run.skills.merge_options()
	for rid in uses:
		if rid in options:
			ready = true
	var l := label("M", UiStyle.F_SMALL, Noir.ACCENT if ready else UiStyle.MUTED)
	l.add_theme_font_override("font", Noir.caps_font(1, 700))
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	return l


## Taidon nykyinen passiivinen vaikutus tasolla lvl sanoin.
static func effects_text(def: Dictionary, lvl: int) -> String:
	var parts: Array = []
	var labels: Dictionary = DataDB.equipment["labels"]
	for k in def.get("effects", {}):
		if not labels.has(k):
			continue
		var v := float(def["effects"][k]) * lvl
		var amount := "%d %%" % int(round(absf(v) * 100.0)) if k in DataDB.equipment["pct"] else ("%.1f" % absf(v) if absf(v) < 1.0 else "%d" % int(round(absf(v))))
		parts.append("%s %s%s" % [labels[k], "+" if v > 0.0 else "−", amount])
	return "  ·  ".join(parts)
