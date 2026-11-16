extends GutTest


func test_all_masks_have_a_tile() -> void:
	assert_lte(Tileset.missing_masks().size(), 1, "puuttuvat maskit: %s" % str(Tileset.missing_masks()))
	for m in Tileset.missing_masks():
		assert_not_null(Tileset.wall_mesh(m), "varavalinta puuttuvalle maskille " + m)


func test_mask_for_isolated_and_surrounded() -> void:
	assert_eq(Tileset.mask_for(5, 5, func(_x, _y): return false), "00000000")
	assert_eq(Tileset.mask_for(5, 5, func(_x, _y): return true), "11111111")


func test_diagonal_bits_need_both_cardinals() -> void:
	# vain (-1,+1)-diagonaali (indeksi 1) seinää, pääsuunnat avoimia -> nollataan
	var only_diag := func(x, y): return x == 4 and y == 6
	assert_eq(Tileset.mask_for(5, 5, only_diag), "00000000")
	# (-1,0), (0,+1) ja diagonaali (-1,+1) seinää -> diagonaali säilyy (indeksit 0,1,2)
	var corner := func(x, y): return (x == 4 and y == 5) or (x == 5 and y == 6) or (x == 4 and y == 6)
	assert_eq(Tileset.mask_for(5, 5, corner), "11100000")


## Pintanormaalit osoittavat avoimelle puolelle eli pois seinänaapureista.
func _mean_normal(m: Mesh) -> Vector2:
	var arr := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var sum := Vector2.ZERO
	var n := 0
	for i in verts.size():
		if absf(norms[i].y) < 0.5 and verts[i].y > 0.3:
			sum += Vector2(norms[i].x, norms[i].z)
			n += 1
	return sum / maxf(n, 1.0)


func test_open_side_matches_mesh_normals() -> void:
	# Maski -> seinänaapurien suunnat testin Tileset.DIRS:n mukaan; normaalin pitää osoittaa pois niistä.
	for mask in ["10100000", "00101000", "00001010", "10000010", "11100000", "00111000"]:
		var wall_dir := Vector2.ZERO
		for i in 8:
			if mask[i] == "1":
				wall_dir += Vector2(Tileset.DIRS[i])
		var nrm := _mean_normal(Tileset.wall_mesh(mask))
		assert_lt(nrm.dot(wall_dir), 0.0, "maski %s: normaalin pitää osoittaa pois seinistä (%s vs %s)" % [mask, str(nrm), str(wall_dir)])


func test_wall_mesh_falls_back_gracefully() -> void:
	assert_not_null(Tileset.wall_mesh("00000000"))
	assert_not_null(Tileset.wall_mesh("11111111"))
	assert_not_null(Tileset.wall_mesh("10000000", 3))


func test_floor_meshes_exist() -> void:
	assert_not_null(Tileset.floor_mesh("Dirt"))
	assert_not_null(Tileset.floor_mesh("Claimed"))
