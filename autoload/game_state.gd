extends Node
## Pelitila: siemen, satunnaisuus ja kierroksen eteneminen (RunState).
## Kuuntelee Events-väylää ja muuntaa tapahtumat laskureiksi.

var seed_value: int = 0
var rng := RandomNumberGenerator.new()
var run_started_msec: int = 0
var kills: int = 0
var run: RunState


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
	Events.player_died.connect(func(_c: String) -> void:
		Save.delete()
		end_run(false))


var pending_load: Dictionary = {}  # ladattu tallenne, joka palautetaan seuraavan kohtauksen alussa
var player_start_override: Variant = null
var depth: int = 0  # kerros (0 = ensimmäinen)
var continue_run := false  # true: seuraava Level jatkaa nykyistä kierrosta (laskeutuminen)
var carry: Dictionary = {}  # HP/Stamina/MP mukana seuraavaan kerrokseen
var won := false


## Kerroksen siemen: sama maailman siemen antaa aina samat kerrokset.
func floor_seed() -> int:
	return (seed_value * 31 + depth * 7919) & 0x7fffffff


## Level kutsuu tätä alussa: joko jatkaa kierrosta (laskeutuminen) tai aloittaa uuden.
func begin_level() -> void:
	if continue_run and run != null:
		continue_run = false
		rng.seed = floor_seed()
		return
	new_run()


func new_run(p_seed: int = -1) -> void:
	var use_save := not pending_load.is_empty()
	if use_save:
		p_seed = int(pending_load["seed"])
	seed_value = p_seed if p_seed >= 0 else int(Time.get_unix_time_from_system()) % 1000000
	depth = 0
	won = false
	carry = {}
	continue_run = false
	run_started_msec = Time.get_ticks_msec()
	kills = 0
	run = RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	run.evolved.connect(func(id: String) -> void: Events.evolved.emit(id))
	run.message.connect(func(t: String, k: String) -> void: Events.message.emit(t, k))
	player_start_override = null
	if use_save:
		Save.restore(run, pending_load)
		var extra: Dictionary = pending_load.get("extra", {})
		depth = int(extra.get("depth", 0))
		var pos: Variant = extra.get("player_pos")
		if pos is Array and pos.size() == 3:
			player_start_override = Vector3(pos[0], pos[1], pos[2])
		pending_load = {}
		Events.message.emit("[Tallennus ladattu.]", "info")
	else:
		Meta.apply_to_run(run)  # roguelite-muistot (vaihe 4)
	rng.seed = floor_seed()


## Laskeutuu seuraavaan kerrokseen: tila säilyy, kerros generoidaan uudelleen.
func descend() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		carry = {
			"hp": player.vitals.hp / player.vitals.max_hp,
			"stamina": player.vitals.stamina / player.vitals.max_stamina,
			"mp": player.vitals.mp / maxf(player.vitals.max_mp, 0.01),
		}
	depth += 1
	continue_run = true
	player_start_override = null
	Fx.reset()
	get_tree().paused = false
	Events.message.emit("[Laskeudut syvemmälle.]", "highlight")
	if get_tree().current_scene != null:
		get_tree().reload_current_scene()


## Kierros päättyy (kuolema tai voitto): päivitä muistot.
func end_run(victory: bool) -> void:
	if run == null:
		return
	won = victory
	Meta.record_run_end(run, depth, victory)


## Tallentaa nykyisen kierroksen. Palauttaa true, jos onnistui.
func save_game() -> bool:
	if run == null:
		return false
	var player := get_tree().get_first_node_in_group("player")
	var extra := {"depth": depth}
	if player != null:
		var p: Vector3 = player.global_position
		extra["player_pos"] = [p.x, p.y, p.z]
	var ok := Save.write(Save.serialize(run, seed_value, extra))
	Events.message.emit("[Tallennettu.]" if ok else "[Tallennus epäonnistui.]", "info" if ok else "warn")
	return ok


## Lataa tallenteen ja käynnistää kohtauksen uudelleen. Palauttaa false, jos tallenne puuttuu tai on rikki.
func load_game() -> bool:
	var data := Save.read()
	if data.is_empty():
		Events.message.emit("[Ei tallennusta.]", "warn")
		return false
	var err := Save.validate(data, DataDB.forms, DataDB.skills)
	if err != "":
		Events.message.emit("[Tallennus on rikki: %s]" % err, "warn")
		return false
	pending_load = data
	Fx.reset()
	get_tree().paused = false
	get_tree().reload_current_scene()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F5:
			save_game()
		elif event.keycode == KEY_F7:
			load_game()


func run_seconds() -> float:
	return (Time.get_ticks_msec() - run_started_msec) / 1000.0


func _count(counter_name: String, amount: float = 1.0) -> void:
	if run != null:
		run.add_counter(counter_name, amount)


func _on_took_damage(type: String, amount: float) -> void:
	_count("damage_taken", amount)
	_count("damage_taken_" + type, amount)


func _on_enemy_killed(enemy: Node) -> void:
	if run == null:
		return
	_count("kills")
	if enemy.is_in_group("bosses"):
		_count("bosses_killed")
	if enemy.get("killed_unaware") == true:
		_count("kills_while_hidden")
	run.add_xp(enemy.xp_value())


func _on_appraised(type_id: String) -> void:
	_count("appraisals")
	if run != null:
		run.discover(type_id)
