extends Control
## Developer tool: screenshot of the dialogue window. Usage: godot --path . debug/shots/dialogue_shot.tscn -- <png>
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	await get_tree().create_timer(0.5).timeout
	GameState.new_world(5)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	DialoguePanel.open(self, "ember_scout")
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(str(a[0] if a.size() > 0 else "user://dialogue.png").get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0] if a.size() > 0 else "user://dialogue.png")
	get_tree().paused = false
	get_tree().quit()
