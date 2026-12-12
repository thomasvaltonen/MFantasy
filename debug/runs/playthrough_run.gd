extends Node
## Läpipeluun mittari (yötyö 4.12.2026): uusi peli -> kriittinen reitti luolan läpi ulos (r1 -> r2 -> r3 -> r6) kävelyverkkoa pitkin.
## Siirtymät käynnistetään kuten pelaajan E-painallus (World._on_transition), kun botti on siirtymän vieressä.
## Mittaa: siirtymät ja latausajat, jumit (paikka ei vaihdu), jumisiirrot, putoamiset alueen alle, vahingon (pelaaja on kuolematon,
## mutta "kuolettavat hetket" = HP olisi mennyt nollaan), tallennus -> lataus kesken reitin, checkpointin kirjoituksen ulkona,
## kuoleman checkpointin jälkeen ja paluun. Tulostaa rivin "PLAYTHROUGH {json}". Lokivirheet laskee kääre tools/playthrough.js.
## Käyttö: godot --headless --path . debug/runs/playthrough_run.tscn -- <siemen> [aikaraja_s_per_alue]

const ROUTE := [["r1", "to_r2"], ["r2", "to_r3"], ["r3", "to_r6"]]
## Muoto (7.12.2026): PLAY_FORM=goblin_brute PLAY_LEVEL=1 -> botti kulkee annettuna muotona ja tasolla (luolasta ulos 1. evoluutiona;
## lethal_moments kertoo, olisiko muoto kuollut matkalla).
## Sivuhaara (6.12.2026, docs/plans/world/suunnitelma_torni.md T6): PLAY_BRANCH=r5 -> r3:sta torniin ja hyllypolkua laelle; ei ulkoaluetta.
const BRANCH_R5 := [["r1", "to_r2"], ["r2", "to_r3"], ["r3", "to_r5"]]
const BRANCH_R4 := [["r1", "to_r2"], ["r2", "to_r4"]]

var w: World
var rep := {"seed": 0, "finished": false, "stopped_at": "", "why": "", "regions": [], "falls": 0, "lethal_moments": 0, "damage": 0.0, "save_load": {}, "checkpoint": {}, "death_return": {}}
var _seg: Dictionary = {}
var _limit := 420.0
var _hp_window: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var s := int(a[0]) if a.size() > 0 else 1
	_limit = float(a[1]) if a.size() > 1 else 420.0
	rep["seed"] = s
	Intro.prologue_enabled = false
	Instinct.enabled = false
	GameState.new_world(s)
	GameState.intro_pending = false
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	Events.took_damage.connect(_on_damage)
	_run.call_deferred()


func _on_damage(_t: String, amount: float) -> void:
	rep["damage"] = float(rep["damage"]) + amount
	if _seg.has("region"):
		_seg["damage"] = float(_seg.get("damage", 0.0)) + amount
		var hitters: Dictionary = _seg["hitters"]
		var near := _nearest_enemy()
		hitters[near] = int(hitters.get(near, 0)) + 1
		if not _seg.has("first_hit_s"):
			_seg["first_hit_s"] = snappedf(Time.get_ticks_msec() / 1000.0 - float(_seg["t0"]), 0.1)
			_seg["first_hit_by"] = near
	var now := Time.get_ticks_msec() / 1000.0
	_hp_window.append([now, amount])
	while not _hp_window.is_empty() and now - float(_hp_window[0][0]) > 20.0:
		_hp_window.pop_front()
	var sum := 0.0
	for x in _hp_window:
		sum += float(x[1])
	if w.player != null and sum >= w.player.vitals.max_hp:   # 20 s:n sisällä koko HP:n verran: olisi kuollut (ellei paennut/levännyt)
		rep["lethal_moments"] = int(rep["lethal_moments"]) + 1
		_hp_window.clear()
		if _seg.has("region"):
			_seg["lethal"] = int(_seg.get("lethal", 0)) + 1
			(_seg["lethal_at"] as Array).append([w.region.id if w.region != null else "", _snap(w.player.global_position)])


## Lähin elävä vihollinen (laji ja etäisyys metreinä): kuka luultavasti osui.
func _nearest_enemy() -> String:
	var best := ""
	var bd := INF
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or en.is_dead or w.player == null:
			continue
		var d := en.global_position.distance_to(w.player.global_position)
		if d < bd:
			bd = d
			best = en.monster_id
	return "%s@%dm" % [best, int(bd)] if best != "" else "?"


