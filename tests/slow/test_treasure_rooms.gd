extends GutTest
## The stone kin's vault (6.12.2026), the cave's only treasure room (world/ruin_vault.gd): carved space, the chest inside, two mechanisms
## (bracket -> outer door, both statues facing the way in -> inner door) and their state kept in WorldState.flags.


func _build(rid: String) -> Region:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(rid, false)
	var frames := 0
	while not done[0] and frames < 6000:
		frames += 1
		await get_tree().physics_frame
	return r


func _vault(r: Region) -> RuinVault:
	for c in r.get_children():
		if c is RuinVault:
			return c
	return null


func test_one_vault_in_the_whole_cave() -> void:
	var n := 0
	for rid in DataDB.regions["regions"]:
		for tr in DataDB.region_def(rid)["treasure_rooms"]:
			n += 1
			assert_eq(str(tr["style"]), "vault", "%s %s: the only treasure room is the vault" % [rid, tr["id"]])
	assert_eq(n, 1, "one treasure room in the cave")


func test_vault_is_carved_and_walkable_from_the_hall_door_to_the_chest() -> void:
	var d := DataDB.region_def("r4")
	var sdf := CaveSdf.new(d["cave"])
	var tr: Dictionary = d["treasure_rooms"][0]
	var o: Array = tr["origin"]
	var fy := float(o[1])
	# along the vault's own axis from its front door to the chest: air at head height, floor at the vault's level
	var turn := Basis(Vector3.UP, deg_to_rad(float(tr.get("yaw", 0.0))))
	var from := Vector3(o[0], o[1], o[2])
	var length := Vector2(float(tr["pos"][0]) - from.x, float(tr["pos"][2]) - from.z).length()
	var z := 0.6
	while z < length:
		var p := from + turn * Vector3(0.0, 0.0, z)
		assert_lt(sdf.air(Vector3(p.x, fy + 1.2, p.z)), 0.0, "air %.1f m in" % z)
		var fl := sdf.floor_y(p.x, p.z, fy + 1.0, fy - 2.0, 0.05)
		assert_lt(absf(fl - fy), 0.25, "level floor %.1f m in (%.2f vs %.2f)" % [z, fl, fy])
		z += 0.5


func test_mechanisms_open_the_doors_and_the_state_is_kept() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	var v := _vault(r)
	assert_not_null(v, "the vault is built in r4")
	if v == null:
		return
	var chest: LootChest = null
	for c in r.get_children():
		if c is LootChest and str((c as LootChest)._state().get("room", "")) == "t1":
			chest = c
	assert_not_null(chest, "the vault's chest exists")
	if chest != null:
		assert_eq(chest.open_role, "chest_stone_open", "the vault's chest is the stone kit's chest")
	var lever: VaultLever = null
	var statues: Array = []
	for c in v.get_children():
		if c is VaultLever:
			lever = c
		elif c is VaultStatue:
			statues.append(c)
	assert_not_null(lever)
	assert_eq(statues.size(), 2)
	assert_false(v.outer_open())
	assert_false(v.inner_open())
	assert_ne(lever.prompt(), "", "the bracket can be pulled")
	lever.interact(null)
	assert_false(v.outer_open(), "without the three seals of the heir trials the bracket does not move (world/city/heir_trials.gd)")
	for id in HeirTrials.TRIALS:
		Quests.set_story(GameState.world, "trial_" + id, 1.0)
	lever.interact(null)
	assert_true(v.outer_open(), "the bracket opens the outer door")
	assert_true(HeirTrials.is_heir(), "opening the vault makes the player the city's heir")
	assert_eq(lever.prompt(), "", "pulled once")
	for st in statues:
		var guard := 0
		while (st as VaultStatue).turns % 4 != 0 and guard < 4:
			guard += 1
			(st as VaultStatue).interact(null)
			await get_tree().create_timer(0.9).timeout   # the quarter turn takes 0.7 s
	assert_true(v.inner_open(), "both guardians facing the way in open the inner door")
	for st in statues:
		assert_eq((st as VaultStatue).prompt(), "", "solved: the statues no longer turn")
	# a new build of the region from the same world keeps the doors open (the first build stays until the test ends: freeing a freshly
	# tinted mesh mid-test makes the renderer warn)
	var flags: Dictionary = GameState.world.flags.duplicate()
	var r2: Region = await _build("r4")
	var v2 := _vault(r2)
	assert_eq(GameState.world.flags, flags)
	assert_true(v2.outer_open() and v2.inner_open(), "opened doors stay open")
	for c in v2.get_children():
		if c is Node3D and (c as Node3D).has_meta("slab"):
			assert_false((c as Node3D).visible, "an open door's slab is gone")
