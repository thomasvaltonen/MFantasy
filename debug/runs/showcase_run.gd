extends Node
## Kehittäjätyökalu: kulkee showcase-polun oikeassa ikkunassa (valikko, uusi maailma, intro, uinti, alku, evoluutio, taistelu, valikot, kuolema, jatka),
## ottaa kuvat ja kirjaa nykäykset. Aja eristetyllä APPDATA-kansiolla (ei koske pelaajan maailmoihin):
##   APPDATA=<tmp> godot --path . --resolution 1920x1080 debug/runs/showcase_run.tscn -- <kuvakansio>
## Tulosteet: "SC ..." (vaiheet ja havainnot), "SPIKE ..." (yli 100 ms:n kuva).

var out := ""
var stage := "boot"
var _shot_n := 0
var _spikes := {}
var _frames := {}
var _time := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://showcase"
	DirAccess.make_dir_recursive_absolute(out)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_drive.call_deferred()


var _last_usec := 0


func _process(delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	if _last_usec > 0:
		delta = float(now_usec - _last_usec) / 1000000.0
	_last_usec = now_usec
	_frames[stage] = int(_frames.get(stage, 0)) + 1
	_time[stage] = float(_time.get(stage, 0.0)) + delta
	if delta > 0.1:
		_spikes[stage] = int(_spikes.get(stage, 0)) + 1
		print("SPIKE %s %d ms" % [stage, int(delta * 1000.0)])


func _stage(n: String) -> void:
	stage = n
	print("SC stage ", n, " t=", Time.get_ticks_msec() / 1000)


func shot(name: String) -> void:
	_shot_n += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, _shot_n, name])
	_last_usec = 0   # kuvan tallennus ei ole pelin nykäys


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func key(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait(0.12)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await wait(0.1)


func esc() -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait(0.15)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await wait(0.1)


func world() -> Node:
	var s := get_tree().current_scene
	return s if s is World else null


func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func hud() -> Hud:
	var w := world()
	return w.get("hud") if w != null else null


func face(p: Player, target: Vector3, pitch_deg := INF) -> void:
	var to := target - p.global_position
	p._yaw = atan2(-to.x, -to.z)
	p.facing = p._yaw
	var cam_to := target - p._camera.global_position
	p.look_pitch(pitch_deg if pitch_deg != INF else clampf(rad_to_deg(atan2(cam_to.y, Vector2(cam_to.x, cam_to.z).length())), -45.0, 30.0))


func walk_to(target: Vector3, stop := 2.0, max_s := 12.0) -> bool:
	var p := player()
	var t := 0.0
	Input.action_press("move_forward")
	while t < max_s and p.global_position.distance_to(target) > stop:
		face(p, target, -12.0)
		await wait(0.2)
		t += 0.2
	Input.action_release("move_forward")
	return p.global_position.distance_to(target) <= stop + 0.5


func nearest(group: String, filter := Callable()) -> Node3D:
	var p := player()
	var best: Node3D = null
	var bd := INF
	for n in get_tree().get_nodes_in_group(group):
		var n3 := n as Node3D
		if n3 == null or (filter.is_valid() and not filter.call(n3)):
			continue
		var d := n3.global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = n3
	return best


func put_near(target: Vector3, dist: float) -> bool:
	var p := player()
	var reg: Region = world().get("region")
	for k in 16:
		var a := TAU * k / 16.0
		var g := reg.floor_physical(target.x + cos(a) * dist, target.z + sin(a) * dist, target.y + 1.5)
		if g.y == -INF or absf(g.y - target.y) > 2.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(g + Vector3(0, 1.0, 0), target + Vector3(0, 0.8, 0), 1)
		if p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			p.global_position = g + Vector3(0, 0.1, 0)
			p.velocity = Vector3.ZERO
			face(p, target, -10.0)
			return true
	return false


func _drive() -> void:
	var root := get_tree().root
	get_parent().remove_child(self)
	root.add_child(self)
	_stage("menu")
	get_tree().change_scene_to_file("res://ui/start_screen.tscn")
	await wait(5.0)
	await shot("start")
	get_tree().current_scene.call("_show_credits")
	await wait(0.8)
	await shot("credits")
	var start := get_tree().current_scene
	start.call("_show_play")
	await wait(1.0)
	await shot("play_menu")
	_stage("new_world")
	var t0 := Time.get_ticks_msec()
	start.call("_start_new_world")
	await wait(3.0)
	await shot("loading")
	_stage("intro")
	var i := 0
	while world() == null or player() == null or player().process_mode == Node.PROCESS_MODE_DISABLED:
		await wait(1.0)
		i += 1
		if i % 8 == 0:
			await shot("intro")
		if i > 200:
			print("SC BLOCKER no control after 200 s")
			break
	print("SC control after ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	_stage("swim")
	await wait(1.5)
	await shot("control")
	var p := player()
	Input.action_press("move_forward")
	var t := 0.0
	while (p.swimming or not p.is_on_floor()) and t < 25.0:
		await wait(0.5)
		t += 0.5
		if int(t * 2) == 5:
			await shot("swimming")
	await wait(0.6)
	Input.action_release("move_forward")
	print("SC ashore after ", t, " s swimming=", p.swimming, " pos ", p.global_position.snapped(Vector3.ONE * 0.1))
	await shot("ashore")
	_stage("mushrooms")
	await wait(5.5)
	var m := nearest("pickups", func(n: Node3D) -> bool: return (n as Pickup).item_id == "glow_mushroom")
	if m == null:
		print("SC BLOCKER no mushrooms")
	else:
		face(p, m.global_position)
		await wait(1.0)
		await shot("look_mushrooms")
		var ok := await walk_to(m.global_position, 1.6, 15.0)
		print("SC walked to mushroom ", ok, " d=", p.global_position.distance_to(m.global_position))
		face(p, m.global_position + Vector3(0, 0.15, 0))
		await wait(0.6)
		await shot("at_mushroom")
		await key("appraise")
		await wait(1.5)
		await shot("inspected")
		await esc() if hud() != null and hud()._menu.visible else null
		face(p, m.global_position + Vector3(0, 0.15, 0), -25.0)
		await key("interact")
		await wait(2.0)
		await shot("ate")
		print("SC level ", GameState.run.progression.level, " can_evolve ", GameState.run.can_evolve(), " xp ", GameState.run.progression.xp)
		await wait(6.0)
		await shot("evolve_ready")
	_stage("evolve")
	if not GameState.run.can_evolve():
		print("SC level-up path failed, forcing XP")
		GameState.run.add_xp(1000.0)
		await wait(2.0)
	await key("evolve")
	await wait(1.0)
	await shot("evo_menu")
	var btn: Button = null
	for b in hud()._evo_menu.find_children("Evolve", "Button", true, false):
		if (b as Button).visible and not (b as Button).disabled:
			btn = b
			break
	if btn == null:
		print("SC BLOCKER no evolution button")
	else:
		btn.pressed.emit()
		await wait(3.0)
		await shot("evolving")
		t = 0.0
		while (p.evolving != "" or GameState.run.form_id == "goblin_baby") and t < 60.0:
			await wait(1.0)
			t += 1.0
			if int(t) == 12:
				await shot("evolution")
		await wait(2.0)
		await shot("evolved")
		print("SC evolved to ", GameState.run.form_id, " after ", t, " s")
	_stage("explore")
	await wait(1.0)
	var enemy := nearest("enemies", func(n: Node3D) -> bool: return not (n as Enemy).is_dead and not (n as Enemy).is_giant)
	if enemy != null:
		var e := enemy as Enemy
		print("SC nearest enemy ", e.monster_id, " d=", p.global_position.distance_to(e.global_position))
		if put_near(e.global_position, 9.0):
			await wait(0.8)
			await shot("enemy_far")
			await key("sneak")
			await wait(2.0)
			await shot("sneak")
			await key("sneak")
		_stage("fight")
		if is_instance_valid(e) and put_near(e.global_position, 2.0):
			for k in 14:
				if not is_instance_valid(e) or e.is_dead or p.state == Player.State.DEAD:
					break
				p.immortal = true   # botti ei saa kuolla kesken polun
				face(p, e.global_position + Vector3(0, 0.4, 0), -10.0)
				await key("attack_light")
				await wait(0.45)
				if k == 3:
					await shot("fight")
			await shot("fight_end")
			print("SC fight enemy_dead=", not is_instance_valid(e) or e.is_dead, " player_hp=", p.vitals.hp)
	for en in get_tree().get_nodes_in_group("enemies"):
		if (en as Node3D).global_position.distance_to(p.global_position) < 25.0:
			en.queue_free()   # loput vaiheet ilman häirintää
	p.immortal = false
	p.vitals.heal(100000.0)
	_stage("loot")
	var st := nearest("stashes")
	if st != null and put_near(st.global_position, 1.4):
		await wait(0.8)
		await shot("stash")
		Input.action_press("interact")
		await key("interact")
		await wait(3.0)
		Input.action_release("interact")
		await shot("stash_after")
		if hud().modal_open():
			await esc()
	var chest := nearest("inspectables", func(n: Node3D) -> bool: return n is LootChest and not (n is Stash))
	if chest != null and put_near(chest.global_position, 1.6):
		await wait(0.8)
		await shot("chest")
		await key("interact")
		await wait(1.0)
		await shot("chest_open")
		if hud().modal_open():
			await esc()
	_stage("menus")
	await key("menu")
	await wait(0.8)
	await shot("menu_main")
	for b in hud()._menu.find_children("*", "Button", true, false):
		if (b as Button).text == "Skills" and (b as Button).is_visible_in_tree():
			(b as Button).pressed.emit()
			await wait(0.6)
			break
	for mb in hud()._menu.find_children("MergeSkills", "Button", true, false):
		(mb as Button).pressed.emit()
		await wait(0.8)
		await shot("menu_merge")
	for name in ["SKILLS", "SETTINGS"]:
		for b in hud()._menu.find_children("*", "Button", true, false):
			if (b as Button).text.to_upper() == name and (b as Button).is_visible_in_tree():
				(b as Button).pressed.emit()
				await wait(0.6)
				await shot("menu_" + name.to_lower())
				break
	await esc()
	GameState.world.flags["map"] = true
	await key("map")
	await wait(1.0)
	await shot("map")
	await esc()
	await wait(0.5)
	await esc()
	await wait(0.6)
	await shot("pause")
	await esc()
	await wait(0.5)
	_stage("death")
	p.take_hit(9999.0, p.global_position + Vector3(1, 0, 0), 0.0, "showcase")
	await wait(4.0)
	await shot("death")
	print("SC dead=", p.state == Player.State.DEAD)
	await key("retry")
	t = 0.0
	while (world() == null or player() == null or player() == p) and t < 60.0:
		await wait(1.0)
		t += 1.0
	await wait(5.0)
	await shot("respawn")
	p = player()
	if p != null:
		print("SC respawn pos ", p.global_position.snapped(Vector3.ONE * 0.1), " form ", GameState.run.form_id)
		Input.action_press("move_forward")
		await wait(9.0)
		Input.action_release("move_forward")
		await wait(1.0)
		await shot("respawn_ashore")
		print("SC saved ", GameState.save_if_safe())
		_stage("continue")
		var wid := Worlds.current_id
		hud()._to_main_menu()
		await wait(4.0)
		await shot("menu_again")
		get_tree().current_scene.call("_show_play")
		await wait(1.0)
		await shot("play_menu_again")
		get_tree().current_scene.call("_on_continue", wid)
		t = 0.0
		while (world() == null or player() == null) and t < 60.0:
			await wait(1.0)
			t += 1.0
		await wait(6.0)
		await shot("continued")
		print("SC continued pos ", player().global_position.snapped(Vector3.ONE * 0.1) if player() != null else Vector3.ZERO)
	for s in _time:
		print("SC perf %s: %.1f s, avg %.1f fps, spikes %d" % [s, _time[s], float(_frames[s]) / maxf(float(_time[s]), 0.001), int(_spikes.get(s, 0))])
	print("SC done")
	get_tree().quit()
