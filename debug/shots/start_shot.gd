extends Node
## Kehittäjätyökalu: kuvat aloitusnäytöstä eri hetkinä. Käyttö: godot --path . debug/shots/start_shot.tscn -- <kuvan alku>
func _ready() -> void:
	GameState.new_world(4321)
	var ss: Node = load("res://ui/start_screen.tscn").instantiate()
	add_child(ss)
	var base := OS.get_cmdline_user_args()[0]
	for i in 4:
		await get_tree().create_timer(3.5).timeout
		DirAccess.make_dir_recursive_absolute(str("%s_%d.png" % [base, i]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [base, i])
	get_tree().quit()
