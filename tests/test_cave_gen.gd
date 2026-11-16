extends GutTest

const CFG := {"grid": 72, "cell": 1.0, "rooms": 5, "room_radius_min": 6.0, "room_radius_max": 8.5, "corridor_width": 3.6, "room_gap": 8.0}


func _flood_count(g: CaveGen, start: Vector2i) -> int:
	var seen := {}
	var stack: Array[Vector2i] = [start]
	seen[start] = true
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if g.is_floor(n.x, n.y) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen.size()


func test_many_seeds_produce_valid_connected_caves() -> void:
	for s in 40:
		var g := CaveGen.new()
		g.generate(s * 7919 + 3, CFG)
		assert_gte(g.rooms.size(), 4, "seed %d: huoneita %d" % [s, g.rooms.size()])
		var start: Vector2i = g.rooms[0]["center"]
		assert_true(g.is_floor(start.x, start.y), "seed %d: aloitusruutu on lattiaa" % s)
		assert_eq(_flood_count(g, start), g.floor_count(), "seed %d: kaikki lattia yhtenäinen" % s)
		for r in g.rooms:
			var c: Vector2i = r["center"]
			assert_true(g.is_floor(c.x, c.y), "seed %d: huoneen keskusta on lattiaa" % s)
		# reunat ovat seinää
		for i in g.w:
			assert_false(g.is_floor(i, 0))
			assert_false(g.is_floor(0, i))
			assert_false(g.is_floor(i, g.h - 1))


func test_same_seed_same_cave() -> void:
	var a := CaveGen.new()
	var b := CaveGen.new()
	a.generate(12345, CFG)
	b.generate(12345, CFG)
	assert_eq(a.floor_cells, b.floor_cells)
	var c := CaveGen.new()
	c.generate(54321, CFG)
	assert_ne(a.floor_cells, c.floor_cells)


func test_caves_are_irregular_not_boxes() -> void:
	var g := CaveGen.new()
	g.generate(99, CFG)
	# Epäsäännöllisyys: huoneen reunalla etäisyys keskustasta vaihtelee selvästi
	var c: Vector2i = g.rooms[0]["center"]
	var radii: Array[float] = []
	for a in 16:
		var ang := TAU * a / 16.0
		var r := 0.0
		while g.is_floor(c.x + int(cos(ang) * r), c.y + int(sin(ang) * r)) and r < 30.0:
			r += 0.5
		radii.append(r)
	assert_gt(radii.max() - radii.min(), 2.0, "huoneen reuna ei ole tasainen: %s" % str(radii))


func test_distance_field_marks_wall_edge() -> void:
	var g := CaveGen.new()
	g.generate(5, CFG)
	var c: Vector2i = g.rooms[0]["center"]
	assert_gt(g.dist_to_wall(c.x, c.y), 2, "keskusta on kaukana seinistä")
