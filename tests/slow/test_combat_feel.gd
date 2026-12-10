extends GutTest
## Blows show and sound like what they land on, and the player can tell where a hit came from.


func test_every_family_has_an_impact_material_with_a_sound() -> void:
	for id in DataDB.monsters:
		var m: Variant = DataDB.monsters[id]
		if not (m is Dictionary) or not m.has("family"):
			continue
		var mat := CombatImpact.material_of(str(m["family"]))
		assert_true(Sfx._samples.has(str(mat["sound"])), "%s: %s" % [id, mat["sound"]])


func test_ability_sounds_exist() -> void:
	for id in ["cast_fire", "burst_fire", "spit_venom", "splash_venom", "root_burst", "summon_rise", "blood_rush", "hit_heavy"]:
		assert_true(Sfx._samples.has(id), id)


func test_hurt_edge_points_toward_the_attacker() -> void:
	var cam := Basis(Vector3.RIGHT, -0.4)   # looking down -Z, tilted toward the floor
	assert_almost_eq(HurtEdge.screen_angle(cam, Vector3(0, 0, -3)), 0.0, 0.01, "ahead")
	assert_almost_eq(HurtEdge.screen_angle(cam, Vector3(3, 0, 0)), PI / 2.0, 0.01, "right")
	assert_almost_eq(absf(HurtEdge.screen_angle(cam, Vector3(0, 0, 3))), PI, 0.01, "behind")
