extends Node
## Kehittäjätyökalu: intron alkuosan kuvat. Käyttö: godot --path . debug/shots/prologue_shots.tscn -- <etuliite> [ajat pilkulla]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var times: PackedStringArray = (a[1] if a.size() > 1 else "3,8,12,16,20,22,24.6,27,29.6,30.3,32,35,38.6,39.4").split(",")
	var pro := IntroPrologue.new()
	pro.muted = true
	add_child(pro)
	var last := 0.0
	for ts in times:
		var target := float(ts)
		while pro.t < target:
			await get_tree().process_frame
			pro.t = minf(pro.t + 1.0 / 30.0, target)
			pro._update(0.0)
		for _i in 3:
			await get_tree().process_frame
		DirAccess.make_dir_recursive_absolute(str("%s_%04.1f.png" % [a[0], target]).get_base_dir())   # output folders under debug/output are created on demand
		get_viewport().get_texture().get_image().save_png("%s_%04.1f.png" % [a[0], target])
		last = target
	get_tree().quit()
