extends GutTest
## Harvinaisuus siemenittäin: johtajan läsnäolo (populate-ajoja, siksi slow; datatarkistus on tests/fast/test_rarity.gd).

func test_leader_presence_depends_on_seed() -> void:
	var present := 0
	var def := DataDB.region_def("r1")
	var sdf := CaveSdf.new(def["cave"])   # kenttä rakennetaan kerran: populate vain lukee sitä (40 uutta kenttää oli suurin osa testin ajasta)
	for seed_v in range(1, 11):
		if seed_v % 5 == 0:
			print("  johtajan läsnäolo: siemen %d / 10" % seed_v)   # edistymistuloste: jumivalvonta ei laukea hitaalla koneella
		var ws := WorldState.create(seed_v, "r1")
		RegionGen.populate(ws, "r1", def, sdf)
		for n in ws.region("r1")["nests"]:
			if str(n["id"]) in ["n3", "n1"]:
				continue   # the spider den boss is always present (user decision 26.11.); n1: the barrow is built around its leader (raising the dead, 5.12.); the rarity rule covers the other dens
			if n["leader"] != "" and n["leader_alive"]:
				present += 1
	assert_lt(present, 4, "aikainen vahva johtaja on harvinainen (%d / 10 maailmassa)" % present)
