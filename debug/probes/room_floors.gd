extends Node
## Kehittäjätyökalu: tilojen todellinen lattiakorkeus luolan SDF:stä (mediaani viidestä pisteestä salin keskeltä). Käyttö: godot --headless --path . debug/probes/room_floors.tscn -- r2
func _ready() -> void:
	var rid: String = OS.get_cmdline_user_args()[0]
	var def := DataDB.region_def(rid)
	var sdf := CaveSdf.new(def["cave"])
	var out := {}
	for k in def["spaces"]:
		var h: Array = def["spaces"][k]["hall"]
		var ys: Array = []
		for o in [Vector2.ZERO, Vector2(0.45, 0), Vector2(-0.45, 0), Vector2(0, 0.45), Vector2(0, -0.45)]:
			var p := Vector3(float(h[0]) + o.x * float(h[3]), float(h[1]), float(h[2]) + o.y * float(h[4]))
			while sdf.air(p) < 0.0 and p.y > float(h[1]) - 14.0:   # air() < 0 = ilmaa
				p.y -= 0.1
			ys.append(snappedf(p.y, 0.1))
		ys.sort()
		out[k] = ys[2]
	print("FLOORS ", JSON.stringify(out))
	get_tree().quit()
