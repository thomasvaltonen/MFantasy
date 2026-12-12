extends Node
## Kehittäjätyökalu: kykyjen (suojaus, rynnäkkö, avunhuuto) näkyvyys pelaajan kamerasta aloitusalueella.
## Käyttö: godot --path . debug/shots/ability_shot.tscn -- <kansio>
var w: Node
var player: Player
var dir := ""


func _ready() -> void:
	dir = OS.get_cmdline_user_args()[0]
	GameState.new_world(4321)
	GameState.autosave_enabled = false
	GameState.dry_start = true
	GameState.intro_pending = false
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	var g := 0
	while (w.get("region") == null or not Events.enemy_died.is_connected(w.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.immortal = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	await _frames(90)
	var spot := _open_spot(5.0)
	var look := spot - player.global_position
	player._yaw = atan2(-look.x, -look.z)
	player.facing = player._yaw
	await _frames(30)
	if "--sheets" in OS.get_cmdline_user_args():
		await _sheet_shots()
		get_tree().quit()
		return
	if "--ground" in OS.get_cmdline_user_args():
		await _ground_shots()
		get_tree().quit()
		return
	# 1: suojaus pystyssä, torjunta ja murtuminen
	var e := _enemy("helmed_skeleton", _open_spot(2.2))
	e.state = Enemy.S.CHASE
	e._update_shield()
	_freeze(e)
	await _frames(20)
	await _snap("1_guard_up")
	_hit(e, false)
	await _frames(6)
	await _snap("2_blocked")
	await _frames(70)
	e.state = Enemy.S.CHASE
	_hit(e, true)
	await _frames(6)
	await _snap("3_broken")
	e.free()
	await _frames(70)
	# 2: rynnäkkö: lataus ja syöksy
	e = _enemy("horned_boneguard", spot)
	await _frames(5)
	e.state = Enemy.S.ADV
	e._adv_t = 0.0
	e._adv_dir = Vector3.ZERO
	e._begin_ability(e._adv_cfg())
	await _frames(45)
	await _snap("4_charge_windup")
	await _frames(26)
	await _snap("5_charge_rush")
	e.free()
	await _frames(90)
	# 3: avunhuuto: huuto ja vastaus
	e = _enemy("hooded_skeleton", spot)
	var kin := _enemy("rattling_skeleton", _open_spot(7.0, 5))
	_freeze(kin)
	await _frames(5)
	e.state = Enemy.S.ADV
	e._adv_t = 0.0
	e._adv_dir = Vector3.ZERO
	e._begin_ability(e._adv_cfg())
	await _frames(55)
	await _snap("6_call_shout")
	await _frames(60)
	await _snap("7_call_answered")
	get_tree().quit()


## Verkko ja hiillos: varoitus lattiassa ja jälki sen jälkeen.
func _ground_shots() -> void:
	for pair in [["cave_spider", "web"], ["cinder_imp", "embers"]]:
		var e := _enemy(pair[0], _open_spot(4.5))
		await _frames(5)
		var a: Dictionary = DataDB.survival["advantages"][pair[1]]
		var art := EnemyArt.new(e)
		e.set_physics_process(false)
		art.begin(pair[1], a)
		art._t = float(a["telegraph_s"]) * 0.6
		art._zone.set_progress(0.6)
		await _frames(20)
		await _snap(pair[1] + "_1_warning")
		GroundPatch.lay(w.region, art._aim, pair[1], a, 0.0, "x", player)
		art.clear()
		await _frames(25)
		await _snap(pair[1] + "_2_patch")
		e.free()
		for g in get_tree().get_nodes_in_group("ground_patches"):
			g.free()
		await _frames(60)


## The sprite-sheet effects: abilities run for real, then one blow on each kind of body.
func _sheet_shots() -> void:
	var adv: Dictionary = DataDB.survival["advantages"]
	player._yaw += 0.35   # the goblin would otherwise stand in front of everything
	player._pitch = -0.38
	for run in [["cave_spider", "web", [100, 40]], ["cinder_imp", "embers", [100, 20]], ["marsh_rat", "burrow", [8, 40, 30]],
			["grave_lich", "drain", [45, 40]], ["crystal_imp", "volley", [62, 10]], ["rattling_skeleton", "reknit", [40, 60]]]:
		var e := _enemy(run[0], _open_spot(4.5))
		await _frames(5)
		e._player = player
		e._adv_kind = run[1]
		e.state = Enemy.S.ADV
		e._adv_t = 0.0
		e._adv_dir = Vector3.ZERO
		e._art = EnemyArt.new(e)
		e._art.begin(run[1], adv[run[1]])
		var i := 0
		for wait in run[2]:
			await _frames(wait)
			i += 1
			await _snap("%s_%d" % [run[1], i])
		if is_instance_valid(e):
			e._art.clear()
			e.free()
		for g in get_tree().get_nodes_in_group("ground_patches"):
			g.free()
		await _frames(90)
	var a := {"radius": 1.1, "hold_s": 6.0, "tick_s": 0.5}
	GroundPatch.lay(w.region, _open_spot(4.0), "firewall", a, 0.0, "", player)
	await _frames(25)
	await _snap("firewall")
	for g in get_tree().get_nodes_in_group("ground_patches"):
		g.free()
	Flipbook.once(w.region, "shadow_puff", 2.6, _open_spot(3.5) + Vector3(0, 0.7, 0))
	await _frames(14)
	await _snap("shadow_puff")
	for species in ["rock_lizard", "cave_spider", "rattling_skeleton", "young_golem", "cursed_goblin"]:
		var e := _enemy(species, _open_spot(2.4))
		_freeze(e)
		await _frames(20)
		_hit(e, false)
		await _frames(7)
		await _snap("hit_%s_light" % species)
		await _frames(60)
		_hit(e, true)
		await _frames(9)
		await _snap("hit_%s_heavy" % species)
		e.free()
		await _frames(40)


func _freeze(e: Enemy) -> void:
	e.set_physics_process(false)
	var to := player.global_position - e.global_position
	e._facing = atan2(-to.x, -to.z)
	e._model.rotation.y = e._facing
	if e._shield != null:
		e._shield.rotation.y = e._facing


func _hit(e: Enemy, heavy: bool) -> void:
	player.state = Player.State.ATTACK
	player._atk_heavy = heavy
	e.take_hit(2.0, player.global_position, 0.0, heavy, false, false, player)
	player.state = Player.State.MOVE


func _enemy(species: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = w.region.id
	w.region.add_child(e)
	e.global_position = at
	var to := player.global_position - at
	e._facing = atan2(-to.x, -to.z)
	e.max_hp = 500.0
	e.hp = 500.0
	return e


func _open_spot(dist: float, skip := 0) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var left := skip
	for i in 32:
		var a := TAU * i / 32.0
		var p: Vector3 = w.region.floor_near(player.global_position.x + cos(a) * dist, player.global_position.z + sin(a) * dist, player.global_position.y + 1.0)
		if p.y == -INF or absf(p.y - player.global_position.y) > 0.6:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), player.global_position + Vector3(0, 0.8, 0), 1)
		q.exclude = [player.get_rid()]
		if space.intersect_ray(q).is_empty():
			if left <= 0:
				return p + Vector3(0, 0.05, 0)
			left -= 1
	return player.global_position + Vector3(dist, 0.1, 0)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540)
	DirAccess.make_dir_recursive_absolute(str(dir.path_join(label + ".png")).get_base_dir())   # output folders under debug/output are created on demand
	img.save_png(dir.path_join(label + ".png"))
