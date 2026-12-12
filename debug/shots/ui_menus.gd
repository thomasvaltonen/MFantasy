extends Node
## Kehittäjätyökalu: kuvat pelaajavalikosta (otsikkolaatikko) ja Pelaa-valikon maailmalaatikoista (hover, muokkaus) kansioon debug/output/ui_options/final/.
const OUT := "res://debug/output/ui_options/final/"


func _shot(n: String) -> void:
	await get_tree().create_timer(0.4).timeout
	DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path(OUT + n + ".png")).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + n + ".png"))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1600, 900)
	var s: StartScreen = load("res://ui/start_screen.tscn").instantiate()
	add_child(s)
	await get_tree().create_timer(1.0).timeout
	s._show_play()
	await get_tree().create_timer(0.3).timeout
	var rows := s._panel.find_children("*", "PanelContainer", true, false).filter(func(n: Node) -> bool: return n is WorldRow)
	if not rows.is_empty():
		(rows[0] as WorldRow)._set_hover(true)
	await _shot("maailmalista_hover")
	if not rows.is_empty():
		(rows[0] as WorldRow).begin_edit()
	await _shot("maailmalista_muokkaus")
	s.queue_free()
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(4.0).timeout
	w.hud._toggle_menu()
	await _shot("pelaajavalikko")
	get_tree().quit()
