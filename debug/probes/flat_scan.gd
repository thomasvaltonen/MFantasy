extends Node
## Tasaisten lattiakohtien haku alueelta. Käyttö: godot --headless --path . debug/probes/flat_scan.tscn -- r1 cx cz radius
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regions.json"))["regions"][a[0]]
	var sdf := CaveSdf.new(def["cave"])
	var cx := float(a[1]); var cz := float(a[2]); var r := float(a[3])
	var n := 0; var tot := 0
	var x := cx - r
	while x <= cx + r:
		var z := cz - r
		while z <= cz + r:
			var y := sdf.floor_y(x, z, minf(sdf.bounds_max.y - 1.0, 40.0), sdf.bounds_min.y)
			if y != -INF:
				tot += 1
				if RegionGen.is_flat(sdf, Vector3(x, y, z)):
					n += 1
					if n <= 12: print("tasainen ", x, " ", z, " y=", y)
			z += 1.0
		x += 1.0
	print("tasaisia ", n, " / lattiapisteitä ", tot)
	get_tree().quit()
