extends GutTest
## Varusteet: pukeminen, vaikutukset, tallennus, poiminta, lähteet ja jäänteet.

func _run() -> RunState:
	return RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)


func test_equip_applies_modifiers_and_unequip_removes_them() -> void:
	var run := _run()
	var base := run.mod("damage_mult")
	run.equipment.add_item("club_knob")
	assert_eq(run.mod("damage_mult"), base, "repussa oleva ei vaikuta")
	assert_true(run.equipment.equip("club_knob"))
	assert_almost_eq(run.mod("damage_mult"), base + 0.08, 0.0001)
	assert_true(run.equipment.unequip("weapon"))
	assert_almost_eq(run.mod("damage_mult"), base, 0.0001)


func test_equipping_into_taken_slot_swaps_to_bag() -> void:
	var run := _run()
	run.equipment.add_item("club_knob")
	run.equipment.add_item("weapon_sword")
	run.equipment.equip("club_knob")
	run.equipment.equip("weapon_sword")
	assert_eq(run.equipment.worn["weapon"], "weapon_sword")
	assert_true("club_knob" in run.equipment.bag, "vanha varuste palaa reppuun")
	assert_false(run.equipment.equip("helm_bone"), "ei voi pukea sitä, mitä ei ole repussa")


func test_item_can_grant_skill_levels_while_worn() -> void:
	var run := _run()
	var base := run.mod("noise_mult_sneak")
	run.equipment.add_item("cloak_dusk")
	run.equipment.equip("cloak_dusk")
	var worn := run.mod("noise_mult_sneak")
	var expected := base - 0.15 + float(DataDB.skills["shadow_step"]["effects"]["noise_mult_sneak"]) * 2.0
	assert_almost_eq(worn, expected, 0.0001, "varuste antaa taitotasoja")
	assert_false(run.skills.owns("shadow_step"), "taitoa ei omisteta, vain vaikutus")


func test_gear_changes_derived_player_stats() -> void:
	GameState.new_world(777)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var p: Player = w.player
	var hp_before := p.vitals.max_hp
	GameState.run.equipment.add_item("helm_crest")
	GameState.run.equipment.equip("helm_crest")
	await get_tree().physics_frame
	assert_gt(p.vitals.max_hp, hp_before, "kypärä nostaa maksimi-HP:ta")


func test_save_roundtrip_keeps_equipment() -> void:
	var run := _run()
	run.equipment.add_item("boots_runner")
	run.equipment.add_item("charm_tooth")
	run.equipment.equip("boots_runner")
	var data := Save.serialize(run, 1)
	var other := _run()
	Save.restore(other, data)
	assert_eq(other.equipment.worn.get("boots"), "boots_runner")
	assert_true("charm_tooth" in other.equipment.bag)
	assert_almost_eq(other.mod("speed_mult"), run.mod("speed_mult"), 0.0001)


func test_describe_shows_effects_in_words() -> void:
	var run := _run()
	var text := run.equipment.describe("plate_scale")
	assert_true("HP" in text and "−3 %" in text, text)
	# kiinteät (metalli, luu, suomu, kristalli) suojavarusteet antavat puolustusta, pehmeät eivät; enintään +5
	var solid: Array = DataDB.equipment["items"].keys().filter(func(k: String) -> bool: return DataDB.equipment["items"][k]["effects"].has("defense_add"))
	assert_gt(solid.size(), 20)
	for k in solid:
		var d: Dictionary = DataDB.equipment["items"][k]
		assert_between(float(d["effects"]["defense_add"]), 1.0, 5.0, k)
		assert_true(str(d["slot"]) in ["head", "torso", "hands", "boots", "belt"], k)
		assert_false(" Hood" in str(d["name"]) or " Robe" in str(d["name"]), "%s: pehmeä ei suojaa" % k)
		assert_true("Defense +" in run.equipment.describe(k), k)


func test_all_equipment_ids_valid_for_every_slot() -> void:
	for id in DataDB.equipment["items"]:
		assert_true(DataDB.equipment["slot_types"].has(DataDB.equipment["items"][id]["slot"]), id)
	for slot in DataDB.equipment["slot_types"]:
		var n := 0
		for id in DataDB.equipment["items"]:
			if DataDB.equipment["items"][id]["slot"] == slot:
				n += 1
		assert_gte(n, 2, "tyypillä %s on valinnanvaraa" % slot)


func test_pickup_goes_to_bag_and_chest_holds_gear_in_its_own_window() -> void:
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child_autofree(w)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var run := GameState.run
	for other in get_tree().get_nodes_in_group("pickups"):
		if other.global_position.distance_to(w.player.global_position) < 3.0:
			other.free()
	var pk := Pickup.spawn(w.region, "helm_bone", w.player.global_position + Vector3(0.6, 0, 0))
	assert_true(pk.is_equipment())
	assert_eq(w.player.interact_prompt(), "[E] Pick up: Bone Helm")
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	assert_true("helm_bone" in run.equipment.bag, "varuste siirtyi reppuun")
	# arkku antaa varusteen omassa ruudussaan, ei lattialle
	var cid := GameState.world.add_container("r1", w.player.global_position + Vector3(0, 0, 3), [{"kind": "equip", "id": "boots_runner"}, {"kind": "item", "id": "mineral", "count": 2}], "chest", "Chest")
	var box: LootChest = null
	for c in GameState.world.region("r1")["chests"]:
		if int(c["id"]) == cid:
			box = w.region._make_container(c)
	assert_not_null(box)
	var floor_pickups_before := get_tree().get_nodes_in_group("pickups").size()
	box.interact(w.player)
	assert_eq(get_tree().get_nodes_in_group("pickups").size(), floor_pickups_before, "tavarat eivät putoa lattialle")
	assert_eq(box.contents().size(), 2, "sisältö on arkussa")
	assert_true(box.take(0))
	assert_true("boots_runner" in run.equipment.bag, "varuste siirtyi reppuun")
	box.take_all()
	assert_eq(int(run.pouch.get("mineral", 0)), 2, "kulutustavarat menivät pussiin")
	assert_eq(box.contents().size(), 0)
	assert_eq(box.prompt(), "", "tyhjä arkku ei kehota enää")


func test_every_item_has_a_visual_and_an_icon_kind() -> void:
	for id in DataDB.equipment["items"]:
		assert_true(DataDB.equipment["items"][id].has("visual"), id)
		var icon := ItemIcon.new(id, 48.0)
		add_child_autofree(icon)
		assert_eq(icon.item_id, id)
	for id in DataDB.equipment["consumables"]:
		assert_true(DataDB.items.has(id), id)


func test_rings_fill_two_slots_and_a_third_replaces_the_first() -> void:
	var run := _run()
	for id in ["ring_gold", "ring_twist", "ring_signet"]:
		run.equipment.add_item(id)
		run.equipment.equip(id)
	assert_eq(run.equipment.worn["ring1"], "ring_signet", "kolmas korvaa ensimmäisen")
	assert_eq(run.equipment.worn["ring2"], "ring_twist")
	assert_true("ring_gold" in run.equipment.bag)


func test_nine_slots_exist_and_every_item_has_a_known_type() -> void:
	assert_eq(DataDB.equipment["slots"].size(), 9)
	for id in DataDB.equipment["items"]:
		assert_true(str(DataDB.equipment["items"][id]["slot"]) in DataDB.equipment["slot_types"], id)
