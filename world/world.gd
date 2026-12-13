class_name World
extends Node3D
## Pysyvän maailman juuri: lataa nykyisen alueen, vaihtaa aluetta siirtymissä (häivytys), pitää pelaajan ja HUDin sekä autosaven.

const AUTOSAVE_S := 45.0

var region: Region
var player: Player
var hud: Hud
var _fade: ColorRect
var _traveling := false
var _autosave_t := AUTOSAVE_S
var _warm_thread: Thread


signal intro_started
signal intro_ended(skipped: bool)   ## intro päättyi (loppuun asti tai ohitettu): mittaus alkaa tästä
signal play_started                 ## pelaaja sai ohjauksen

var intro: Intro
var _build_done := false
var _intro_over := false
var _handed_over := false
var open_eyes_on_start := false   ## intron jälkeen kuva aukeaa mustasta ja pelaaja saa ohjauksen heti (sarjakuvan jälkeinen uinti)
var _eyes_closed := false
var _loading: LoadingScreen   # latausnäyttö (ui/loading_screen.gd), kunnes alue on valmis


func _ready() -> void:
	Fx.reset()
	Sfx.end_death_quiet()   # uusi maailma kuoleman jälkeen: pelin äänet takaisin
	add_child(TriangleBudget.new())   # kuvan kolmiot enintään balance.json world.triangle_budget.max (kaikilla alueilla)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.begin_world()
	var fl := CanvasLayer.new()
	fl.layer = 100
	add_child(fl)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(_fade)
	_loading = LoadingScreen.show_on(self)
	Events.player_died.connect(_on_player_died, CONNECT_ONE_SHOT)
	var tracker := QuestTracker.new()
	tracker.world = self
	add_child(tracker)
	var with_intro := GameState.intro_pending
	GameState.intro_pending = false
	GameState.counters_paused = with_intro   # intron aikana mikään ei kerry (osaaminen, ehdot)
	if with_intro:
		_boot_intro()
		return
	await _ensure_cave(GameState.world.current_region)
	_enter_region(GameState.world.current_region, "")
	_start_without_intro()
	_open_eyes()


## Peli ilman introa (jatkaminen tai uusi alku kuoleman jälkeen): ei kehotteita eikä ohjausta. Altaan pohjalta alettaessa katse on rannalle päin
## kuten ensimmäisellä kerralla. Happi kuluu tavalliseen tapaan.
func _start_without_intro() -> void:
	if GameState.return_notice:
		_show_return_notice()
	player.arrival_safe_t = float(DataDB.survival["arrival"]["safe_s"])
	player.air = 1.0
	player.air_armed = true
	if Region.water_level_at(get_tree(), player.global_position) > player.global_position.y + 0.5 and region.def.has("start_dir"):
		var sd := deg_to_rad(float(region.def["start_dir"]))
		var yaw := atan2(-cos(sd), -sin(sd))
		player._yaw = yaw
		player.facing = yaw
		player.look_pitch(60.0)


## Shown once, after the eyes have opened (GameState._arm_return_notice).
func _show_return_notice() -> void:
	GameState.return_notice = false
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree():
		return
	Events.message.emit("[You are back at the last noon]", "milestone")
	Events.message.emit("[Death takes you back to the last time the day stood at noon. What happened after it is lost.]", "hint")


## Luolan välimuisti generoidaan tarvittaessa taustasäikeessä (solmuton CaveGen), ja kuva pysyy pimeänä ("silmät kiinni"): ei latausruutua, -palkkia eikä -tekstiä.
func _ensure_cave(region_id: String) -> void:
	if not GameState.warm_neighbors:
		return   # testit (taustasäikeet pois): luola generoidaan synkronisesti rakennuksessa, kuten ennen
	var d: Dictionary = DataDB.region_def(region_id)
	if not d.has("cave") or CaveWorld.is_cached(d["cave"], "region_" + region_id):
		return
	var cave: Dictionary = (d["cave"] as Dictionary).duplicate(true)   # kopio: säie ei jaa sanakirjaa pääsäikeen kanssa
	var th := Thread.new()
	th.start(func() -> void: CaveWorld.warm(cave, "region_" + region_id))
	while th.is_alive():
		await get_tree().process_frame
	th.wait_to_finish()


