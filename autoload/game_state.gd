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


func new_run(p_seed: int = -1) -> void:
	seed_value = p_seed if p_seed >= 0 else int(Time.get_unix_time_from_system()) % 1000000
	rng.seed = seed_value
	run_started_msec = Time.get_ticks_msec()
	kills = 0
	run = RunState.new(DataDB.balance, DataDB.skills)
	run.message.connect(func(t: String, k: String) -> void: Events.message.emit(t, k))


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
	if enemy.get("killed_unaware") == true:
		_count("kills_while_hidden")
	run.add_xp(float(enemy.cfg["xp"]))


func _on_appraised(type_id: String) -> void:
	_count("appraisals")
	if run != null:
		run.discover(type_id)
