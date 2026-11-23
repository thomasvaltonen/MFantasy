extends GutTest
## Meshy-mallit (Mixamo-humanoidit ja proseduraalisesti animoidut hämähäkit): kaikki loogiset animaatiot löytyvät, hämähäkin jalat tunnistetaan ja nousevat kävelyssä.

const HUMANOIDS := ["goblin_magic_1", "goblin_magic_2", "goblin_shadow_1", "goblin_shadow_2", "goblin_strength_1", "goblin_strength_2", "goblin_strength_3", "lizard_1", "lizard_2", "lizard_3", "ape_meshy"]
const SPIDERS := ["spider_basic_0", "spider_basic_1", "spider_basic_2", "spider_basic_3", "spider_magic_1", "spider_magic_2"]


func test_humanoid_models_resolve_all_animations() -> void:
	for id in HUMANOIDS:
		var em := EnemyModel.create(id, Color.WHITE, 1.0)
		add_child_autofree(em.root)
		for logical in ["idle", "walk", "jog", "sprint", "telegraph", "hit", "death"]:
			assert_true(em.has_anim(logical), "%s: animaatio %s" % [id, logical])
		assert_gt(em.strike_at(), 0.0, "%s: iskun hetki" % id)
		assert_lt(em.strike_at(), em.attack_len(), "%s: isku osuu ennen animaation loppua" % id)


func test_spider_models_have_legs_and_walk_lifts_feet() -> void:
	for id in SPIDERS:
		var em := EnemyModel.create(id, Color.WHITE, 1.0)
		add_child_autofree(em.root)
		for logical in ["idle", "walk", "jog", "telegraph", "hit"]:
			assert_true(em.has_anim(logical), "%s: animaatio %s" % [id, logical])
		var sk := em.root.find_child("Skeleton3D", true, false) as Skeleton3D
		var legs := SpiderGait.detect_legs(sk)
		assert_gte(legs.size(), 6, "%s: jalkoja tunnistettu" % id)
		# kävelyssä jonkin jalan kärki nousee lepoasennosta
		var leg: Dictionary = legs[0]
		var tip: int = leg["chain"][leg["chain"].size() - 1]
		var rest_y := sk.get_bone_global_rest(tip).origin.y
		var best := rest_y
		em.ap.play(em._resolve("walk"))
		for t in [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7]:
			em.ap.seek(t, true)
			sk.force_update_all_bone_transforms()
			best = maxf(best, sk.get_bone_global_pose(tip).origin.y)
		assert_gt(best, rest_y + 0.03, "%s: jalka nousee kävelyssä (%.3f -> %.3f)" % [id, rest_y, best])