## Silmät aukeavat: hidas aukeaminen, pieni räpäytys ja selkeä kuva. Käytetään, kun maailma avautuu ilman introa tai intron jälkeen, jos alue ei ollut valmis.
func _open_eyes() -> void:
	_dismiss_loading()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.55, 0.55).from(1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_fade, "color:a", 0.9, 0.18)
	tw.tween_property(_fade, "color:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)


func _close_eyes(t := 0.45) -> void:
	create_tween().tween_property(_fade, "color:a", 1.0, t)


func _dismiss_loading() -> void:
	if _loading != null and is_instance_valid(_loading):
		_loading.dismiss()
	_loading = null


## Uusi maailma: aloitusalue rakennetaan kuvakohtaisesti (Region.async_build) ja intro alkaa heti, kun luola ja maailman sisältö ovat valmiit. Loput solmuista,
## viholliset ja navigointi syntyvät intron aikana ilman näkyvää jäätymistä.
func _boot_intro() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var rid: String = GameState.world.current_region
	_prewarm_models()
	await _ensure_cave(rid)
	region = Region.new()
	region.async_build = true
	add_child(region)
	region.core_ready.connect(_on_core_ready, CONNECT_ONE_SHOT)
	region.build_finished.connect(_on_build_finished, CONNECT_ONE_SHOT)
	region.build(rid)   # koroutiini: ajaa synkronisesti core_ready-signaaliin asti (pimeä kuva), jatkaa sitten kuvakohtaisesti


## Vihollis- ja hahmomallit ladataan etukäteen ResourceLoaderin omissa taustasäikeissä (moottorin hallitsema; ei skriptejä eikä solmuja säikeessä), jotta ensimmäisen
## vihollisen luonti ei jäädytä kuvaa intron aikana.
func _prewarm_models() -> void:
	var paths: Array = [GoblinRig.UAL_SCENE]
	for mid in DataDB.models:
		var md: Dictionary = DataDB.models[mid]
		if md.has("scene"):
			paths.append(str(md["scene"]))
	for pth in paths:
		if ResourceLoader.exists(pth):
			ResourceLoader.load_threaded_request(pth)


func _on_core_ready() -> void:
	region.transition_requested.connect(_on_transition)
	player = Player.new()
	player.position = region.spawn_point() - Vector3(0, 0.07, 0)   # lähes lattialla: intron loppukuva ja pelin ensimmäinen kuva täsmäävät (ei pudotusta)
	player.immortal = true   # intron aikana alueen asukkaat eivät voi vahingoittaa nukkuvaa hahmoa
	add_child(player)
	player._model.visible = false   # intron oma hahmo näkyy; pelaaja itse (valot, pöly) on mukana, jotta kuva on sama kuin pelin ensimmäinen kuva
	player.process_mode = Node.PROCESS_MODE_DISABLED
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	hud.visible = false
	region.player = player
	GameState.world.current_region = region.id
	hud.set_region_name(str(region.def["name"]))
	intro = Intro.new()
	intro.host = self
	add_child(intro)
	intro.finished.connect(_on_intro_finished)
	create_tween().tween_property(_fade, "color:a", 0.0, 1.0)
	_dismiss_loading()
	intro_started.emit()


func _on_build_finished() -> void:
	_build_done = true
	_try_hand_over()


## Sarjakuvan päätyttyä: kuva pysyy mustana, kunnes pelaaja on vedessä ja ohjaus on hänellä; silmät aukeavat heti.
func begin_swim_start() -> void:
	_fade.color.a = 1.0
	open_eyes_on_start = true


func _on_intro_finished(skipped: bool) -> void:
	_intro_over = true
	intro_ended.emit(skipped)
	if skipped or not _build_done:
		_eyes_closed = true
		_close_eyes()   # ohitus tai alue kesken: silmät kiinni kunnes alue on valmis
		_loading = LoadingScreen.show_on(self)
	_try_hand_over()


func _try_hand_over() -> void:
	if _handed_over or not _intro_over or not _build_done:
		return
	_handed_over = true
	var was_dark := _eyes_closed
	if was_dark:
		await get_tree().create_timer(0.5).timeout   # silmät ehtivät sulkeutua ennen vaihtoa
	intro.end_embedded()
	intro = null
	player._model.visible = true
	GameState.counters_paused = false   # intro ohi: laskurit alkavat kerryttää
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.immortal = false
	player.air = 1.0
	player.air_armed = true   # happi alkaa kulua vasta, kun pelaaja saa ohjauksen
	player.velocity = Vector3.ZERO
	player._camera.current = true
	hud.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_mood(Audio.mood_for(region.id), 4.0)
	Sfx.drips_enabled = not region.def.has("outdoor")
	for t in get_tree().get_nodes_in_group("transitions"):
		(t as Transition).enabled_at = Time.get_ticks_msec() / 1000.0 + 2.0
	_warm_neighbors()
	if was_dark or open_eyes_on_start:
		_open_eyes()
	open_eyes_on_start = false
	# veden alla alkava peli (myös ohitetun intron jälkeen): kehote uida pois
	if Region.water_level_at(get_tree(), player.global_position) > player.global_position.y + 0.5:
		if region.def.has("start_dir"):
			var sd := deg_to_rad(float(region.def["start_dir"]))
			var yaw := atan2(-cos(sd), -sin(sd))   # katse ja hahmo kohti rantaa: eteenpäin uiden pääsee maihin
			player._yaw = yaw
			player.facing = yaw
		player.look_pitch(60.0)   # katse ylös: reikä katossa, josta pelaaja putosi
		if player.is_baby():
			var guide := StartGuide.new()   # alkuohjaus: sienet, tason nousu ja ensimmäinen evoluutio
			guide.player = player
			guide.hud = hud
			add_child(guide)
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			Events.message.emit("[Hold %s to swim up.]" % KeyBindings.key_name("jump"), "urgent"))
	play_started.emit()


