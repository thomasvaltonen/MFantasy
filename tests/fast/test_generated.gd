extends GutTest
## Tekoälymallien tuontiputki: jokainen käsitelty malli latautuu, pysyy polygonibudjetissa, seisoo pohjallaan maassa (origo pohjassa),
## ei-ihmismäisillä on rigi ja animaatiot, tila on kirjattu (data/generated.json) ja malli on kirjattu CREDITS-tiedostoon.

const BUDGET := {"humanoid": 12000, "creature": 12000, "boss": 20500, "object": 4000}


func _reg() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/generated.json"))


func test_every_processed_model_loads_within_budget_and_stands_on_the_ground() -> void:
	var done := 0
	for id in _reg():
		var e: Dictionary = _reg()[id]
		assert_true(str(e["status"]) in ["valmis", "tarvitsee_mixamon", "epäonnistui"], "%s: tila" % id)
		if str(e["status"]) != "valmis":
			continue
		done += 1
		var scn := load(_scene_of(id, e)) as PackedScene
		assert_not_null(scn, "%s: latautuu" % id)
		var inst := scn.instantiate() as Node3D
		add_child_autofree(inst)
		var tris := 0
		var lo := INF
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null or m.name.begins_with("Icosphere"):
				continue
			tris += m.mesh.get_faces().size() / 3
			lo = minf(lo, (m.global_transform * m.get_aabb()).position.y)
		assert_lte(tris, int(BUDGET[str(e["type"])]), "%s: polygonibudjetti (%d)" % [id, tris])
		assert_lt(absf(lo), 0.08, "%s: pohja maassa (%.3f)" % [id, lo])
		if str(e["type"]) in ["creature", "boss"] and not bool(e.get("procedural_gait", false)):   # hämähäkit: kävely SpiderGait:lla ajonaikaisesti
			var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
			assert_not_null(ap, "%s: animaatiot" % id)
			for a in ["IDLE", "WALK", "ATTACK", "DIE"]:
				assert_true(ap.has_animation(a), "%s: animaatio %s" % [id, a])
			assert_not_null(inst.find_child("Skeleton3D", true, false), "%s: luuranko" % id)
	assert_gt(done, 0)


func test_models_are_credited_and_wired() -> void:
	var credits := FileAccess.get_file_as_string("res://assets/CREDITS_GAME.md") + FileAccess.get_file_as_string("res://assets/CREDITS.md")
	for id in _reg():
		var e: Dictionary = _reg()[id]
		assert_true(credits.contains(str(e["what"])), "%s: kirjattu tekijälistoihin" % id)
		assert_true(credits.contains(str(e["tool"])), "%s: työkalu kirjattu" % id)
		if str(e["status"]) == "valmis" and not e.has("superseded"):
			var used := false
			for mid in DataDB.models:
				var sc := str(DataDB.models[mid].get("scene", ""))
				var base: String = str(id).trim_suffix("_static")   # riggaamaton verkko -> <tunnus>_rigged.scn (tools/assets/bake_autorig.gd)
				if sc == _scene_of(id, e) or sc == "res://assets/generated/%s_rigged.scn" % base:
					used = true
			assert_true(used, "%s: kytketty mallidataan" % id)


## Mallin polku: oletuksena assets/generated/<tunnus>.glb; siirretyllä mallilla oma `path` (generated.json).
func _scene_of(id: String, e: Dictionary) -> String:
	return str(e.get("path", "res://assets/generated/%s.glb" % id))
