extends SceneTree
## Leipoo rakennettujen kohteiden (pesäalustat, aarrehuoneet) lattiakorkeudet alueen todellisesta SDF:stä.
## gen_regions.js laskee likiarvon salin soikiosta, mutta käytävät pehmentävät lattiaa; tämä korjaa korkeudet.
## Käyttö: node tools/gen_regions.js && tools\godot.cmd --headless --path . -s tools/bake_sites.gd
## Tulos kirjoitetaan tiedostoon data/regions.json.

func _initialize() -> void:
	var path := "res://data/regions.json"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for rid in data["regions"]:
		var def: Dictionary = data["regions"][rid]
		if not def.has("sites"):
			continue
		var cave: Dictionary = def["cave"]
		# SDF ilman rakennettujen kohteiden kaiverrusta, mutta tasaisine vyöhykkeineen (kohina vaimenee samoin kuin lopullisessa)
		var probe: Dictionary = cave.duplicate(true)
		probe["rooms"] = []
		probe["platforms"] = []
		var flat: Array = probe.get("ground_flat", [])
		for pf in cave.get("platforms", []):
			flat.append({"center": pf["center"], "radius": float(pf["radius"]) + 3.0})
		probe["ground_flat"] = flat
		var sdf := CaveSdf.new(probe)
		for ns in def["sites"]["nests"]:
			var pf: Dictionary = cave["platforms"][int(ns["platform"])]
			var y := _floor(sdf, float(pf["center"][0]), float(pf["center"][1]), float(pf["y"]))
			if def.has("spaces"):
				# rinteeseen kaiverrettu alusta: taso on jalanjäljen alin lattia (ylämäen puoli kaivetaan sisään, ei kuoppia alustan alle)
				for k in 8:
					var ang := TAU * float(k) / 8.0
					var py := _floor(sdf, float(pf["center"][0]) + cos(ang) * 2.5, float(pf["center"][1]) + sin(ang) * 2.5, float(pf["y"]) + 1.0)
					if py != -INF:
						y = minf(y, py)
			pf["y"] = snappedf(y, 0.01)
			for n in def["nests"]:
				if str(n["id"]) == str(ns["id"]):
					n["pos"][1] = pf["y"]
		for rs in def["sites"]["rooms"]:
			var pr: Array = rs["probe"] if rs.has("probe") else rs["hall"]   # pesähuoneilla näyte käytävän salinpuoleisesta päästä
			var fy := _floor(sdf, float(pr[0]), float(pr[1]), float((cave["rooms"][int(rs["room"])]["center"] as Array)[1]) - float(cave["rooms"][int(rs["room"])]["half"][1]))
			fy = snappedf(fy, 0.01)
			var room: Dictionary = cave["rooms"][int(rs["room"])]
			room["center"][1] = fy + float(room["half"][1])
			var tube: Dictionary = cave["tubes"][int(rs["tube"])]
			var tpts: Array = tube["points"]
			for ti in tpts.size():
				tpts[ti][1] = fy + float(tube["radius"][ti])
			if rs.has("nr"):
				def["nest_rooms"][int(rs["nr"])]["pos"][1] = fy
				for n in def["nests"]:
					if str(n["id"]) == str(rs["nest"]):
						n["pos"][1] = fy
			else:
				def["treasure_rooms"][int(rs["tr"])]["pos"][1] = fy
	# vesialtaat: altaan taso lattian korkeudesta (ilman allasta), vesipinta kuopan reunan tuntumaan (0,389 x syvyys pohjan yläpuolella), säde 0,57 x altaan säde
	for rid in data["regions"]:
		var d3: Dictionary = data["regions"][rid]
		var basins: Array = d3["cave"].get("basins", [])
		if basins.is_empty():
			continue
		var probe3: Dictionary = d3["cave"].duplicate(true)
		probe3["basins"] = []
		var sdf3 := CaveSdf.new(probe3)
		for w in d3["cave"].get("water", []):
			if not w.has("basin"):
				continue
			var bs: Dictionary = basins[int(w["basin"])]
			var cx := float(bs["center"][0])
			var cz := float(bs["center"][1])
			var fy := sdf3.floor_y(cx, cz, float(bs["y"]) + 5.0, float(bs["y"]) - 8.0, 0.05)
			if fy == -INF:
				continue
			bs["y"] = snappedf(fy, 0.01)
			w["y"] = snappedf(fy - 0.389 * float(bs["depth"]), 0.01)
			# rantaviiva: syvyys x f^bucket = 0,389 x syvyys -> rho = acos(2f - 1) / PI (bucket 1: 0,571)
			var bk := float(bs.get("bucket", 1.0))
			var fr := pow(0.389, 1.0 / bk)
			w["radius"] = snappedf(acos(clampf(2.0 * fr - 1.0, -1.0, 1.0)) / PI * float(bs["radius"]), 0.01)
	# maamerkkien lattiakorkeus lähimmän salin tasolta (monikerroksiset tilat)
	for rid in data["regions"]:
		var d2: Dictionary = data["regions"][rid]
		if d2.get("landmarks", []).is_empty():
			continue
		var sdf2 := CaveSdf.new(d2["cave"])
		for lm in d2["landmarks"]:
			var best := INF
			var yg := 0.0
			for h in d2["cave"]["halls"]:
				var dist := Vector2(float(lm["pos"][0]) - float(h["center"][0]), float(lm["pos"][1]) - float(h["center"][2])).length()
				if dist < best:
					best = dist
					yg = float(h["center"][1]) - float(h.get("radius_low", 3.0))
			if lm.has("y"):
				yg = float(lm["y"])   # datan korkeusvihje (kerroksellinen torni: lähin sali voi olla eri kerroksessa); toistuva leivonta pysyy samassa lattiassa
			var fy := sdf2.floor_y(float(lm["pos"][0]), float(lm["pos"][1]), yg + 4.0, yg - 8.0, 0.1)
			if fy != -INF:
				lm["y"] = snappedf(fy, 0.01)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("regions.json: kohteiden lattiakorkeudet leivottu")
	quit()


## Lattian korkeus pisteen kohdalla arvauksen (y_guess) lähellä: haku ylhäältä alas arvauksen yläpuolelta.
func _floor(sdf: CaveSdf, x: float, z: float, y_guess: float) -> float:
	var y := sdf.floor_y(x, z, y_guess + 4.0, y_guess - 8.0, 0.1)
	if y == -INF:
		push_warning("lattiaa ei löytynyt kohdasta %s, %s" % [x, z])
		return y_guess
	return y