func _enter_region(region_id: String, arrive_id: String) -> void:
	region = Region.new()
	add_child(region)
	region.build(region_id)
	region.transition_requested.connect(_on_transition)
	var start: Vector3
	if arrive_id != "" and region.arrival.has(arrive_id):
		start = region.arrival[arrive_id]
	elif GameState.spawn_random or GameState.dry_start:
		GameState.spawn_random = false
		start = region.random_spawn(GameState.world.world_seed)
	elif GameState.player_start_override != null:
		start = GameState.player_start_override
		GameState.player_start_override = null
	else:
		start = region.spawn_point()
	if player == null:
		player = Player.new()
		player.position = start
		add_child(player)
		hud = Hud.new()
		hud.player = player
		add_child(hud)
	else:
		player.global_position = start
		player.velocity = Vector3.ZERO
	region.player = player
	GameState.world.current_region = region_id
	hud.set_region_name(str(region.def["name"]))
	Sfx.set_mood(Audio.mood_for(region_id), 4.0)
	Sfx.drips_enabled = not region.def.has("outdoor")
	for t in get_tree().get_nodes_in_group("transitions"):
		(t as Transition).enabled_at = Time.get_ticks_msec() / 1000.0 + 2.0
	if region.def.has("outdoor") and GameState.run != null and not GameState.run.discovered.has("first_exit"):
		GameState.run.discovered["first_exit"] = true
		_first_exit_scene()
	_warm_neighbors()


