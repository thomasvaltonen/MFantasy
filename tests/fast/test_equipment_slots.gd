extends GutTest
## Weapons are in the weapon slot, and a save from before keeps what it carried.


func test_clubs_are_weapons() -> void:
	var items: Dictionary = DataDB.equipment["items"]
	for id in items:
		if str(id).begins_with("club_") or str(id).begins_with("weapon_"):
			assert_eq(str(items[id]["slot"]), "weapon", "%s" % id)


func test_a_club_saved_as_a_hand_item_moves_to_the_weapon_slot() -> void:
	var eq := Equipment.new(DataDB.equipment, DataDB.skills)
	eq.restore({"worn": {"hands": "club_iron", "ring2": "ring_iron"}, "bag": []})
	assert_eq(eq.worn, {"weapon": "club_iron", "ring2": "ring_iron"})
	eq.restore({"worn": {"hands": "club_iron", "weapon": "weapon_sword"}, "bag": []})
	assert_eq(eq.worn, {"weapon": "weapon_sword"})
	assert_eq(eq.bag, ["club_iron"], "the weapon in hand stays, the club goes to the bag")
