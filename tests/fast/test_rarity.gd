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
			if n.has("leader") and not (rid == "r1" and str(n["id"]) in ["n3", "n1"]):   # r1 n3: the spider den boss is always present (user decision 25.11.); r1 n1: the barrow is built around its leader (raising the dead, 5.12.)
				assert_lte(float(n.get("leader_chance", 1.0)), 0.5, "%s %s: johtaja ei ole aina paikalla" % [rid, n["id"]])
	assert_lte(strong_total, 4, "vahvoja yksilöitä koko maailmassa vähän")
	assert_gt(common_total, strong_total * 5, "tavallisia lajeja selvästi enemmän")
