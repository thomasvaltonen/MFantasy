extends GutTest
## Käyttöliittymän asettelu: HUD:n lohkot eivät mene päällekkäin eivätkä ulos ruudulta eri resoluutioilla ja kun kaikki valinnaiset osat ovat näkyvissä.

const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440)]

var room: Node3D
var hud: Hud


## Maailma rakennetaan kerran tiedostoa kohden (testit eivät muuta sitä pysyvästi).
func after_all() -> void:
	if room != null:
		room.queue_free()
		room = null
	get_tree().paused = false


func before_all() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 3:
		await get_tree().physics_frame
	hud = room.hud
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()


func after_each() -> void:
	get_window().size = Vector2i(1600, 900)


## Näytetään kaikki valinnaiset HUD-osat yhtä aikaa (pahin tapaus).
func _show_everything() -> void:
	hud._boss_panel.visible = true
	hud._boss_name.text = "Paikkamerkki"
	hud._target_panel.visible = true
	hud._target_name.text = "Paikkamerkki"
	hud._appraise_panel.visible = true
	hud._prompt.text = "[E] Paikkamerkkikehote"
	for i in 8:
		Events.message.emit("[Paikkamerkkiviesti %d: pidempi järjestelmäviesti, joka voi rivittyä usealle riville.]" % i, "highlight" if i % 3 == 0 else "info")
	hud._on_appraisal_report(["Paikkamerkki", "Rivi 1", "Rivi 2", "Pitkä rivi, joka rivittyy usealle riville ja on leveä kuten oikea arviointitulos voisi olla."])
	hud._update_hotbar()
	hud.set_process(false)   # estetään kehotteen ja lohkojen nollaus testin aikana
	hud._apply_modal_visibility()


func test_hud_blocks_do_not_overlap_at_any_resolution() -> void:
	_show_everything()
	for res in RESOLUTIONS:
		get_window().size = res
		for _i in 4:
			await get_tree().process_frame
		var blocks := UiLayout.hud_blocks(hud)
		assert_gte(blocks.size(), 4, "HUD:n lohkot löytyvät (%d)" % blocks.size())
		var vp: Rect2 = hud._root.get_viewport_rect()
		var probs := UiLayout.problems(blocks, vp)
		assert_eq(probs.size(), 0, "%dx%d: %s" % [res.x, res.y, str(probs)])


func test_modals_fit_screen_and_hide_hud_blocks() -> void:
	for res in RESOLUTIONS:
		get_window().size = res
		for _i in 3:
			await get_tree().process_frame
		var vp: Rect2 = hud._root.get_viewport_rect()
		# hahmovalikko kolmella välilehdellä
		for tab in ["inv", "skills", "settings"]:
			hud._menu_tab = tab
			hud._set_menu(true)
			for _i in 3:
				await get_tree().process_frame
			hud._apply_modal_visibility()
			var blocks := UiLayout.modal_rects(hud)
			blocks.merge(UiLayout.hud_blocks(hud))
			assert_true(blocks.has("menu"), "valikko näkyvissä")
			var probs := UiLayout.problems(blocks, vp)
			assert_eq(probs.size(), 0, "%dx%d valikko %s: %s" % [res.x, res.y, tab, str(probs)])
			hud._set_menu(false)
		# taukovalikko
		hud._toggle_pause()
		for _i in 3:
			await get_tree().process_frame
		hud._apply_modal_visibility()
		var pb := UiLayout.modal_rects(hud)
		pb.merge(UiLayout.hud_blocks(hud))
		var pp := UiLayout.problems(pb, vp)
		assert_eq(pp.size(), 0, "%dx%d tauko: %s" % [res.x, res.y, str(pp)])
		hud._close_pause()
		get_tree().paused = false
