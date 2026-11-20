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


func _ready() -> void:
	Fx.reset()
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
	_enter_region(GameState.world.current_region, "")
	create_tween().tween_property(_fade, "color:a", 0.0, 0.8)
	Events.player_died.connect(_on_player_died, CONNECT_ONE_SHOT)


func _enter_region(region_id: String, arrive_id: String) -> void:
	region = Region.new()
	add_child(region)
	region.build(region_id)
	region.transition_requested.connect(_on_transition)
	var start: Vector3
	if arrive_id != "" and region.arrival.has(arrive_id):
		start = region.arrival[arrive_id]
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
	_warm_neighbors()


## Naapurialueiden luolat generoidaan taustasäikeessä valmiiksi, jotta siirtymä ei odota.
func _warm_neighbors() -> void:
	if not GameState.warm_neighbors:
		return
	var todo: Array = []
	for t in region.def.get("transitions", []):
		var d: Dictionary = DataDB.region_def(str(t["to"]))
		if not CaveWorld.is_cached(d["cave"], "region_" + str(t["to"])):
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
	# odota tarvittaessa taustagenerointia (musta ruutu)
	var d: Dictionary = DataDB.region_def(target)
	if _warm_thread != null and _warm_thread.is_alive() and not CaveWorld.is_cached(d["cave"], "region_" + target):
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
	var back := create_tween()
	back.tween_property(_fade, "color:a", 0.0, 0.9)
	await back.finished
	_traveling = false


func _process(delta: float) -> void:
	var w: WorldState = GameState.world
	w.play_seconds += delta
	var prev_h := int(floor(w.game_hours))
	w.game_hours = Ecology.game_hours(w.play_seconds)
	# kerran pelimaailman tunnissa: muut alueet simuloidaan abstraktisti
	for _h in int(floor(w.game_hours)) - prev_h:
		Ecosystem.step_other_regions(w, w.current_region)


func _on_player_died(cause: String) -> void:
	PlaytestLog.record({
		"duration_s": snappedf(GameState.run_seconds(), 0.1),
		"death_cause": cause,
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
