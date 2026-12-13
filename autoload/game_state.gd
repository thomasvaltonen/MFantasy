extends Node
## Pelitila: pysyvä maailma (WorldState), nykyinen hahmo (RunState), siemen ja satunnaisuus.
## Kuuntelee Events-väylää ja muuntaa tapahtumat laskureiksi.

var seed_value: int = 0
var rng := RandomNumberGenerator.new()
var warm_neighbors := true   # naapurialueiden taustalämmitys (testit kytkevät pois: säikeet jumittivat ja hidastivat ajoa)
var corpse_scent_marks: Array[Dictionary] = []
var drag_scent_trail: Array[Dictionary] = []
var noise_pos := Vector3.ZERO   # viimeisin taistelun ääni (lepopaikan turvallisuus)
var noise_t := -1.0e9
var run_started_msec: int = 0
var kills: int = 0
var _last_kill_ms := -1000000
const QUICK_KILL_MS := 10000   ## a kill this soon after the previous one counts as quick
var run: RunState
var world: WorldState
var intro_pending := false   # uusi maailma: intro pelataan pelin omassa maailmassa (World lukee ja nollaa tämän)

func _ready() -> void:
	Events.attacked.connect(func(heavy: bool) -> void: _count("attacks_heavy" if heavy else "attacks_light"))
	Events.sneak_attack.connect(func() -> void: _count("sneak_attacks"))
	Events.dodged.connect(func() -> void: _count("dodges"))
	Events.avoided_hit.connect(func() -> void: _count("dodged_hits"))
	Events.ate.connect(func() -> void: _count("ate"))
	Events.took_damage.connect(_on_took_damage)
	Events.dealt_damage.connect(func(a: float) -> void:
		_count("hits_landed")
		_count("damage_dealt", a))
	Events.enemy_killed.connect(_on_enemy_killed)
	Events.appraised.connect(_on_appraised)
	Events.activity.connect(func(kind: String, secs: float) -> void: _count(kind + "_seconds", secs))
	Events.counter.connect(func(n: String, a: float) -> void: _count(n, a))
	Events.player_died.connect(_on_player_died)


var pending_load: Dictionary = {}  # ladattu hahmotallenne, joka palautetaan seuraavan kohtauksen alussa
var player_start_override: Variant = null
var won := false
var autosave_enabled := true
var saving_enabled := true    ## 26.11. (käyttäjän linja): tallennus vain jatkamista varten; kuolema poistaa tallenteen ja aloittaa alusta (25.11.)
var ghost_mode := false   ## developer switch (debug/play/play_ghost.tscn): nothing notices the player
var dry_start := false   ## test hook: start on dry land instead of the bottom of the start pool (tests/pre_run.gd sets it; swim tests clear it)
const RETURN_NOTICE := "hint_noon_return"
var return_notice := false   ## the loaded game follows the first death that returned to a noon save (world.gd shows the notice)
var spawn_random := false   ## seuraava aloitus on satunnaisessa kohdassa aloitusaluetta (kuoleman jälkeen)


## Maailma-kohtaus kutsuu tätä alussa: varmistaa maailman ja hahmon.
func begin_world() -> void:
	if world == null:
		if not load_world():
			new_world()
	elif run == null:
		new_run(world.world_seed)


## Uusi maailma valitun maailman paikkaan (Worlds.create valitsee uuden kansion); sen vanha sisältö poistetaan.
func new_world(p_seed: int = -1) -> void:
	WorldState.delete()
	Save.delete()
	_delete_checkpoint()
	var s := p_seed if p_seed >= 0 else int(Time.get_unix_time_from_system()) % 1000000
	world = WorldState.create(s, str(DataDB.regions["start_region"]))
	world.name = Worlds.pending_name
	Worlds.pending_name = ""
	pending_load = {}
	new_run(s)
	autosave()


## Jatka: lataa maailman ja (jos on) hahmon. Ilman hahmotallennetta syntyy uusi goblin samaan maailmaan.
func load_world() -> bool:
	var w := WorldState.read()
	if w == null or not DataDB.has_region(w.current_region):
		return false
	world = w
	var data := Save.read()
	if not data.is_empty() and Save.validate(data, DataDB.forms, DataDB.skills) == "":
		pending_load = data
	else:
		pending_load = {}
	new_run(w.world_seed)
	return true


func has_saved_world() -> bool:
	return WorldState.exists()


