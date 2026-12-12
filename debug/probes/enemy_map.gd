extends Node
## Kehittäjätyökalu: pelin oma aluekartta (MapView, koko luola näkyvissä) ja siihen merkittynä alueen viholliset ilman nimiä.
## Käyttö: tools\godot.cmd --path . debug/probes/enemy_map.tscn -- <alue> <kuvan polku.png>   (ikkunallinen)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rid: String = a[0] if a.size() > 0 else "r2"
	var out: String = a[1] if a.size() > 1 else "res://debug/output/maps/%s_game_map.png" % rid
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1500, 1100)
	await get_tree().process_frame
	var def: Dictionary = DataDB.region_def(rid)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var mv := MapView.new()
	mv.set_anchors_preset(Control.PRESET_FULL_RECT)
	mv.def = def
	mv.show_player = false
	add_child(mv)
	for t in def.get("transitions", []):
		mv.gates.append({"pos": Vector2(float(t["pos"][0]), float(t["pos"][1])), "open": true, "label": str(DataDB.region_def(str(t["to"])).get("name", t["to"]))})
	await get_tree().process_frame
	await get_tree().process_frame
	var art: CaveMapArt = mv._art
	var ov := Control.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ov)
	var marks: Array = []   # {p: Vector2, kind, size, label}
	var tribe: Dictionary = {}
	var tj: Dictionary = DataDB.tribes.get("tribes", {}).get(rid, {}) if "tribes" in DataDB else {}
	for w in def.get("wanderers", []):
		marks.append({"p": Vector2(w["pos"][0], w["pos"][1]), "kind": "wander", "sp": w["species"], "label": str(w["id"]), "route": w.get("route", [])})
	for n in def.get("nests", []):
		marks.append({"p": Vector2(n["pos"][0], n["pos"][-1]), "kind": "nest", "sp": n["species"], "label": "nest x%d" % int(n.get("start", 0))})
	for g in def.get("giants", []):
		marks.append({"p": Vector2(g["pos"][0], g["pos"][1]), "kind": "giant", "sp": g["species"], "label": "giant"})
	for s in def.get("sentinels", []):
		marks.append({"p": Vector2(s["pos"][0], s["pos"][1]), "kind": "sentinel", "sp": s["species"], "label": "sentinel"})
	var tr: Dictionary = {}
	var f := FileAccess.open("res://data/tribes.json", FileAccess.READ)
	if f != null:
		tr = JSON.parse_string(f.get_as_text()).get("tribes", {}).get(rid, {})
	for tid in tr:
		var t: Dictionary = tr[tid]
		var chambers: Array = (t.get("chambers", []) as Array).duplicate()
		chambers.append({"space": t.get("inner", ""), "role": "core", "members": t.get("inner_members", [])})
		for c in chambers:
			var sp: Dictionary = def.get("spaces", {}).get(str(c["space"]), {})
			if sp.is_empty():
				continue
			var n := 0
			var big := "small"
			for m in c["members"]:
				n += int(m["count"])
				var sc := str(DataDB.monsters.get(m["species"], {}).get("size_class", "small"))
				if sc == "large" or sc == "giant":
					big = sc
			marks.append({"p": Vector2(sp["hall"][0], sp["hall"][2]), "kind": "tribe", "sp": "", "size": big, "label": "tribe %s x%d" % [c["role"], n]})
	ov.draw.connect(func() -> void:
		var font := ThemeDB.fallback_font
		for m in marks:
			var p: Vector2 = art.world_to_local(m["p"])
			var sz := str(m.get("size", DataDB.monsters.get(m["sp"], {}).get("size_class", "small")))
			var col := Color(0.4, 0.85, 0.4)
			if sz == "large": col = Color(0.95, 0.3, 0.25)
			elif sz == "giant": col = Color(0.75, 0.35, 0.95)
			elif sz == "medium": col = Color(1, 0.75, 0.2)
			if m["kind"] == "wander":
				var prev := p
				for r in m["route"]:
					var q: Vector2 = art.world_to_local(Vector2(r[0], r[1]))
					ov.draw_dashed_line(prev, q, Color(1, 1, 1, 0.45), 1.5, 5.0)
					prev = q
				ov.draw_circle(p, 6.0, col)
			elif m["kind"] == "nest":
				ov.draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), col)
			elif m["kind"] == "tribe":
				ov.draw_rect(Rect2(p - Vector2(3, 9), Vector2(6, 18)), col)
				ov.draw_rect(Rect2(p - Vector2(9, 3), Vector2(18, 6)), col)
			else:
				ov.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11), p + Vector2(10, 8), p + Vector2(-10, 8)]), col)
			ov.draw_arc(p, 8.0, 0, TAU, 16, Color(0, 0, 0, 0.8), 1.5)
			ov.draw_string(font, p + Vector2(9, -7), str(m["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1))
	)
	ov.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path(out)).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out))
	print("kuva ", out)
	get_tree().quit()
