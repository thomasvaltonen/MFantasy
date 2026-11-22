extends GutTest
## Esineikonien kartoitus viittaa olemassa oleviin kuviin ja tunnettuihin esineisiin; puuttuvat esineet piirtyvät vektoreilla (ei kaadu).

func test_mapped_item_icons_exist_and_belong_to_known_items() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/item_icons.json"))["icons"]
	for id in map:
		assert_true(DataDB.equipment["items"].has(id) or DataDB.equipment["consumables"].has(id), "%s: tunnettu esine" % id)
		assert_not_null(ItemIcon.texture_for(id), "%s: kuva latautuu" % id)


func test_icon_without_image_still_draws() -> void:
	var ic := ItemIcon.new("helm_bone", 56.0)
	add_child_autofree(ic)
	assert_null(ItemIcon.texture_for("helm_bone"))
	await get_tree().process_frame
	assert_true(ic.visible)
