extends GutTest
## Mixamo-kirjaston klipit kaksijalkaisille: goblin-rig ja UAL-luurankoiset mallit saavat "mx_"-klipit, joiden raajat pysyvät järkevinä.

func test_goblin_library_has_mixamo_clips() -> void:
	for n in GoblinRig.MIXAMO_CLIPS:
		assert_true(GoblinRig.library().has_animation("mx_" + n), "goblin: mx_" + n)


func test_ual_models_use_mixamo_clips() -> void:
	for id in ["orc", "imp", "puglin", "golem"]:
		var em := EnemyModel.create(id, Color.WHITE, 1.0)
		add_child_autofree(em.root)
		for logical in ["idle", "walk", "jog", "sprint", "telegraph", "death"]:
			assert_true(em.has_anim(logical), "%s: %s" % [id, logical])
		var a := em.ap.get_animation(em._resolve("walk"))
		assert_gt(a.get_track_count(), 10, id + ": kävelyssä raitoja")
		assert_gt(a.length, 0.5, id + ": kävelyn kesto")


func test_retargeted_limbs_stay_near_body() -> void:
	# Kävelyn eri hetkillä raajojen kärjet pysyvät 1,6 x pituuden sisällä lantiosta (ei kierry sekaisin)
	var em := EnemyModel.create("orc", Color.WHITE, 1.0)
	add_child_autofree(em.root)
	var sk := em.root.find_child("Skeleton3D", true, false) as Skeleton3D
	var hips := sk.find_bone("pelvis")
	var hand := sk.find_bone("hand_l")
	var foot := sk.find_bone("foot_r")
	var a := em.ap.get_animation(em._resolve("walk"))
	em.ap.play(em._resolve("walk"))
	for t in [0.0, 0.25, 0.5, 0.75]:
		em.ap.seek(t * a.length, true)
		em.ap.advance(0.0)
		var h := sk.get_bone_global_pose(hips).origin
		assert_lt(sk.get_bone_global_pose(hand).origin.distance_to(h), 1.6, "käsi lähellä vartaloa t=%s" % t)
		assert_lt(sk.get_bone_global_pose(foot).origin.distance_to(h), 1.4, "jalka lähellä vartaloa t=%s" % t)
