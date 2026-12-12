extends Node
## Kehittäjätyökalu: kartan kuvat oikealla aluedatalla (alueen kartta, yleiskartta, toinen alue).
## Käyttö: tools\godot.cmd --path . debug/shots/map_shots.tscn -- <leveys> <korkeus> <kansio>   (ikkunallinen)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	var size := Vector2i(int(a[0]) if a.size() > 0 else 1920, int(a[1]) if a.size() > 1 else 1080)
	var out: String = a[2] if a.size() > 2 else "res://debug/output/ui_shots/"
	if not out.ends_with("/"):
		out += "/"
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = size
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	for rid in ["r1", "r2", "r3", "r4"]:
		GameState.world.region(rid)["visited"] = true
	w.hud.player = w.player
	GameState.world.flags["map"] = true
	w.hud._toggle_map()
	await get_tree().create_timer(0.6).timeout
	await _shot(out + "map_region")
	var ms := w.hud._map.find_children("*", "MapScreen", true, false)[0] as MapScreen
	ms.select(MapScreen.TAB_OVERVIEW)
	await get_tree().create_timer(0.6).timeout
	await _shot(out + "map_overview")
	ms.select("r2")
	await get_tree().create_timer(0.6).timeout
	await _shot(out + "map_r2")
	ms.select("r4")
	await get_tree().create_timer(0.6).timeout
	await _shot(out + "map_r4")
	get_tree().quit()


func _shot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path(path + ".png")).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path + ".png"))
	print("kuva ", path)
