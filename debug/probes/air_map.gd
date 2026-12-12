extends Node
## Developer tool: ASCII map of open air (# = rock, . = open) around a point at several heights. Usage: godot --headless --path . debug/probes/air_map.tscn -- <region> <x> <z> [half_size] [y1,y2,..]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rid := a[0]
	var cx := float(a[1])
	var cz := float(a[2])
	var half := float(a[3]) if a.size() > 3 else 14.0
	var ys: PackedStringArray = (a[4] if a.size() > 4 else "7,9.5").split(",")
	var def := DataDB.region_def(rid)
	var sdf := CaveSdf.new(def["cave"])
	for ys_s in ys:
		var y := float(ys_s)
		print("--- y=%.1f (x across, z down; origin %.0f,%.0f) ---" % [y, cx, cz])
		var z := cz - half
		while z <= cz + half:
			var line := ""
			var x := cx - half
			while x <= cx + half:
				line += "." if sdf.air(Vector3(x, y, z)) < 0.0 else "#"
				x += 1.0
			print("z%4.0f %s" % [z, line])
			z += 1.0
	get_tree().quit()
