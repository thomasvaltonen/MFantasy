extends GutTest
## Valaistus: kristalleja vain harkituissa paikoissa, pelaajalla heikko oma valo, vihollisten havainto ei riipu valosta.

func test_crystals_are_rare_accents() -> void:
	var total := 0
	var regions_with := 0
	for rid in DataDB.regions["regions"]:
		var n := 0
		for l in DataDB.region_def(rid).get("lights", []):
			if l.get("crystal", false):
				n += 1
		total += n
		if n > 0:
			regions_with += 1
	assert_lte(total, 6, "kristallivaloja yhteensä vähän")
	assert_lte(regions_with, 2, "kristalleja enintään kahdella alueella")


func test_player_has_weak_own_light_from_balance() -> void:
	var pl: Dictionary = DataDB.balance["world"]["player_light"]
	assert_gt(float(pl["energy"]), 0.0)
	assert_gt(float(pl["range"]), 3.0)


func test_enemy_detection_does_not_depend_on_light() -> void:
	# havainto perustuu näköön (kantama, näkökenttä, hiipiminen), joten pimeämpi luola ei muuta sitä
	var src := FileAccess.get_file_as_string("res://actors/enemies/enemy.gd")
	assert_false("light_level" in src or "OmniLight" in src)
