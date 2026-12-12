extends SceneTree
## Kehittäjätyökalu: maanpinnan korkeus ja kaltevuus pisteissä (ulkoalueen sijoittelu: kätköt, rekvisiitta).
## Käyttö: godot --headless --path . -s debug/probes/slope_probe.gd -- r6 x,z[,r] x,z[,r] ...   (r = tarkistussäde, oletus 1.5 m)
## Tulostaa keskipisteen korkeuden ja suurimman korkeuseron kehällä.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open("res://data/regions.json", FileAccess.READ)
	var def: Dictionary = JSON.parse_string(f.get_as_text())["regions"][a[0]]
	var sdf := CaveSdf.new(def["cave"])
	var top := float(def["cave"]["bounds"]["max"][1]) - 1.0
	for i in range(1, a.size()):
		var p := a[i].split(",")
		var x := float(p[0])
		var z := float(p[1])
		var r := float(p[2]) if p.size() > 2 else 1.5
		if p.size() > 3:   # x,z,r,haku: tasaisin kohta hakusäteellä (1 m ruudukko)
			var best := INF
			var bp := Vector2(x, z)
			var R := float(p[3])
			for gx in range(-int(R), int(R) + 1):
				for gz in range(-int(R), int(R) + 1):
					if Vector2(gx, gz).length() > R:
						continue
					var inside := false
					for o in def.get("outdoor", {}).get("outcrops", []):   # ei kalliopaljastuman sisään
						if Vector2(x + gx, z + gz).distance_to(Vector2(float(o[0]), float(o[1]))) < 7.0 * float(o[2]) * 0.6 + 0.8:
							inside = true
					if inside:
						continue
					var sp := _spread(sdf, x + gx, z + gz, r, top)
					if sp < best:
						best = sp
						bp = Vector2(x + gx, z + gz)
			print("BEST %s,%s -> %.1f,%.1f spread=%.2f" % [p[0], p[1], bp.x, bp.y, best])
			continue
		var c := sdf.floor_y(x, z, top, -4.0, 0.5)
		var spread := 0.0
		for k in 8:
			var ang := TAU * k / 8.0
			var y := sdf.floor_y(x + cos(ang) * r, z + sin(ang) * r, top, -4.0, 0.5)
			spread = maxf(spread, absf(y - c))
		print("SLOPE %s,%s y=%.2f spread=%.2f" % [p[0], p[1], c, spread])
	quit()


func _spread(sdf: CaveSdf, x: float, z: float, r: float, top: float) -> float:
	var c := sdf.floor_y(x, z, top, -4.0, 0.5)
	var spread := 0.0
	for k in 8:
		var ang := TAU * k / 8.0
		spread = maxf(spread, absf(sdf.floor_y(x + cos(ang) * r, z + sin(ang) * r, top, -4.0, 0.5) - c))
	return spread