func _snap(v: Vector3) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1), snappedf(v.z, 0.1)]


func _wait_ready() -> bool:
	var g := 0
	while (w.region == null or w.player == null or w._traveling or not _built()) and g < 20000:
		g += 1
		if w.player != null:
			w.player.immortal = true
		await get_tree().physics_frame
	for _i in 30:
		await get_tree().physics_frame
	return w.region != null and w.player != null


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	if not await _wait_ready():
		return _finish("start", "world did not build")
	rep["start_load_s"] = (Time.get_ticks_msec() - t0) / 1000.0
	w.player.immortal = true
	_set_form()
	var branch := OS.get_environment("PLAY_BRANCH")
	rep["branch"] = branch
	var route: Array = ROUTE
	match branch:
		"r4":
			route = BRANCH_R4
		"r5":
			route = BRANCH_R5
		"":
			pass
		_:
			return _finish("start", "unknown branch: " + branch)
	for i in route.size():
		var rid: String = route[i][0]
		var tid: String = route[i][1]
		if w.region.id != rid:
			return _finish(rid, "expected region %s, in %s" % [rid, w.region.id])
		if rid == "r3":
			await _save_load_check()
		var ok: bool = await _walk_to(rid, tid)
		rep["regions"].append(_seg)
		if not ok:
			return _finish(rid, str(_seg.get("why", "")))
		var tr := _transition(tid)
		var nd: Dictionary = DataDB.region_def(str(tr.def["to"]))
		_seg["next_cached"] = nd.has("cave") and CaveWorld.is_cached(nd["cave"], "region_" + str(tr.def["to"]))
		_seg["warming"] = w._warm_thread != null and w._warm_thread.is_alive()
		var tl := Time.get_ticks_msec()
		w._on_transition(tr)
		await get_tree().process_frame
		if not await _wait_ready():
			return _finish(rid, "next region did not build")
		_seg["load_s"] = (Time.get_ticks_msec() - tl) / 1000.0
	if branch == "r4":
		await _walk_vault_approach()
		return
	if branch == "r5":
		if w.region.id != "r5":
			return _finish(w.region.id, "not in the tower area")
		var top: Array = DataDB.region_def("r5")["spaces"]["P"]["hall"]
		var ok_t: bool = await _walk_to("r5", "summit", w.region.floor_at(float(top[0]), float(top[2])))
		rep["regions"].append(_seg)
		if not ok_t:
			return _finish("r5", "summit: " + str(_seg.get("why", "")))
		rep["summit_y"] = snappedf(w.player.global_position.y, 0.1)
		rep["finished"] = true
		return _finish("", "")
	if w.region.id != "r6":
		return _finish(w.region.id, "not outside")
	await get_tree().create_timer(3.0).timeout
	rep["checkpoint"] = {"written": GameState.write_checkpoint()}   # stands in for the noon save
	if w.region.forest != null:   # metsätie luolansuulta kylän portille jalan (4.12.2026)
		var rs := w.region.forest.road_world(0.0, 0.0)
		var ok_v: bool = await _walk_to("r6", "road_start", w.region.floor_at(rs.x - 3.0, rs.z))
		rep["regions"].append(_seg)
		if not ok_v:
			return _finish("r6", "valley: " + str(_seg.get("why", "")))
		ok_v = await _walk_road()
		rep["regions"].append(_seg)
		if not ok_v:
			return _finish("r6", "forest road: " + str(_seg.get("why", "")))
	await _death_check()
	rep["finished"] = true
	_finish("", "")


## Reach the closed vault from the arrival point. The mechanism has its own test.
func _walk_vault_approach() -> void:
	var vault: RuinVault
	for node in get_tree().get_nodes_in_group("treasure_rooms"):
		if node is RuinVault and w.region.is_ancestor_of(node):
			vault = node
			break
	if vault == null:
		return _finish(w.region.id, "vault approach missing")
	var approach := vault.to_global(Vector3(0, 0, -2.5))
	var ok := await _walk_to(w.region.id, "vault_approach", approach)
	rep["regions"].append(_seg)
	rep["finished"] = ok
	_finish("" if ok else w.region.id, str(_seg.get("why", "")))


func _transition(tid: String) -> Transition:
	for n in get_tree().get_nodes_in_group("transitions"):
		var tr := n as Transition
		if tr != null and str(tr.def.get("id", "")) == tid:
			return tr
	return null


