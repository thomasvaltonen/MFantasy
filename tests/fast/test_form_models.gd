extends GutTest
## Pelaajan muotojen mallit: jokaisen tason 1+ muodon `model` on olemassa oleva malli (models.json), ja animaatiokartta kattaa pelaajan animaatiot.


func test_every_form_model_exists() -> void:
	for id in DataDB.forms:
		var f: Dictionary = DataDB.forms[id]
		if int(f.get("tier", 0)) >= 1 or id == "goblin_baby":
			assert_true(f.has("model"), "%s: muodolla on malli" % id)
			assert_true(DataDB.models.has(str(f.get("model", ""))), "%s: malli %s on models.json:ssa" % [id, str(f.get("model", ""))])
		else:
			assert_false(f.has("model"), "%s: perusmuoto käyttää goblin-rigiä" % id)


func test_player_anim_map_covers_player_animations() -> void:
	for n in ["Idle", "Crouch_Idle", "Crouch_Fwd", "Jog_Fwd", "Sprint", "Sword_Attack", "Punch_Cross", "Roll", "Hit_Chest", "Death01", "Interact"]:
		assert_true(Player.ANIM_MAP.has(n), "animaatio %s kartassa" % n)


func test_orc_form_is_the_top_strength_model() -> void:
	assert_eq(str(DataDB.forms["goblin_warlord"]["model"]), "goblin_strength_3", "voimahaaran huippu on örkki")
