extends Node
func _ready() -> void:
	var def: Dictionary = DataDB.region_def("r1")
	var probe: Dictionary = def["cave"].duplicate(true)
	probe["basins"] = []
	var flat := CaveSdf.new(probe)
	var sdf := CaveSdf.new(def["cave"])
	var b: Dictionary = def["cave"]["basins"][2]
	var c: Array = b["center"]
	var y := float(b["y"])
	for k in 8:
		var a := TAU * float(k) / 8.0
		var line := ""
		for s in range(0, 8):
			var d := 4.0 * float(s) / 8.0
			line += " %.2f/%.2f" % [sdf.floor_y(c[0] + cos(a) * d, c[1] + sin(a) * d, y + 3.0, y - 3.0, 0.05), flat.floor_y(c[0] + cos(a) * d, c[1] + sin(a) * d, y + 3.0, y - 3.0, 0.05)]
		print("POOL k=", k, line)
	print("POOL basin ", b)
	get_tree().quit()
