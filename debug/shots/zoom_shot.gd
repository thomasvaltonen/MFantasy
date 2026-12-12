extends Node
## Kehittäjätyökalu: kuvat normaalista ja zoomatusta kuvasta pelaajan kuvakulmasta. Käyttö: godot --path . debug/shots/zoom_shot.tscn -- <kuvan-etuliite>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(7)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 6:
		await get_tree().physics_frame
	var reg: Region = w.get("region")
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var p := get_tree().get_first_node_in_group("player") as Player
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).queue_free()
	p._pitch = -0.05
	for _i in 60:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str("%s_normal.png" % a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png("%s_normal.png" % a[0])
	Input.action_press("zoom")
	for _i in 90:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str("%s_zoom.png" % a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png("%s_zoom.png" % a[0])
	Input.action_release("zoom")
	get_tree().quit()