## First time out of the cave: a short beat of lines, one at a time (system messages as milestones), then the road ahead is the player's to read.
func _first_exit_scene() -> void:
	var beats := data_first_exit()
	for b in beats:
		await get_tree().create_timer(float(b[0])).timeout
		if not is_inside_tree() or region == null or not region.def.has("outdoor"):
			return
		Events.message.emit(str(b[1]).replace("{hood}", KeyBindings.key_name("hood")), str(b[2]))
	Events.counter.emit("left_cave", 1.0)


static func data_first_exit() -> Array:
	return (DataDB.dialogue.get("first_exit", []) as Array)


## Naapurialueiden luolat generoidaan taustasäikeessä valmiiksi, jotta siirtymä ei odota.
func _warm_neighbors() -> void:
	if not GameState.warm_neighbors:
		return
	var todo: Array = []
	for t in region.def.get("transitions", []) + region.def.get("roads", []):
		var d: Dictionary = DataDB.region_def(str(t["to"]))
		if d.has("cave") and not CaveWorld.is_cached(d["cave"], "region_" + str(t["to"])):
			todo.append([(d["cave"] as Dictionary).duplicate(true), "region_" + str(t["to"])])   # kopio: säie ei jaa sanakirjaa pääsäikeen kanssa
	if todo.is_empty() or (_warm_thread != null and _warm_thread.is_alive()):
		return
	if _warm_thread != null:
		_warm_thread.wait_to_finish()
	_warm_thread = Thread.new()
	_warm_thread.start(func() -> void:
		for item in todo:
			CaveWorld.warm(item[0], item[1]))


func _on_transition(t: Transition) -> void:
	if _traveling:
		return
	_traveling = true
	var target := str(t.def["to"])
	var arrive := str(t.def["to_id"])
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.7)
	await tw.finished
	# latausnäyttö kaikissa alueiden välisissä siirtymissä (vähintään 1,6 s, ettei kuva vilahda)
	var shown_at := Time.get_ticks_msec()
	var ls := LoadingScreen.show_on(self, "Area loading")
	await get_tree().process_frame
	await get_tree().process_frame
	# odota tarvittaessa taustagenerointia (musta ruutu)
	var d: Dictionary = DataDB.region_def(target)
	if _warm_thread != null and _warm_thread.is_alive() and d.has("cave") and not CaveWorld.is_cached(d["cave"], "region_" + target):
		while _warm_thread.is_alive():
			await get_tree().process_frame
	# Vanha alue vapautetaan jonoon (queue_free), ei heti: heti vapautus voi osua kesken fysiikan, navigoinnin tai signaalin käsittelyn olevaan olioon.
	# Poistettu solmu ei ole enää puussa, joten se on pois ryhmistä, fysiikasta ja navigoinnista; yhteydet ja viittaukset katkaistaan ennen jonoon laittoa.
	var old := region
	if old.transition_requested.is_connected(_on_transition):
		old.transition_requested.disconnect(_on_transition)
	old.player = null
	remove_child(old)
	old.queue_free()
	region = null
	_enter_region(target, arrive)
	if ls != null:
		var rest := 1.6 - float(Time.get_ticks_msec() - shown_at) / 1000.0
		if rest > 0.0:
			await get_tree().create_timer(rest).timeout
		_fade.color.a = 0.0   # latausnäyttö häipyy suoraan peliin
		ls.dismiss()
		await get_tree().create_timer(0.9).timeout
	else:
		var back := create_tween()
		back.tween_property(_fade, "color:a", 0.0, 0.9)
		await back.finished
	Sfx.play("area_arrive", 1.0)
	Fx.title.emit(str(DataDB.region_def(target).get("name", "")), "")
	_traveling = false
	_save_t = SAVE_EVERY_S - 2.0   # alueen vaihdon jälkeen tallennetaan pian


const SAVE_EVERY_S := 180.0
var _save_t := 0.0


