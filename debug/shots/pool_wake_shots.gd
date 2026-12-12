extends Node
## Kehittäjätyökalu: kuvat intron herätysosasta (allas, uinti reunalle, nousu) annetuilla hetkillä: godot --path . debug/shots/pool_wake_shots.tscn -- <etuliite> <aika,aika,...>
var _w: World


func _ready() -> void:
	Intro.prologue_enabled = false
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
	for ts in a[1].split(","):
		_w.intro._t = float(ts)
		for _i in 8:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%s.png" % [a[0], ts]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], ts])
	get_tree().quit()