func new_run(p_seed: int = -1) -> void:
	var use_save := not pending_load.is_empty()
	if use_save:
		p_seed = int(pending_load["seed"])
	corpse_scent_marks.clear()
	drag_scent_trail.clear()
	seed_value = p_seed if p_seed >= 0 else int(Time.get_unix_time_from_system()) % 1000000
	won = false
	_dead = false
	Exploration.reset()   # kartta alkaa tyhjänä jokaisella hahmolla
	run_started_msec = Time.get_ticks_msec()
	kills = 0
	run = RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	run.evolved.connect(func(id: String) -> void: Events.evolved.emit(id))
	run.message.connect(func(t: String, k: String) -> void: Events.message.emit(t, k))
	player_start_override = null
	return_notice = false
	if use_save:
		Save.restore(run, pending_load)
		var extra: Dictionary = pending_load.get("extra", {})
		return_notice = bool(extra.get("return_notice", false))
		Exploration.restore(extra.get("explored", {}))
		var pos: Variant = extra.get("player_pos")
		if pos is Array and pos.size() == 3 and str(extra.get("region", "")) != "forest":   # vanhan erillisen metsätien koordinaatit eivät päde: aloitus luolansuulta
			player_start_override = Vector3(pos[0], pos[1], pos[2])
		pending_load = {}
		Events.message.emit("[World loaded]", "quiet")
	rng.seed = seed_value


## Kuoleman jälkeen: pelaaja palaa viimeiseen lepopaikkaan (lepo on tallennus). Lepopaikan jälkeinen eteneminen menetetään:
## maailma ja hahmo ladataan viimeisimmästä tallenteesta, joka kirjoitetaan vain levon (ja evoluution) päätteeksi sekä uuden maailman alussa.
## Kuolema (25.11., käyttäjän linja): kaikki alkaa alusta uudessa maailmassa; syntymäpaikka on eri kohdassa aloitusaluetta, ja mitään ei tallenneta.
## Kuoleman hetkellä tallennuspaikka nollataan heti: sama nimi, uusi tyhjä maailma, ei hahmotallennetta (lopettaminen kuolinruudussa ei palauta vanhaa).
func _reset_slot() -> void:
	if world == null or not saving_enabled:
		return
	if has_checkpoint():   # 4.12. (käyttäjä): ulos päässeen kuolema palauttaa checkpointiin; jatkamistallenne = checkpoint
		_restore_checkpoint_files()
		_arm_return_notice()
		return
	Save.delete()
	var fresh := WorldState.create(int(Time.get_unix_time_from_system()) % 1000000, str(DataDB.regions["start_region"]))
	fresh.name = world.name
	fresh.write()


## The first death that does not send the player back to the pool is explained once. The flag goes into the checkpoint too, so the
## next death from the same noon is silent; the notice itself rides in the continue save, so it survives quitting on the death screen.
func _arm_return_notice() -> void:
	var data := Save.read()
	var seen: Dictionary = data.get("discovered", {})
	if data.is_empty() or seen.has(RETURN_NOTICE):
		return
	seen[RETURN_NOTICE] = true
	data["discovered"] = seen
	Save.write(data, _cp_save())
	var extra: Dictionary = data.get("extra", {})
	extra["return_notice"] = true
	data["extra"] = extra
	Save.write(data)


func restart_after_death() -> void:
	if has_checkpoint():
		respawn_at_checkpoint()
		return
	if world != null:
		Worlds.pending_name = world.name   # uusi alku samalla nimellä
	var seen: Array = [] if run == null else run.discovered.keys().filter(func(k: Variant) -> bool: return str(k).begins_with("hint_"))
	new_world()
	for k in seen:
		run.discovered[k] = true   # jo nähdyt vihjeet eivät toistu kuoleman jälkeen   # spawn is always the bottom of the pool (default spawn point)


func respawn_at_checkpoint() -> void:
	pending_load = {}
	var w := WorldState.read()
	if w != null:
		world = w
	var data := Save.read()
	if not data.is_empty() and Save.validate(data, DataDB.forms, DataDB.skills) == "":
		pending_load = data
	new_run(world.world_seed if world != null else -1)


## Tallenne (lepopaikka): maailma ja hahmo. Kirjoitetaan vain levon ja evoluution päätteeksi (`Player`) sekä uuden maailman alussa; kuolema palauttaa tähän.
func autosave() -> bool:
	if not saving_enabled or not autosave_enabled or world == null or _dead:
		return false
	var ok := world.write()
	if run != null and not run_is_dead():
		ok = Save.write(_save_payload()) and ok
	return ok


