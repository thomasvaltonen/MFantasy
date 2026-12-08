extends GutTest
## ForestRoute (world/forest_route.gd): a 1 km road as chunked terrain with MultiMesh trees and streamed collision.

var forest: ForestRoute


func before_all() -> void:
	forest = ForestRoute.new()
	add_child(forest)
	forest.build(500.0, 11)


func after_all() -> void:
	forest.free()


func test_chunks_and_tree_budget() -> void:
	assert_eq(int(forest.stats["chunks"]), 20, "500 m = 20 chunks of 25 m")
	var per_km := float(forest.stats["trees"]) / 0.5
	assert_lt(per_km, 4400.0, "tree budget about 4000 per km")
	assert_gt(per_km, 1500.0, "a real forest")


func test_ground_follows_the_winding_road_and_the_road_is_free_of_trees() -> void:
	for x in [10.0, 130.0, 260.0, 490.0]:
		var g: Variant = forest.ground_at(x, forest.path_z(x))
		assert_not_null(g, "ground on the road")
		assert_almost_eq((g as Vector3).y, forest.height_at(x, forest.path_z(x)), 0.001)
	assert_null(forest.ground_at(-5.0, 0.0), "outside the strip")
	assert_null(forest.ground_at(100.0, forest.path_z(100.0) + 90.0), "too far from the road")
	var routes := forest.route_points(50.0)
	assert_gte(routes.size(), 10)
	var closest := INF
	for ci in forest._chunk_trees:
		for tr in forest._chunk_trees[ci]:
			var p: Vector3 = tr[0]
			closest = minf(closest, absf(p.z - forest.path_z(p.x)))
	assert_gt(closest, 3.5, "no trunk grows on the road")


func test_collision_is_streamed_around_the_player_only() -> void:
	forest.stream_around(Vector3(250.0, 0.0, forest.path_z(250.0)))
	var near := forest.streamed_terrain_chunks()
	assert_between(near, 4, 8, "terrain collision only for the chunks within about 70 m")
	assert_lt(forest.streamed_trunk_chunks(), near + 1, "trunk colliders in an even smaller window")
	forest.stream_around(Vector3(40.0, 0.0, forest.path_z(40.0)))
	await get_tree().process_frame
	assert_lte(forest.streamed_terrain_chunks(), 8, "chunks behind are dropped")


## Metsän huoneet (docs/plans/world/suunnitelma_metsa_hauska.md): jokaiseen aukioon johtaa sivupolku, jolla ei kasva puita; aukio on puuton ja
## latvusaukko (ei jättipuuta r + 6 m sisällä); salissa vain jättipuita; tasoitettu huone on tasainen.
func test_rooms_have_open_side_paths_and_clear_clearings() -> void:
	var f := ForestRoute.new()
	f.rooms = [{"id": "a", "x": 80, "off": -24, "r": 10}, {"id": "b", "x": 160, "off": 22, "r": 14, "flat": true}, {"id": "h", "x": 240, "off": -24, "r": 17, "hall": true}]
	add_child(f)
	f.build(300.0, 5)
	assert_eq(f.side_paths.size(), 3, "joka huoneeseen sivupolku")
	for ci in f._chunk_trees:
		for tr in f._chunk_trees[ci]:
			var p := Vector2((tr[0] as Vector3).x, (tr[0] as Vector3).z)
			assert_gt(f.side_path_dist(p), 3.0, "sivupolulla ei puuta")
			for rm in f.rooms:
				var d := p.distance_to(f.room_center(rm))
				if bool(rm.get("hall", false)):
					if d < float(rm["r"]):
						assert_true(bool(tr[3]), "salissa vain jättipuita")
				else:
					assert_gt(d, float(rm["r"]), "aukio on puuton")
	var c := f.room_center(f.rooms[1])
	var hs: Array = []
	for o in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
		hs.append(f.height_at(c.x + o.x, c.y + o.y))
	assert_lt(hs.max() - hs.min(), 0.3, "leiriaukio on tasainen")
	f.free()

