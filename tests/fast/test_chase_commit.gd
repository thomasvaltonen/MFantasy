extends GutTest
## Takaa-ajon sitoutuminen: lähellä tai taistelun jälkeen jahtia ei kadoteta; pako vaatii kaukaisuuden, pitkän näköyhteyden katkon ja hiljaisuuden.

func test_close_chaser_cannot_lose_the_player() -> void:
	assert_eq(Survival.chase_escape(4.0, 99.0, true, 99.0, 16.0, 1.0), "", "alle commit_range: ei pakoa vaikka näköyhteys poikki")


func test_recent_combat_keeps_the_chase() -> void:
	assert_eq(Survival.chase_escape(30.0, 99.0, true, 2.0, 16.0, 1.0), "", "taistelu alle 5 s sitten: jahti jatkuu")


func test_escape_needs_distance_time_and_quiet_together() -> void:
	assert_eq(Survival.chase_escape(26.0, 10.0, true, 99.0, 16.0, 1.0), "pako", "kaikki ehdot täyttyvät")
	assert_eq(Survival.chase_escape(12.0, 10.0, true, 99.0, 16.0, 1.0), "", "ei tarpeeksi kaukana")
	assert_eq(Survival.chase_escape(26.0, 3.0, true, 99.0, 16.0, 1.0), "", "näköyhteys poikki liian lyhyen aikaa")
	assert_eq(Survival.chase_escape(26.0, 10.0, false, 99.0, 16.0, 1.0), "", "juokseva pelaaja pysyy jäljillä")


func test_very_far_target_ends_the_chase() -> void:
	assert_eq(Survival.chase_escape(40.0, 0.0, false, 99.0, 16.0, 1.0), "etäisyys", "aivan toisessa päässä jälki on kylmä")


func test_tenacity_makes_escape_slower() -> void:
	assert_eq(Survival.chase_escape(26.0, 10.0, true, 99.0, 16.0, 1.5), "", "sitkeämpi jahtaaja tarvitsee pidemmän katkon")
