extends Node
## Kehittäjätyökalu: kuvakaappaukset jokaisesta UI-näkymästä neljällä resoluutiolla (paikkamerkkisisältö) kansioon debug/output/ui_options/layout/
## ja asettelutarkistus (päällekkäisyydet, ruudun ulkopuolelle meno). Käyttö: godot --path . debug/shots/ui_layout.tscn

const OUT := "res://debug/output/ui_options/layout/"
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440)]

var _problems: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var hud: Hud = w.hud
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	var run := GameState.run
	var forms_backup: Dictionary = run.forms
	for res in RESOLUTIONS:
		get_window().size = res
		await _frames(4)
		var tag := "%dx%d" % [res.x, res.y]
		# HUD pahimmassa tapauksessa
		hud._boss_panel.visible = true
		hud._boss_name.text = "Paikkamerkki"
		hud._target_panel.visible = true
		hud._target_name.text = "Paikkamerkki"
		hud._prompt.text = "[E] Paikkamerkkikehote"
		for i in 8:
			Events.message.emit("[Paikkamerkkiviesti %d: pidempi järjestelmäviesti, joka voi rivittyä.]" % i, "highlight" if i % 3 == 0 else "info")
		hud._on_appraisal_report(["Paikkamerkki", "Rivi 1", "Rivi 2"])
		await _frames(3)
		await _shot(tag, "hud", hud, UiLayout.hud_blocks(hud))
		hud._boss_panel.visible = false
		hud._target_panel.visible = false
		hud._appraise_panel.visible = false
		# Tab-valikko
		for tab in ["inv", "skills", "settings"]:
			hud._menu_tab = tab
			hud._set_menu(true)
			await _frames(3)
			await _shot(tag, "valikko_" + tab, hud, UiLayout.modal_rects(hud))
			hud._set_menu(false)
		# taukovalikko
		hud._toggle_pause()
		await _frames(3)
		await _shot(tag, "tauko", hud, UiLayout.modal_rects(hud))
		hud._close_pause()
		# loot
		var box := LootChest.new()
		box.region_id = "r1"
		box.world_id = -999
		box.label = "Paikkamerkki-arkku"
		box._local_contents = [{"kind": "item", "id": "mineral", "count": 2}, {"kind": "key", "id": "map"}]
		w.add_child(box)
		hud._open_loot(box)
		await _frames(3)
		await _shot(tag, "loot", hud, UiLayout.modal_rects(hud))
		hud._close_loot()
		box.queue_free()
		# kartta
		hud.debug_map_def = {"name": "Paikkamerkkialue", "cave": {"bounds": {"min": [-40, 0, -40], "max": [40, 30, 40]}, "halls": [{"center": [-20, 10, -10], "radii": [9, 4, 7]}, {"center": [12, 10, 5], "radii": [11, 4, 9]}], "tubes": [{"points": [[-20, 10, -10], [12, 10, 5]], "radius": [2.5, 2.5]}], "pits": [], "solids": []}}
		hud._toggle_map()
		await _frames(3)
		await _shot(tag, "kartta", hud, UiLayout.modal_rects(hud))
		hud._toggle_map()
		hud.debug_map_def = {}
		# evoluutio (paikkamuodot)
		run.progression.xp = 1.0e9
		run.forms = {run.form_id: forms_backup[run.form_id], "x1": {"name": "Muoto A", "desc": "Paikkamerkki.", "from": [run.form_id], "conditions": {}, "bonus": {"attack": 3}, "skills": [], "level_cap": 20}, "x2": {"name": "Muoto B", "desc": "Paikkamerkki.", "from": [run.form_id], "conditions": {}, "bonus": {"speed": 2}, "skills": [], "level_cap": 20}}
		hud._set_evo(true)
		await _frames(3)
		await _shot(tag, "evoluutio", hud, UiLayout.modal_rects(hud))
		hud._set_evo(false)
		run.forms = forms_backup
	print("ASETTELUONGELMIA: ", _problems.size())
	for p in _problems:
		print("  ", p)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(tag: String, view: String, hud: Hud, blocks: Dictionary) -> void:
	var vp := hud._root.get_viewport_rect()
	for p in UiLayout.problems(blocks, vp):
		_problems.append("%s %s: %s" % [tag, view, p])
	await _frames(2)
	DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path(OUT + "%s_%s.png" % [tag, view])).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "%s_%s.png" % [tag, view]))