## Tallennus ajoittain (ja alueen vaihdon jälkeen): odottaa turvallista hetkeä.
func _tick_save(delta: float) -> void:
	_save_t += delta
	if _save_t >= SAVE_EVERY_S and not _traveling:
		if GameState.save_if_safe():
			_save_t = 0.0
		else:
			_save_t = SAVE_EVERY_S - 3.0   # yritetään pian uudelleen


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameState.save_if_safe()


var _noon_n := -999
var _noon_pending := false


## Joka päivä kello 12.00 (pelikello) pelitila tallentuu; kuolema palauttaa viimeisimpään puolenpäivän tallenteeseen (7.12.2026, käyttäjä).
func _tick_noon_save(w: WorldState) -> void:
	var n := Ecology.noon_count(w.play_seconds)
	if _noon_n == -999:
		_noon_n = n   # ladattu peli: jo ohitettua puoltapäivää ei tallenneta uudelleen
	elif n > _noon_n:
		_noon_n = n
		_noon_pending = true
	if not _noon_pending:
		return
	var pl := get_tree().get_first_node_in_group("player") as Player
	if pl == null or pl.state == Player.State.DEAD or pl.resting or pl.evolving != "" or GameState.run_is_dead():
		return   # tallennetaan heti, kun hahmo ei nuku, kehity tai ole kuollut
	if not safe_to_save(pl):
		return   # paluupaikan pitää olla turvallinen (F8 12.12.): odotetaan, kunnes lähellä ei ole vihollisia
	_noon_pending = false
	if GameState.write_checkpoint():
		Events.message.emit("[Noon: the way back is set here.]", "quiet")


const SAFE_SAVE_M := 16.0     ## no living, unfriendly creature this close
const SAFE_CHASE_M := 40.0    ## and none this close that is after somebody


## Whether dying and coming back to this very spot would be fair: standing on the ground, dry, with no danger near.
func safe_to_save(pl: Player) -> bool:
	if pl.swimming or not pl.is_on_floor():
		return false
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead or e.dormant or e.is_friendly_to_player():
			continue
		var d := e.global_position.distance_to(pl.global_position)
		if d < SAFE_SAVE_M or (d < SAFE_CHASE_M and e.state in [Enemy.S.CHASE, Enemy.S.SEARCH, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.SPECIAL]):
			return false
	return true


func _process(delta: float) -> void:
	_tick_save(delta)
	var w: WorldState = GameState.world
	w.play_seconds += delta
	_tick_noon_save(w)
	var prev_h := int(floor(w.game_hours))
	w.game_hours = Ecology.game_hours(w.play_seconds)
	# kerran pelimaailman tunnissa: muut alueet simuloidaan abstraktisti
	for _h in int(floor(w.game_hours)) - prev_h:
		Community.step_hour(w)
		if region != null and region.outdoor != null and region.outdoor.own_camp != null:
			region.outdoor.own_camp.hour()
		Ecosystem.step_other_regions(w, w.current_region)
		Ecosystem.resettle_hour(w, w.current_region, DataDB.region_def(w.current_region).get("wanderers", []))
		var cur := get_tree().get_first_node_in_group("regions")
		if cur != null and cur.has_method("arrive_wanderers"):
			cur.arrive_wanderers()


func _on_player_died(cause: String) -> void:
	PlaytestLog.record({
		"duration_s": snappedf(GameState.run_seconds(), 0.1),
		"death_cause": cause,
		"hour": snappedf(Ecology.hour_of(GameState.world.play_seconds), 0.1),
		"play_s": snappedf(GameState.world.play_seconds, 1.0),
		"kills": GameState.kills,
		"level": GameState.run.progression.level,
		"evolution_path": GameState.run.form_history,
		"skills": GameState.run.skills.owned.keys(),
		"seed": GameState.seed_value,
		"region": GameState.world.current_region,
	})


func _exit_tree() -> void:
	if _warm_thread != null:
		_warm_thread.wait_to_finish()
