extends Node
## Kehittäjätyökalu: luolaverkon reiät ja terävät saumat alueittain. Käyttö: godot --headless --path . debug/mesh_check.tscn -- [alue ...]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rids: Array = Array(args) if args.size() > 0 else DataDB.regions["regions"].keys()
	for rid in rids:
		var def := DataDB.region_def(str(rid))
		var cw := CaveWorld.new()
		var cave: Dictionary = def["cave"].duplicate(true)
		if OS.get_environment("NOSOLID") != "":
			cave["solids"] = []
		cw.sdf = CaveSdf.new(cave)
		cw.cell = float(OS.get_environment("CELL")) if OS.get_environment("CELL") != "" else float(def["cave"].get("cell", 0.7))
		cw.chunk_n = int(OS.get_environment("CHUNK")) if OS.get_environment("CHUNK") != "" else int(def["cave"].get("chunk", 16))
		var t0 := Time.get_ticks_msec()
		var chunks := cw.generate_chunks(OS.get_cmdline_user_args().size() < 2)
		var r := MeshCheck.analyze(chunks, 60.0, cw.sdf.bounds_min, cw.sdf.bounds_max)
		print("%s: kolmioita %d, reunoja yhdellä kolmiolla %d, yli 60° saumoja %d, suurin kulma %.0f°, %d ms" % [rid, r["tris"], (r["boundary"] as Array).size(), (r["sharp"] as Array).size(), r["max_deg"], Time.get_ticks_msec() - t0])
		print("   pudotettuja nelikulmioita: ", SurfaceNets.dropped)
		print("   ristiriitainen kiertosuunta: ", (r["flipped"] as Array).size())
		_clusters("reikä", r["boundary"], 4.0)
		var sev: Array = (r["sharp"] as Array).filter(func(x: Dictionary) -> bool: return float(x["deg"]) > 120.0)
		var fold: Array = (r["sharp"] as Array).filter(func(x: Dictionary) -> bool: return float(x["deg"]) > 150.0)
		print("   yli 150° (taittuneet) ", fold.size())
		for f in fold:
			var best := 1.0e9
			for sl in cw.sdf.solids:
				best = minf(best, Vector2((f["p"] as Vector3).x - (sl["c"] as Vector3).x, (f["p"] as Vector3).z - (sl["c"] as Vector3).z).length())
			print("      taite ", f["p"], " lähin pilari vaakaetäisyys %.1f" % best)
		_clusters("terävä>120", sev, 4.0)
		if OS.get_environment("NEAR") != "":
			var q := OS.get_environment("NEAR").split(",")
			var qp := Vector3(float(q[0]), float(q[1]), float(q[2]))
			var near: Array = (r["sharp"] as Array).filter(func(x: Dictionary) -> bool: return (x["p"] as Vector3).distance_to(qp) < 3.0)
			near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["deg"]) > float(b["deg"]))
			print("   lähellä ", qp, ": ", near.size(), " saumaa yli 60°; suurimmat: ", near.slice(0, 6).map(func(x: Dictionary) -> String: return "%d° %s" % [int(x["deg"]), str(x["p"])]))
		var s75: Array = (r["sharp"] as Array).filter(func(x: Dictionary) -> bool: return float(x["deg"]) > 95.0)
		print("   yli 95° ", s75.size())
		_clusters("terävä>95", s75, 3.0)
		for i in mini(4, (r["boundary"] as Array).size()):
			print("   reunaa ", r["boundary"][i]["a"], " -> ", r["boundary"][i]["b"])
		for i in mini(0, (r["boundary"] as Array).size()):
			print("   reikä ", r["boundary"][i]["p"])
		var sh: Array = r["sharp"]
		sh.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["deg"]) > float(b["deg"]))
		for i in mini(6, sh.size()):
			print("   terävä %.0f° " % sh[i]["deg"], sh[i]["p"])
	get_tree().quit()


func _clusters(label: String, arr: Array, size: float) -> void:
	var cells := {}
	for a in arr:
		var p: Vector3 = a["p"]
		var k := Vector3i(floori(p.x / size), floori(p.y / size), floori(p.z / size))
		cells[k] = int(cells.get(k, 0)) + 1
	var keys := cells.keys()
	keys.sort_custom(func(x: Vector3i, y: Vector3i) -> bool: return int(cells[x]) > int(cells[y]))
	var line := "   %s: %d ruutua, suurimmat: " % [label, keys.size()]
	for i in mini(8, keys.size()):
		line += "%s×%d  " % [str(Vector3(keys[i]) * size + Vector3.ONE * size * 0.5), cells[keys[i]]]
	print(line)
