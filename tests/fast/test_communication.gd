extends GutTest
## Dialogin rajaus: sanallinen vuorovaikutus on vain harvoilla älykkäillä, sosiaalisilla lajeilla, joilla on ryhmittymä (syy kommunikoida).

func test_only_few_intelligent_social_species_communicate() -> void:
	var talkers := 0
	for sid in DataDB.monsters:
		if Ecology.communicates(sid):
			talkers += 1
			assert_true(Ecology.is_social(sid), "%s: kommunikoiva laji on sosiaalinen" % sid)
			assert_true(Factions.of(sid) != "", "%s: kommunikoivalla lajilla on ryhmittymä (syy kommunikoida)" % sid)
			assert_eq(str(DataDB.monsters[sid].get("size", "")) in ["giant", "large"], false, "jättiläiset ja suuret eivät puhu")
	assert_gt(talkers, 0)
	assert_lte(talkers * 3, DataDB.monsters.size(), "vain harvat lajit kommunikoivat")
