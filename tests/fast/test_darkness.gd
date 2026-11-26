extends GutTest
## Pimeässä kehittyvät taidot kertyvät vain pimeässä: ei lähellä valonlähdettä.


func test_dark_only_away_from_light() -> void:
	var region: Region = autofree(Region.new())
	var p: Player = autofree(Player.new())
	region.def = {}
	p.near_light = false
	assert_true(region._is_dark_for(p), "luolassa kaukana valoista on pimeää")
	p.near_light = true
	assert_false(region._is_dark_for(p), "valon lähellä ei ole pimeää")


func test_near_light_threshold_matches_light_distance() -> void:
	var limit := float(DataDB.balance["world"]["detection"]["near_light_min"])
	assert_gt(Detection.source_contribution(1.6, 12.0, 2.0), limit, "aivan lampun vieressä")
	assert_lt(Detection.source_contribution(1.6, 12.0, 10.0), limit, "kantaman reunalla")
