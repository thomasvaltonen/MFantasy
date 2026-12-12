extends Node
## Kehittäjätyökalu: irralliset kallionpalaset alueilla (luolan pinnan verkon yhtenäiset osat). Käyttö: godot --headless --path . debug/probes/island_check.tscn -- r2 r5 r6
func _ready() -> void:
	for rid in OS.get_cmdline_user_args():
		var d: Dictionary = DataDB.region_def(rid)
		var sdf := CaveSdf.new(d["cave"])
		var t := Time.get_ticks_msec()
		var chunks: Array = CaveGen.generate(sdf, float(d["cave"].get("cell", 0.7)), int(d["cave"].get("chunk", 16)))
		var t1 := Time.get_ticks_msec()
		var isl := CaveIslands.find(chunks)
		print("ISLANDS %s: %d irrallista osaa (verkko %d ms, haku %d ms)" % [rid, isl.size(), t1 - t, Time.get_ticks_msec() - t1])
		isl.sort_custom(func(a, b): return a["verts"] > b["verts"])
		for k in mini(isl.size(), 30):
			var c: Dictionary = isl[k]
			print("ISLANDS   %s pisteitä %d, keskipiste %s, koko %s" % [rid, c["verts"], (c["center"] as Vector3).snapped(Vector3.ONE * 0.1), (c["size"] as Vector3).snapped(Vector3.ONE * 0.1)])
	get_tree().quit()