func _save_payload() -> Dictionary:
	var player := get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	var extra := {"region": world.current_region}
	if player != null and (player as Player).state != Player.State.DEAD:   # kuolleen sijaintia ei tallenneta uuteen alkuun
		var p: Vector3 = player.global_position
		extra["player_pos"] = [p.x, p.y, p.z]
	extra["explored"] = Exploration.serialize()
	return Save.serialize(run, seed_value, extra)


# --- Checkpoint (4.12.2026, käyttäjä: ulos pääseminen siirtää checkpointin ulos, kertaluonteinen tapahtuma) ---
# Erilliset tiedostot jatkamistallenteen vieressä. Lepo ei päivitä checkpointia. Kuolema checkpointin jälkeen kopioi sen
# jatkamistallenteeksi ja palauttaa siihen; ennen checkpointia kuolema aloittaa alusta (25.11.).

static func _cp_path(base: String) -> String:
	return base.get_base_dir().path_join("checkpoint_" + base.get_file())


func _cp_world() -> String:
	return _cp_path(WorldState._path())


func _cp_save() -> String:
	return _cp_path(Save._p(""))


func has_checkpoint() -> bool:
	return saving_enabled and SafeFile.exists(_cp_world()) and SafeFile.exists(_cp_save())


func write_checkpoint() -> bool:
	if not saving_enabled or world == null or run == null or _dead:
		return false
	if not SafeFile.write_json(_cp_world(), world.serialize()):
		return false
	if not Save.write(_save_payload(), _cp_save()):
		return false
	autosave()   # jatkamistallenne samaan kohtaan
	return true


func _restore_checkpoint_files() -> void:
	for pair in [[_cp_world(), WorldState._path()], [_cp_save(), Save._p("")]]:
		var text := SafeFile.read_text(pair[0])
		if text != "":
			SafeFile.write_text(pair[1], text)


func _delete_checkpoint() -> void:
	for p in [_cp_world(), _cp_save()]:
		SafeFile.delete(p)


var _dead := false


func run_is_dead() -> bool:
	return _dead


## Kierros päättyy (kuolema tai voitto): päivitä muistot.
func end_run(victory: bool) -> void:
	if run == null:
		return
	won = victory


func run_seconds() -> float:
	return (Time.get_ticks_msec() - run_started_msec) / 1000.0


func note_corpse_scent(pos: Vector3, region_id: String) -> void:
	var h: Dictionary = DataDB.survival["hunt"]
	var now := Time.get_ticks_msec() / 1000.0
	corpse_scent_marks.append({"pos": pos, "time": now, "region": region_id})
	while corpse_scent_marks.size() > int(h["corpse_scent_max"]):
		corpse_scent_marks.pop_front()


func note_drag_scent(pos: Vector3, region_id: String) -> void:
	var h: Dictionary = DataDB.survival["hunt"]
	if not drag_scent_trail.is_empty():
		var last: Dictionary = drag_scent_trail.back()
		if str(last["region"]) == region_id and (last["pos"] as Vector3).distance_to(pos) < float(h["drag_scent_step_m"]):
			return
	var now := Time.get_ticks_msec() / 1000.0
	drag_scent_trail.append({"pos": pos, "time": now, "region": region_id})
	while drag_scent_trail.size() > int(h["drag_scent_max"]):
		drag_scent_trail.pop_front()


func nearest_corpse_scent(from: Vector3, region_id: String, ignored: Array[Dictionary]) -> Variant:
	var h: Dictionary = DataDB.survival["hunt"]
	return _scent_mark(corpse_scent_marks, from, region_id, float(h["corpse_scent_range"]), float(h["corpse_scent_age_s"]), ignored, false)


func freshest_drag_scent(from: Vector3, region_id: String, ignored: Array[Dictionary]) -> Variant:
	var h: Dictionary = DataDB.survival["hunt"]
	return _scent_mark(drag_scent_trail, from, region_id, float(h["drag_scent_range"]), float(h["drag_scent_age_s"]), ignored, true)


func _scent_mark(marks: Array[Dictionary], from: Vector3, region_id: String, range_m: float, max_age: float, ignored: Array[Dictionary], prefer_freshest: bool) -> Variant:
	var now := Time.get_ticks_msec() / 1000.0
	var best: Variant = null
	var best_value := INF
	for mark in marks:
		if str(mark["region"]) != region_id:
			continue
		var age := now - float(mark["time"])
		if age < 0.0 or age > max_age:
			continue
		var pos: Vector3 = mark["pos"]
		var distance := pos.distance_to(from)
		if distance > range_m:
			continue
		var was_investigated := false
		for entry in ignored:
			if float(entry["until"]) > now and (entry["pos"] as Vector3).distance_to(pos) < 1.0:
				was_investigated = true
				break
		if was_investigated:
			continue
		var value := age if prefer_freshest else distance
		if value < best_value:
			best_value = value
			best = pos
	return best


