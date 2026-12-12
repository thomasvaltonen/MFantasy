extends Node
## Kehittäjätyökalu: kuva latausnäytöstä. Käyttö: godot --path . debug/shots/loading_shot.tscn -- <kuva> [kuvan numero]
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ls := LoadingScreen.show_on(self)
	for _i in 40:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	DirAccess.make_dir_recursive_absolute(str(args[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
