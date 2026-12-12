extends Node
## Developer tool: the Whisper of the Mad Tower (world/tower_whisper.gd). Loads r5 with the player at the tower foot, raises the whisper and
## prints how it rises and falls; windowed, it saves the player's view every few seconds into <folder>.
## godot [--headless] --path . debug/probes/whisper_probe.tscn -- [<folder>]

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else ""
	GameState.new_world(4321)
	GameState.world.current_region = "r5"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 120:
		await get_tree().physics_frame
	var reg: Region = room.region
	var w := reg.get_node_or_null("TowerWhisper") as TowerWhisper
	if w == null:
		print("NO WHISPER")
		get_tree().quit()
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	player.immortal = true
	var foot := reg.floor_physical(0.0, -24.0, 9.5)
	player.global_position = foot + Vector3.UP * 0.2
	print("WHISPER foot ", foot)
	var t := 0.0
	for k in 20:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		print("  %4.0f s  level %.2f  rate %.3f  phantoms %d" % [t, w.level, w._rate(), w._phantoms.size()])
	w.level = 0.75
	if _out != "" and DisplayServer.get_name() != "headless":
		DirAccess.make_dir_recursive_absolute(_out)
	for k in 8:
		await get_tree().create_timer(2.5).timeout
		print("  forced  level %.2f  phantoms %d" % [w.level, w._phantoms.size()])
		if _out != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out + "/whisper_%d.png" % k)
	get_tree().quit()
