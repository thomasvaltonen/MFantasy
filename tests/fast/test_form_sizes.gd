extends GutTest
## Muotojen koko: `size` (kamera, vihollisen suhtautuminen) vastaa mallin näkyvää kokoa (models.json scale / pelaajan perusskaala),
## varjohaaran muodot ovat perusgoblinia pienempiä ja raskas peruspolku hieman suurempi (koko ei kasva joka evoluutiossa).

func test_visible_model_scale_follows_the_size_order() -> void:
	# mallin näkyvä koko (models.json scale) noudattaa muotojen kokojärjestystä: varjohaara on pienin, raskas haara kasvaa tasoittain
	var s := func(fid: String) -> float: return float(DataDB.models[str(DataDB.forms[fid]["model"])]["scale"])
	assert_lt(s.call("goblin_shadow"), s.call("goblin_spore"), "varjomalli on pienempi kuin taikamalli")
	assert_lt(s.call("goblin_brute"), s.call("goblin_crusher"))
	assert_lt(s.call("goblin_crusher"), s.call("goblin_warlord"))
	assert_lt(s.call("goblin_shadow"), s.call("goblin_brute"))


func test_size_follows_the_style_of_the_form() -> void:
	var F := DataDB.forms
	assert_lt(float(F["goblin_shadow"]["size"]), 1.0, "varjogoblin on perusgoblinia pienempi (piiloutuminen)")
	assert_lt(float(F["goblin_assassin"]["size"]), 1.0)
	assert_gt(float(F["goblin_brute"]["size"]), 1.0, "raskas peruspolku on hieman isompi")
	assert_lt(float(F["goblin_brute"]["size"]), 1.3)
	assert_gt(float(F["goblin_warlord"]["size"]), float(F["goblin_crusher"]["size"]))


func test_camera_keeps_big_forms_from_filling_the_screen() -> void:
	var small := CameraRig.params(1.0)
	var big := CameraRig.params(1.85)
	# hahmon osuus kuvasta (koko / etäisyys) ei kasva yli 5 % suurimmalla muodolla
	assert_lt((1.85 / float(big["distance"])) / (1.0 / float(small["distance"])), 1.05)
