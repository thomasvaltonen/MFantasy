extends SceneTree
## Näkymäkohteen näkyvyys sisäänkäynniltä: tulostaa estetyt pisteet. Käyttö: godot --headless --path . -s debug/probes/space_los.gd -- r1 J O
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/regions.json"))["regions"][a[0]]
	var sdf := CaveSdf.new(def["cave"])
	for i in range(1, a.size()):
		var s: Dictionary = def["spaces"][a[i]]
		var e: Array = s["entrance"]["pos"]
		var f: Array = s["main"]["focus"]
		var from := Vector3(e[0], e[1] + 1.3, e[2])
		var to := Vector3(f[0], f[1], f[2])
		var out := []
		for k in 41:
			var p := from.lerp(to, float(k) / 40.0)
			if sdf.air(p) > 0.0:
				out.append("%d(%.1f,%.1f,%.1f)" % [k, p.x, p.y, p.z])
		print(a[i], " ent=", e, " focus=", f, " hall=", s["hall"], " blocked=", out)
	quit()
