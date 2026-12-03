extends GutTest
## Jokainen laji kulkee navigointiverkolla, jonka agentti on vähintään sen kokoinen (iso olento ei saa pienen verkon kapeita reittejä, joihin se ei mahdu ja joihin se tarttuisi).


func test_every_species_gets_a_mesh_at_least_its_size() -> void:
	for sid in DataDB.monsters:
		var cfg: Dictionary = DataDB.monsters[sid]
		var s := float(cfg["scale"]) * float(DataDB.balance["world"].get("rare_scale", 1.08))   # harvinainen yksilö on hieman isompi
		var r := float(cfg["radius"]) * s
		var h := maxf(float(cfg["height"]) * s, r * 2.0 + 0.01)
		var c := Region.nav_class(r, h)
		var nc: Dictionary = Region.NAV_CLASSES[c]
		if c < Region.NAV_CLASSES.size() - 1:   # viimeinen luokka on varalla jättiläisille
			assert_gte(float(nc["r"]) + 0.05, r, "%s: verkon säde riittää" % sid)
			assert_gte(float(nc["h"]) + 0.05, h, "%s: verkon korkeus riittää" % sid)


func test_classes_grow_and_smallest_is_the_default_player_sized_mesh() -> void:
	assert_eq(Region.nav_class(0.3, 1.0), 0)
	assert_gt(Region.nav_class(1.0, 2.0), 0, "iso olento ei käytä pienintä verkkoa")
	for i in range(1, Region.NAV_CLASSES.size()):
		assert_gt(float(Region.NAV_CLASSES[i]["r"]), float(Region.NAV_CLASSES[i - 1]["r"]))
