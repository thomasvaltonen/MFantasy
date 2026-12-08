extends GutTest
## Beatability goes by size, not place (docs/core/decisions.md 27.11.): every species has a size class and the fight estimate (core/matchup.gd) stays inside
## the limits in balance.json `size_limits`. Exceptions are listed in the data and explained in docs/plans/combat/tasapaino_v5.md.


func test_every_species_has_a_size_class_that_matches_its_size() -> void:
	var seen := {}
	for id in DataDB.monsters:
		var m = DataDB.monsters[id]
		if not (m is Dictionary) or not m.has("max_hp"):
			continue
		var c := str(m.get("size_class", ""))
		assert_true(c in ["small", "peer", "large", "giant"], "%s: size_class" % id)
		if str(m.get("size", "")) != "":
			assert_eq(c, str(m["size"]), "%s: size and size_class agree" % id)
		seen[c] = true
	assert_eq(seen.size(), 4, "all four classes are used")


func test_fight_estimates_stay_inside_the_limits() -> void:
	var checked := 0
	for row in DataDB.balance["size_limits"]:
		for sp in Matchup.of_class(str(row["class"])):
			if sp in (row.get("except", []) as Array):
				continue
			var r := Matchup.evaluate(str(row["form"]), int(row["level"]), sp)
			for key in ["fair", "surprise"]:
				var what := "%s L%d vs %s %s %.2f" % [row["form"], row["level"], sp, key, r[key]]
				if row.has(key + "_max"):
					assert_lte(float(r[key]), float(row[key + "_max"]), what)
					checked += 1
				if row.has(key + "_min"):
					assert_gte(float(r[key]), float(row[key + "_min"]), what)
					checked += 1
	assert_gt(checked, 50)