func note_noise(pos: Vector3) -> void:
	noise_pos = pos
	noise_t = Time.get_ticks_msec() / 1000.0


func noise_age() -> float:
	return Time.get_ticks_msec() / 1000.0 - noise_t


## Laskurit (taitojen osaaminen, evoluutioehdot) eivät kerry intron aikana: kaikki alkaa vasta, kun intro on ohi (`World._try_hand_over`).
var counters_paused := false
var hold_evolution_prompt := false   ## alkuohjaus näyttää evoluutiokehotteen vasta omassa vaiheessaan (ui/start_guide.gd)


func _count(counter_name: String, amount: float = 1.0) -> void:
	if run != null and not counters_paused:
		run.add_counter(counter_name, amount)


func _on_took_damage(type: String, amount: float) -> void:
	_count("damage_taken", amount)
	_count("damage_taken_" + type, amount)


func _on_enemy_killed(enemy: Node) -> void:
	if run == null:
		return
	_count("kills")
	if enemy.get("monster_id") != null:
		_count("slain_" + str(enemy.monster_id))
	var now := Time.get_ticks_msec()
	if now - _last_kill_ms <= QUICK_KILL_MS:
		_count("quick_kills")
	_last_kill_ms = now
	if world != null and enemy.get("monster_id") != null and not enemy.get("killed_by_enemy"):
		Factions.on_member_killed(world, str(enemy.monster_id))
	var sz := str(enemy.cfg.get("size", "")) if enemy.get("cfg") != null else ""
	if sz == "giant":
		_count("giants_killed")
	elif sz == "large":
		_count("large_killed")
	if enemy.get("killed_unaware") == true:
		_count("kills_while_hidden")
	if enemy.get("cfg") != null and str(enemy.cfg.get("family", "")) != "":
		_count("kills_" + str(enemy.cfg["family"]))   # lajiryhmäkohtainen kaato (taitojen avautuminen)
	if enemy.has_meta("kill_counter") and not enemy.get("killed_by_enemy"):
		_count(str(enemy.get_meta("kill_counter")))   # yksilön oma laskuri (data: wanderers kill_counter; dialogin ehdot)
	if enemy.has_meta("kill_story") and not enemy.get("killed_by_enemy"):
		var loot: Dictionary = enemy.get_meta("kill_story")
		if float((world.flags.get("story", {}) as Dictionary).get(str(loot["story"]), 0.0)) < 1.0:
			Quests.set_story(world, str(loot["story"]), 1.0)
			Events.message.emit(str(loot["message"]), "milestone")
	run.add_xp(run.kill_xp(str(enemy.get("monster_id")), enemy.xp_value()), "Kill")


## The player hurt it and something else finished it: part of the kill's experience is still theirs.
func award_assist(enemy: Node) -> void:
	if run == null:
		return
	var share := float(DataDB.survival["assist"]["xp_frac"])
	run.add_xp(run.kill_xp(str(enemy.get("monster_id")), enemy.xp_value()) * share, "Assist")


func _on_appraised(type_id: String) -> void:
	_count("appraisals")
	if run != null:
		run.discover(type_id)


## Onko nyt turvallinen hetki tallentaa: ei kuolleena, uinnissa, ilmassa, evoluutiossa eikä taistelussa (lähellä jahtaava tai iskuun valmistautuva, tai juuri osuman saanut).
func safe_to_save() -> bool:
	if _dead or world == null or run == null or not is_inside_tree():
		return false
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.swimming or not p.is_on_floor() or p.evolving != "" or p.state == Player.State.DEAD or p.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	if Time.get_ticks_msec() - p.last_hurt_msec < 8000:
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en != null and not en.is_dead and en.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.SPECIAL, Enemy.S.SEARCH] and en.global_position.distance_to(p.global_position) < 20.0:
			return false
	return true


## Tallentaa, jos hetki on turvallinen. Kertoo "Saved" nurkassa.
func save_if_safe() -> bool:
	if not safe_to_save() or not autosave():
		return false
	Events.message.emit("Saved", "saved")
	return true


func _on_player_died(_cause: String) -> void:
	_dead = true
	_reset_slot()          # maailma pysyy valikossa nimellään, mutta sen sisältö alkaa alusta (ei jatkamista kuolemaa edeltävästä tilasta)
	end_run(false)
