extends Node
## Kehittäjätyökalu: pelaajan uusien taitojen näkyvyys pelaajan kamerasta aloitusalueella.
## Käyttö: godot --path . debug/skill_shot.tscn -- <kansio>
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
	var spot := _open_spot(6.0)
	var look := spot - player.global_position
	player._yaw = atan2(-look.x, -look.z)
	player.facing = player._yaw
	await _frames(30)
	var e := _enemy("rattling_skeleton", spot)
	e.set_physics_process(false)
	if OS.get_cmdline_user_args().has("--arts"):
		e.free()
		for spec in [["golem_large", "spikes", 0.9, 1.45], ["marsh_rat", "burrow", 1.4, 2.7], ["grave_lich", "drain", 0.8, 1.8]]:
			var foe := _enemy(spec[0], spot)
			foe.set_physics_process(false)
			await _frames(30)
			foe._player = player
			foe._adv_kind = spec[1]
			foe.state = Enemy.S.ADV
			foe._art = EnemyArt.new(foe)
			foe._art.begin(spec[1], foe._adv_cfg())
			var t := 0.0
			for shot in [spec[2], spec[3]]:
				while t < float(shot) and foe.state == Enemy.S.ADV:
					t += 1.0 / 60.0
					foe._art.tick(1.0 / 60.0, foe._adv_cfg())
					foe.move_and_slide()
					await get_tree().physics_frame
				await _frames(8 if foe.state != Enemy.S.ADV else 0)
				await _snap("%s_%d" % [spec[1], int(float(shot) * 10)])
			foe.free()
			await _frames(200)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--combat"):
		var near := player.global_position + (spot - player.global_position).normalized() * 2.0
		e.free()
		for kind in ["rattling_skeleton", "glow_spider"]:
			var foe := _enemy(kind, near)
			foe.set_physics_process(false)
			await _frames(30)
			foe.take_hit(5.0, player.global_position, 0.0, true, false, false, player)
			await _frames(5)
			await _snap("impact_" + kind)
			await _frames(60)
			foe.free()
		var right := player._camera.global_transform.basis.x
		Fx.hurt.emit(right, 0.2)
		await _frames(4)
		await _snap("hurt_from_right")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--summon"):
		e.set_physics_process(true)
		await _frames(20)
		e.root(6.0)
		await _frames(20)
		await _snap("6_root")
		player._effect_summon(DataDB.skills["summon_elemental"]["active"]["effect"], 1.0)
		player._summon.global_position = _open_spot(3.0, 3)
		await _frames(30)
		await _snap("7_summon")
		player._summon.command(e)
		await _frames(50)
		await _snap("8_summon_attacks")
		await _frames(45)
		await _snap("9_summon_attacks")
		get_tree().quit()
		return
	player._effect_fireball(DataDB.skills["fireball"]["active"]["effect"], 1.0)
	await _frames(12)
	await _snap("1_fireball")
	await _frames(10)
	await _snap("2_burst")
	await _frames(60)
	player._effect_spit(DataDB.skills["venom_breath"]["active"]["effect"], 1.0)
	await _frames(12)
	await _snap("3_spit")
	await _frames(60)
	PreyMist.show_on(e, e.body_radius, e.body_height, 4.0)
	var far := _enemy("rattling_skeleton", player.global_position + (spot - player.global_position) * 2.5)
	far.set_physics_process(false)
	PreyMist.show_on(far, far.body_radius, far.body_height, 4.0)
	await _frames(50)
	await _snap("4_mist")
	await _frames(200)
	player._effect_bloodlust(DataDB.skills["blood_rush"]["active"]["effect"], 1.0)
	await _frames(40)
	await _snap("5_bloodlust")
	get_tree().quit()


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
	img.save_png(dir.path_join(label + ".png"))
