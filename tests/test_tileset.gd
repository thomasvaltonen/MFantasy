extends GutTest


func test_all_masks_have_a_tile() -> void:
	assert_lte(Tileset.missing_masks().size(), 1, "puuttuvat maskit: %s" % str(Tileset.missing_masks()))
	for m in Tileset.missing_masks():
		assert_not_null(Tileset.wall_mesh(m), "varavalinta puuttuvalle maskille " + m)


func test_mask_for_isolated_and_surrounded() -> void:
	assert_eq(Tileset.mask_for(5, 5, func(_x, _y): return false), "00000000")
	assert_eq(Tileset.mask_for(5, 5, func(_x, _y): return true), "11111111")


func test_diagonal_bits_need_both_cardinals() -> void:
	# vain NE-diagonaali (1,1) seinää, pääsuunnat avoimia -> diagonaali nollataan
	var only_diag := func(x, y): return x == 6 and y == 6
	assert_eq(Tileset.mask_for(5, 5, only_diag), "00000000")
	# +Z ja +X sekä diagonaali seinää -> diagonaali säilyy
	var corner := func(x, y): return (x == 5 and y == 6) or (x == 6 and y == 5) or (x == 6 and y == 6)
	assert_eq(Tileset.mask_for(5, 5, corner), "11100000")


func test_wall_mesh_falls_back_gracefully() -> void:
	assert_not_null(Tileset.wall_mesh("00000000"))
	assert_not_null(Tileset.wall_mesh("11111111"))
	assert_not_null(Tileset.wall_mesh("10000000", 3))


func test_floor_meshes_exist() -> void:
	assert_not_null(Tileset.floor_mesh("Dirt"))
	assert_not_null(Tileset.floor_mesh("Claimed"))
