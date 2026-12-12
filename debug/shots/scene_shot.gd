extends Node
## Kehittäjätyökalu: käynnistää kohtauksen ja ottaa kuvia. Käyttö: godot --path . debug/shots/scene_shot.tscn -- <kohtaus> <kuvapohja> <sekunti1,sekunti2,...>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene: Node = (load(args[0]) as PackedScene).instantiate()
	add_child(scene)
	var start := Time.get_ticks_msec()
	var i := 0
	for s in (args[2] as String).split(","):
		var target := float(s)
		while (Time.get_ticks_msec() - start) / 1000.0 < target:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%d.png" % [args[1], i]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [args[1], i])
		i += 1
	get_tree().quit()
