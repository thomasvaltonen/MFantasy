extends GutTest
## Harvinaisuus: vahvat ja erikoiset lajit ovat yksittäisiä kohtaamisia, tavalliset lajit yleisiä.

func test_strong_species_are_rare_and_common_species_are_common() -> void:
	var strong_total := 0
	var common_total := 0
	for rid in DataDB.regions["regions"]:
		for n in DataDB.region_def(rid)["nests"]:
			var rank := float(DataDB.ecology["species"][str(n["species"])]["rank"])
			if rank >= 3.5:
				assert_lte(int(n["cap"]), 1, "%s %s: vahva laji on yksittäinen" % [rid, n["id"]])
				strong_total += int(n["start"])
			elif rank <= 3.0:
				common_total += int(n["start"])
			if n.has("leader"):
				assert_lte(float(n.get("leader_chance", 1.0)), 0.5, "%s %s: johtaja ei ole aina paikalla" % [rid, n["id"]])
	assert_lte(strong_total, 4, "vahvoja yksilöitä koko maailmassa vähän")
	assert_gt(common_total, strong_total * 5, "tavallisia lajeja selvästi enemmän")


func test_leader_presence_depends_on_seed() -> void:
	var present := 0
	for seed_v in range(1, 41):
		if seed_v % 5 == 0:
			print("  johtajan läsnäolo: siemen %d / 40" % seed_v)   # edistymistuloste: jumivalvonta ei laukea hitaalla koneella
		var ws := WorldState.create(seed_v, "r1")
		var def := DataDB.region_def("r1")
		RegionGen.populate(ws, "r1", def, CaveSdf.new(def["cave"]))
		for n in ws.region("r1")["nests"]:
			if n["leader"] != "" and n["leader_alive"]:
				present += 1
	assert_lt(present, 14, "aikainen vahva johtaja on harvinainen (%d / 40 maailmassa)" % present)