## Kävelee siirtymälle kävelyverkkoa pitkin. Jumi = paikka ei vaihdu 4 s; jumisiirto vie 4 m reittiä eteenpäin (kirjataan).
func _walk_to(rid: String, tid: String, goal_v := Vector3.INF) -> bool:
	_seg = {"region": rid, "to": tid, "stuck": [], "nudges": 0, "lethal": 0, "lethal_at": [], "damage": 0.0, "time_s": 0.0, "hitters": {}, "t0": Time.get_ticks_msec() / 1000.0}
	var goal: Vector3 = goal_v
	if goal_v == Vector3.INF:
		var tr := _transition(tid)
		if tr == null:
			_seg["why"] = "transition %s missing" % tid
			return false
		goal = tr.global_position
	var p := w.player
	var map: RID = w.region.get_world_3d().navigation_map
	var t := 0.0
	var last := p.global_position
	var still := 0.0
	var fails := 0
	var ymin: float = w.region.cave.sdf.bounds_min.y - 2.0 if w.region.cave != null else -1000.0
	while t < _limit:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		if p.global_position.y < ymin:
			rep["falls"] = int(rep["falls"]) + 1
			_seg["why"] = "fell below the area at %s" % str(_snap(p.global_position))
			_release()
			return false
		var gp := NavigationServer3D.map_get_closest_point(map, goal)
		if p.global_position.distance_to(goal) < 3.0 or (p.global_position.distance_to(gp) < 1.5 and p.global_position.distance_to(goal) < 5.0):
			_release()
			_seg["time_s"] = snappedf(t, 0.1)
			return true
		var path := NavigationServer3D.map_get_path(map, p.global_position, gp, true)
		var dir := Vector3.ZERO
		for q in path:
			if (q as Vector3).distance_to(p.global_position) > 1.2:
				dir = (q as Vector3) - p.global_position
				break
		if path.size() < 2 and p.global_position.distance_to(gp) > 3.0:
			_seg["why"] = "no walk path from %s to %s" % [str(_snap(p.global_position)), tid]
			_release()
			return false
		dir.y = 0.0
		if dir.length() < 0.01:
			dir = goal - p.global_position
			dir.y = 0.0
		p._yaw = atan2(-dir.x, -dir.z)
		Input.action_press("move_forward")
		if p.state == Player.State.MOVE and int(t) % 4 == 0:
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")
		still += dt
		if still >= 4.0:
			if p.global_position.distance_to(last) < 1.0:
				fails += 1
				(_seg["stuck"] as Array).append(_snap(p.global_position))
				var acc := 0.0
				var prev := p.global_position
				for q in path:
					acc += (q as Vector3).distance_to(prev)
					prev = q
					if acc >= 4.0:
						p.global_position = (q as Vector3) + Vector3(0, 0.3, 0)
						p.velocity = Vector3.ZERO
						_seg["nudges"] = int(_seg["nudges"]) + 1
						break
				if fails >= 12:
					_seg["why"] = "stuck for good near %s" % str(_snap(p.global_position))
					_release()
					return false
			last = p.global_position
			still = 0.0
	_seg["why"] = "time limit %.0f s, %.0f m from %s" % [_limit, p.global_position.distance_to(goal), tid]
	_release()
	return false


## Metsätie: suoraan tien keskilinjan pisteitä kohti (tiellä ei ole verkkoa); jumi -> 4 m eteenpäin tiellä.
func _walk_road() -> bool:
	_seg = {"region": "r6", "to": "village_gate", "stuck": [], "nudges": 0, "lethal": 0, "lethal_at": [], "damage": 0.0, "time_s": 0.0, "hitters": {}, "t0": Time.get_ticks_msec() / 1000.0}
	var f: ForestRoute = w.region.forest
	var p := w.player
	var gate_x := float(w.region.def["strip"]["village_x"]) - w.region.outdoor.village_radius
	var t := 0.0
	var last := p.global_position
	var still := 0.0
	var fails := 0
	while t < _limit * 2.0:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		var lx := p.global_position.x - f.position.x
		if p.global_position.y < f.position.y - 30.0:
			rep["falls"] = int(rep["falls"]) + 1
			_seg["why"] = "fell through the road at %s" % str(_snap(p.global_position))
			_release()
			return false
		if lx >= gate_x:
			_release()
			_seg["time_s"] = snappedf(t, 0.1)
			_seg["metres"] = snappedf(gate_x, 1.0)
			return true
		var aim := f.road_world(minf(lx + 6.0, gate_x + 2.0), 0.0)
		var dir := aim - p.global_position
		dir.y = 0.0
		p._yaw = atan2(-dir.x, -dir.z)
		Input.action_press("move_forward")
		if p.state == Player.State.MOVE and int(t) % 4 == 0:
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")
		still += dt
		if still >= 4.0:
			if p.global_position.distance_to(last) < 1.0:
				fails += 1
				(_seg["stuck"] as Array).append(_snap(p.global_position))
				p.global_position = w.region.floor_at(f.road_world(lx + 4.0, 0.0).x, f.road_world(lx + 4.0, 0.0).z) + Vector3(0, 0.3, 0)
				p.velocity = Vector3.ZERO
				_seg["nudges"] = int(_seg["nudges"]) + 1
				if fails >= 12:
					_seg["why"] = "stuck for good near %s" % str(_snap(p.global_position))
					_release()
					return false
			last = p.global_position
			still = 0.0
	_seg["why"] = "time limit on the road at %.0f m" % (p.global_position.x - f.position.x)
	_release()
	return false


