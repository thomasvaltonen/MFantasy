extends Node
## Kehittäjätyökalu: kuvat pelaajan uintialoituksesta sarjakuvan jälkeen: godot --path . debug/shots/swim_start_shots.tscn -- <etuliite> <aika,aika,...>   (sekunteja ohjauksen alusta)
var _w: World


func _ready() -> void:
	GameState.new_world(7)
	GameState.intro_pending = true
	GameState.autosave_enabled = false
	_w = load("res://world/world.tscn").instantiate()
	add_child(_w)


func _process(_d: float) -> void:
	if _w.intro != null and _w._build_done and not has_meta("go"):
		set_meta("go", true)
		_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var pro: Node = _w.intro._pro
	pro.t = pro.length - 0.05
	while not _w._handed_over:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	for ts in a[1].split(","):
		while float(Time.get_ticks_msec() - t0) / 1000.0 < float(ts):
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%s.png" % [a[0], ts]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], ts])
		print("SHOT ", ts, " y=", _w.player.global_position.y, " swimming=", _w.player.swimming)
	get_tree().quit()
