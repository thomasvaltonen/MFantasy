extends Node
## Piilopaikkamittaus (vain luku, ei muuta maastoa): jokaisen salin lattialta otetaan näytepisteitä, ja kolmen säteen testillä (pää, vartalo, jalat)
## lasketaan, kuinka suuri osa pisteistä on kokonaan tai osittain piilossa salin asukkaan paikalta (pesä tai kulkijan kotipiste).
## Mittaus käyttää luolan SDF:ää (seinät, pylväät, kielekkeet), ei rekvisiittaa. Käyttö: godot --headless --path . debug/probes/cover_probe.tscn -- [alue]
const STEP := 2.0

func _clear(sdf: CaveSdf, a: Vector3, b: Vector3) -> bool:
	for i in range(1, 25):
		if sdf.air(a.lerp(b, float(i) / 25.0)) > 0.0:
			return false
	return true


func _ready() -> void:
	var rid: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "r1"
	var def := DataDB.region_def(rid)
	var sdf := CaveSdf.new(def["cave"])
	var observers: Dictionary = {}   # sali -> [paikat]
	for n in def["nests"]:
		var p: Array = n["pos"]
		observers[str(n["space"])] = observers.get(str(n["space"]), []) + [Vector3(p[0], p[1], p[2])]
	for w in def.get("wanderers", []):
		var h: Array = def["spaces"][str(w["space"])]["hall"]
		observers[str(w["space"])] = observers.get(str(w["space"]), []) + [Vector3(float(w["pos"][0]), float(h[1]) - 3.2, float(w["pos"][1]))]
	print("SALI    asukkaita  pisteitä  kokonaan piilossa  osittain  näkyvillä")
	var worst := ""
	var worst_v := 1.0
	for k in def["spaces"]:
		var hall: Array = def["spaces"][k]["hall"]
		var obs: Array = observers.get(k, [])
		if obs.is_empty():
			continue
		var cx := float(hall[0]); var cz := float(hall[2]); var rx := float(hall[3]); var rz := float(hall[4]); var cy := float(hall[1])
		var total := 0; var hid := 0; var part := 0; var vis := 0
		var x := cx - rx
		while x <= cx + rx:
			var z := cz - rz
			while z <= cz + rz:
				if pow((x - cx) / rx, 2.0) + pow((z - cz) / rz, 2.0) < 0.8:
					var fy := sdf.floor_y(x, z, cy + 4.0, cy - 6.0)
					if fy != -INF:
						total += 1
						var best_seen := 0
						for o in obs:
							var eye: Vector3 = (o as Vector3) + Vector3(0, 0.8, 0)
							var seen := 0
							for hh in [0.95, 0.55, 0.1]:
								if _clear(sdf, eye, Vector3(x, fy + hh, z)):
									seen += 1
							best_seen = maxi(best_seen, seen)
						if best_seen == 0:
							hid += 1
						elif best_seen < 3:
							part += 1
						else:
							vis += 1
				z += STEP
			x += STEP
		if total > 0:
			var hidden_frac := float(hid + part) / float(total)
			print("%-6s  %9d  %8d  %16.0f %%  %6.0f %%  %8.0f %%" % [k, obs.size(), total, 100.0 * hid / total, 100.0 * part / total, 100.0 * vis / total])
			if hidden_frac < worst_v:
				worst_v = hidden_frac
				worst = k
	print("VÄHITEN SUOJAA: ", worst, " (piilossa tai osittain ", snappedf(100.0 * worst_v, 1), " %)")
	get_tree().quit()
