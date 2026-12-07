extends GutTest
## Päivittäinen tallennus kello 12.00 (7.12.2026): puoltapäivien laskuri kasvaa täsmälleen kerran vuorokaudessa.

func test_noon_count_steps_once_a_day_at_12() -> void:
	var c: Dictionary = Ecology.cfg()["clock"]
	var spd := float(c["seconds_per_hour"])
	var start := float(c["start_hour"])
	var to_noon := (12.0 - start) * spd   # seconds from the start of the game to the first 12.00
	assert_eq(Ecology.noon_count(0.0), -1, "alussa (ennen puoltapäivää) ei ole ohitettu yhtään")
	assert_eq(Ecology.noon_count(to_noon - 1.0), -1, "sekuntia ennen 12.00")
	assert_eq(Ecology.noon_count(to_noon + 1.0), 0, "ensimmäinen 12.00 ohitettu")
	assert_eq(Ecology.noon_count(to_noon + 24.0 * spd - 1.0), 0, "ennen seuraavaa 12.00")
	assert_eq(Ecology.noon_count(to_noon + 24.0 * spd + 1.0), 1, "toinen 12.00 ohitettu")
