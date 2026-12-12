extends GutTest
## Jokainen vihollistyyppi syntyy, sen malli rakentuu ja animaatiot löytyvät.


func _max_extent(n: Node3D) -> float:
	var boxes: Array = []
	Props._collect_bounds(n, Transform3D.IDENTITY, boxes)
	var bb: AABB = boxes[0]
	for i in range(1, boxes.size()):
		bb = bb.merge(boxes[i])
	return maxf(bb.size.x, maxf(bb.size.y, bb.size.z))


func test_every_monster_builds_with_animations() -> void:
	for id in DataDB.monsters:
		var e := Enemy.new()
		e.monster_id = id
		add_child_autofree(e)
		await get_tree().physics_frame
		assert_not_null(e._em, id)
		assert_gt(e._em.mats.size(), 0, "%s: materiaaleja" % id)
		# a model posed from code every frame ("posed", the wyrm) has no clips
		var posed := bool(e._em.def.get("posed", false))
		for logical in ([] if posed else ["idle", "walk", "jog", "telegraph"]):
			assert_true(e._em.has_anim(logical), "%s: animaatio '%s' puuttuu" % [id, logical])
		if not e._em.is_goblin:
			var ext := _max_extent(e._model) * e._model.scale.y
			var max_ext := 14.0 if str(DataDB.monsters[id].get("size", "")) == "giant" else 5.0   # jättiläiset ovat tarkoituksella moninkertaisia (bugiraportti: liian pieni)
			assert_between(ext, 0.5, max_ext, "%s: mallin suurin mitta %.2f m" % [id, ext])
		assert_gt(e._em.strike_at(), 0.0)
		assert_lt(e._em.strike_at(), e._em.attack_len(), "%s: iskuhetken pitää olla animaation sisällä" % id)


func test_models_reference_existing_scenes() -> void:
	for id in DataDB.models:
		var d: Dictionary = DataDB.models[id]
		if d["kind"] == "scene":
			assert_true(ResourceLoader.exists(d["scene"]), "%s: kohtausta ei löydy" % id)
			if d.has("texture"):
				assert_true(ResourceLoader.exists(d["texture"]), "%s: tekstuuria ei löydy" % id)
