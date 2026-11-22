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


func test_player_light_level_is_only_a_detection_number() -> void:
	var pl: Dictionary = DataDB.balance["world"]["player_light"]
	assert_gt(float(pl["energy"]), 0.0)
	var src := FileAccess.get_file_as_string("res://actors/player/player.gd")
	assert_false("OmniLight3D.new()" in src, "pelaajalla ei ole näkyvää valoa (pimeys on tarkoituksellista)")
	var esrc := FileAccess.get_file_as_string("res://actors/enemies/enemy.gd")
	assert_false("OmniLight3D.new()" in esrc, "viholliset eivät valaise (ei hehkua harvinaisille)")


func test_detection_depends_on_light() -> void:
	var cfg: Dictionary = DataDB.balance["world"]["detection"]
	var own := float(DataDB.balance["world"]["player_light"]["energy"])
	var dark := Detection.sight_mult(Detection.own_light_energy(own, true, cfg), cfg)
	var normal := Detection.sight_mult(Detection.own_light_energy(own, false, cfg), cfg)
	var torch := Detection.sight_mult(own + Detection.source_contribution(1.6, 9.0, 3.0), cfg)
	var fire := Detection.sight_mult(own + Detection.source_contribution(2.6, 11.0, 2.0), cfg)
	assert_lt(dark, normal, "oman valon himmentäminen pienentää näkökantamaa")
	assert_lt(normal, torch, "soihdun lähellä näkyy kauemmas")
	assert_lt(torch, fire + 0.0001, "tulen ääressä näkyy vähintään yhtä kauas")
	assert_lt(dark, 0.75, "pimeässä hiipien selvästi vaikeampi huomata")
	assert_gt(fire, 1.3, "tulen ääressä selvästi helpompi huomata")
	assert_almost_eq(normal, 1.0, 0.2, "normaali oma valo on lähellä perustasoa")


func test_enemy_sight_uses_player_light_level() -> void:
	var src := FileAccess.get_file_as_string("res://actors/enemies/enemy.gd")
	assert_true("light_level" in src and "Detection.sight_mult" in src)
	var psrc := FileAccess.get_file_as_string("res://actors/player/player.gd")
	assert_true("light_sources" in psrc, "pelaaja mittaa valotason valonlähteistä")