func _release() -> void:
	Input.action_release("move_forward")
	Input.action_release("sprint")


## Tallennus -> lataus kesken reitin: kirjoita, lue takaisin ja vertaa alue, sijainti ja tila.
func _save_load_check() -> void:
	GameState.saving_enabled = true
	var pos := w.player.global_position
	var lvl := GameState.run.progression.level
	var ok_save := GameState.autosave()
	var data := Save.read()
	var ws := WorldState.read()
	var extra: Dictionary = data.get("extra", {})
	var pp: Array = extra.get("player_pos", [])
	rep["save_load"] = {"saved": ok_save, "region": ws.current_region if ws != null else "",
		"pos_ok": pp.size() == 3 and Vector3(pp[0], pp[1], pp[2]).distance_to(pos) < 0.5,
		"valid": Save.validate(data, DataDB.forms, DataDB.skills) == "", "level_ok": int(data.get("level", lvl)) == lvl}


## Kuolema checkpointin jälkeen: kirjoitetut tiedostot palautuvat ja seuraava aloitus on ulkona.
func _death_check() -> void:
	if not GameState.has_checkpoint():
		rep["death_return"] = {"ok": false, "why": "no checkpoint"}
		return
	GameState._on_player_died("playthrough")
	GameState.restart_after_death()
	rep["death_return"] = {"ok": GameState.world != null and GameState.world.current_region == "r6", "region": GameState.world.current_region if GameState.world != null else ""}


func _finish(at: String, why: String) -> void:
	_release()
	rep["stopped_at"] = at
	rep["why"] = why
	print("PLAYTHROUGH " + JSON.stringify(rep))
	get_tree().quit(0)


## Alue on rakennettu loppuun (Region kytkee kuolemansignaalin viimeisenä ennen build_finished-signaalia).
func _built() -> bool:
	return w.region != null and Events.enemy_died.is_connected(w.region._on_enemy_died)


## PLAY_FORM / PLAY_LEVEL: kehitetään muoto ennen reittiä (kokemus katolle, ehtolaskurit, evoluutio), sitten taso; HP täyteen.
func _set_form() -> void:
	var target := OS.get_environment("PLAY_FORM")
	if target == "":
		return
	var run := GameState.run
	var chain: Array = []
	var f := target
	while f != "" and f != run.form_id:
		chain.push_front(f)
		var fr: Array = (DataDB.forms[f] as Dictionary).get("from", [])
		f = str(fr[0]) if not fr.is_empty() else ""
	for step in chain:
		while not run.progression.at_cap():
			run.add_xp(run.progression.xp_needed())
		for c in ["attacks_heavy", "sneak_attacks", "kills", "damage_taken"]:
			run.add_counter(c, 50.0)
		if not run.evolve(str(step)):
			push_warning("PLAY_FORM: evolve %s failed (from %s)" % [step, run.form_id])
			break
	var lv := int(OS.get_environment("PLAY_LEVEL")) if OS.get_environment("PLAY_LEVEL") != "" else 1
	while run.progression.level < lv and not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	w.player._apply_form()
	w.player._refresh_derived()
	w.player.vitals.hp = w.player.vitals.max_hp
	rep["form"] = [run.form_id, run.progression.level, snappedf(w.player.vitals.max_hp, 1.0)]

