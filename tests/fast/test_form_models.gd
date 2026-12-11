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


func test_forms_use_the_weak_goblins_animations_and_keep_the_crosshair_above_the_head() -> void:
	var clear := float(DataDB.balance["camera"]["head_clear_mult"])
	assert_gt(clear, 1.0)
	for id in DataDB.forms:
		var f: Dictionary = DataDB.forms[id]
		if not f.has("model"):
			continue
		var em := EnemyModel.for_form(f)
		add_child_autofree(em.root)
		for logical in DataDB.balance["player"]["form_anims"]:
			assert_true(em.has_anim(logical), "%s: animaatio %s" % [id, logical])
		var top := CameraRig.model_top(em.root, "test:" + id) * em.base_scale
		assert_between(top, 0.25, 3.0, "%s: mallin korkeus mitattu" % id)
		if int(f["tier"]) == 1:
			assert_lt(top, 1.0, "%s: ensimmäinen evoluutio pysyy lähellä heikon goblinin kokoa" % id)


func test_orc_form_is_the_top_strength_model() -> void:
	assert_eq(str(DataDB.forms["goblin_warlord"]["model"]), "goblin_strength_3", "voimahaaran huippu on örkki")
