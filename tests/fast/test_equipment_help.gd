extends GutTest
## Jokaisella varustevaikutuksella ja tilastolla on selitys hiiren vihjeeseen (F8 22.11.: luvun päällä näkyy, mitä se tarkoittaa).

func test_every_effect_label_has_help_text() -> void:
	var cfg: Dictionary = DataDB.equipment
	for k in cfg["labels"]:
		assert_true(cfg["label_help"].has(k) and str(cfg["label_help"][k]).length() > 10, "selitys: %s" % k)
	assert_true(cfg["label_help"].has("skill"))
	for k in ["HP", "Stamina", "MP", "Hyökkäys", "Puolustus", "Nopeus", "Taikavoima"]:
		assert_true(cfg["stat_help"].has(k), "tilastoselitys: %s" % k)


func test_every_item_effect_part_carries_its_help() -> void:
	GameState.new_world(1)
	var eq := GameState.run.equipment
	for id in DataDB.equipment["items"]:
		for p in eq.describe_parts(id):
			assert_gt(str(p["help"]).length(), 0, "%s: %s" % [id, p["text"]])
