extends Node
## Kehittäjätyökalu: kuvat sarjakuva-alkuosasta annetuilla hetkillä. Käyttö: godot --path . debug/shots/panels_shots.tscn -- <etuliite> <aika,aika,...>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1280, 720)
	var p := IntroPanels.new()
	add_child(p)
	await get_tree().process_frame
	for ts in a[1].split(","):
		p.t = float(ts)
		p.set_process(false)
		p._update()
		for _i in 4:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%s.png" % [a[0], ts]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[0], ts])
	get_tree().quit()
