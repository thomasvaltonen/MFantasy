extends Node
## Alkunäytön kameran reitin tarkistus: tulostaa lähimmät kohdat kiveen. Käyttö: godot --headless --path . debug/probes/route_probe.tscn
func _ready() -> void:
	var def := DataDB.region_def(str(DataDB.regions["start_region"]))
	var pts := StartScreen.camera_route_points(def)
	var sdf := CaveSdf.new(def["cave"])
	for i in pts.size():
		var p: Vector3 = pts[i]
		print("PISTE ", i, " ", p, " vapaa=", snappedf(-float(sdf.air(p)), 0.01))
	pts = StartScreen.refine_points(pts, sdf)
	var c := StartScreen.make_curve(pts)
	var d := 0.0
	var n := 0
	while d < c.get_baked_length():
		var p := c.sample_baked(d, true)
		var cl := -float(sdf.air(p))
		if cl < 1.2 and n < 12:
			n += 1
			print("TIUKKA ", snappedf(d, 0.1), " ", p, " vapaa=", snappedf(cl, 0.01))
		d += 0.5
	get_tree().quit()
