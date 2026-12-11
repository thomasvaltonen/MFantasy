class_name TowerWhisper
extends Node
## The Whisper of the Mad Tower (area r5, 12.12.2026): the madness that took the cursed goblins reaches the player too. Low in the tower, in the
## dark and near the cursed, it rises; light (a fire, a hearth of the lucid ones) and height (the lucid floors) quiet it. As it rises the player
## hears whispering from nowhere, then sees cursed goblins that are not there: they walk towards the player and come apart when come close to or
## struck at. They never hurt, but they look like the real ones, and a real one can walk among them. Settings: data/survival.json `whisper`.
## Child of the Region (Region._ready, only where `whisper.regions` lists the area).

var region: Region
var level := 0.0          ## 0..1
var _cfg: Dictionary
var _player: Player
var _whisper_t := 4.0
var _phantom_t := 6.0
var _told := 0
var _phantoms: Array[Node3D] = []
var _cursed: Array = []   # species with madness (data/monsters.json `madness`)


static func spawn(r: Region) -> void:
	var cfg: Dictionary = DataDB.survival.get("whisper", {})
	if r.decor_only or not r.id in (cfg.get("regions", []) as Array):
		return
	var w := TowerWhisper.new()
	w.name = "TowerWhisper"
	w.region = r
	r.add_child(w)


func _ready() -> void:
	_cfg = DataDB.survival["whisper"]
	for id in DataDB.monsters:
		if (DataDB.monsters[id] as Dictionary).has("madness"):
			_cursed.append(id)


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if _player.state == Player.State.DEAD:
		level = 0.0
		_clear_phantoms()
		return
	level = clampf(level + _rate() * delta, 0.0, 1.0)
	_tick_phantoms(delta)
	if level >= float(_cfg["whisper_at"]):
		_whisper_t -= delta
		if _whisper_t <= 0.0:
			_whisper_t = randf_range(2.5, 6.0) * (1.4 - level)
			_whisper()
	if level >= float(_cfg["phantom_at"]):
		_phantom_t -= delta
		if _phantom_t <= 0.0:
			_phantom_t = randf_range(float(_cfg["phantom_every_s"][0]), float(_cfg["phantom_every_s"][1]))
			_phantom()
	_tell()


## How fast it rises (or falls) where the player stands now.
func _rate() -> float:
	var p := _player.global_position
	if p.y >= float(_cfg["clear_y"]) or _near_light(p):
		return -float(_cfg["fall"])
	var r := float(_cfg["rise_base"])
	var near := float(_cfg["cursed_near_m"])
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and not e.is_dead and e.monster_id in _cursed and e.global_position.distance_to(p) < near:
			r += float(_cfg["rise_cursed"])
			break
	return r


func _near_light(p: Vector3) -> bool:
	var r := float(_cfg["light_m"])
	for l in get_tree().get_nodes_in_group("light_sources"):
		var n := l as Node3D
		if n != null and n.is_visible_in_tree() and n.global_position.distance_to(p) < r:
			return true
	return false


func _tell() -> void:
	var lines: Array = _cfg["lines"]
	var steps := [float(_cfg["whisper_at"]), float(_cfg["phantom_at"])]
	while _told < steps.size() and level >= steps[_told]:
		Events.message.emit(str(lines[_told]), "info")
		_told += 1


## A whisper from somewhere close behind the player: the cursed goblins' own voices, low and slowed.
func _whisper() -> void:
	var a := randf() * TAU
	var at := _player.global_position + Vector3(cos(a), 0.6, sin(a)) * randf_range(2.0, 5.0)
	Sfx.play_at("voice_cursed", at, -14.0 + level * 8.0, 0.4, randf_range(0.55, 0.8))
	if randf() < 0.18:
		var said: Array = _cfg["whispers"]
		Events.message.emit(str(said[randi() % said.size()]), "info")


## A cursed goblin that is not there, at the edge of sight, walking towards the player.
func _phantom() -> void:
	_phantoms = _phantoms.filter(func(n: Node3D) -> bool: return is_instance_valid(n))
	if _phantoms.size() >= int(_cfg["phantoms_max"]) or _cursed.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var fwd := -cam.global_transform.basis.z if cam != null else Vector3.FORWARD
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
	var side := 1.0 if randf() < 0.5 else -1.0
	var dir := fwd.rotated(Vector3.UP, side * randf_range(0.45, 0.9))
	var from := _player.global_position + Vector3.UP * 1.5
	var to := from + dir * randf_range(8.0, 12.0)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if not hit.is_empty():
		to = (hit["position"] as Vector3) - dir * 1.0
	if to.distance_to(from) < 5.0:
		return
	var ground := region.floor_physical(to.x, to.z, to.y + 1.0)
	if ground.y == -INF or absf(ground.y - _player.global_position.y) > 4.0:
		return
	var id: String = _cursed[randi() % _cursed.size()]
	var cfg: Dictionary = DataDB.monsters[id]
	var em := EnemyModel.create(cfg["model"], EnemyModel.species_tint(cfg), float(cfg.get("scale", 1.0)), cfg.get("style", {}))
	var ph := Node3D.new()
	ph.name = "Phantom"
	region.add_child(ph)
	ph.global_position = ground
	ph.add_child(em.root)
	for m in em.mats:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.0
		m.emission_enabled = true
		m.emission = Color(0.35, 0.3, 0.45)
		m.emission_energy_multiplier = 0.25
	em.play("walk", 0.8, 0.0)
	ph.set_meta("em", em)
	ph.set_meta("age", 0.0)
	_phantoms.append(ph)


func _tick_phantoms(delta: float) -> void:
	for ph: Node3D in _phantoms.duplicate():
		if not is_instance_valid(ph):
			_phantoms.erase(ph)
			continue
		var age := float(ph.get_meta("age")) + delta
		ph.set_meta("age", age)
		var em: EnemyModel = ph.get_meta("em")
		var to := _player.global_position - ph.global_position
		to.y = 0.0
		var d := to.length()
		var alpha := minf(1.0, age / 1.2) * float(_cfg["phantom_alpha"])
		if d < float(_cfg["phantom_fade_m"]) or age > float(_cfg["phantom_life_s"]) or level < float(_cfg["phantom_at"]) * 0.7:
			_unmake(ph)
			continue
		for m in em.mats:
			m.albedo_color.a = alpha
		if d > 0.1:
			ph.global_position += to / d * 1.1 * delta
			ph.rotation.y = atan2(to.x, to.z)


## It comes apart like smoke: a puff of dust and a dry whisper.
func _unmake(ph: Node3D) -> void:
	_phantoms.erase(ph)
	Feel.dust(region, ph.global_position + Vector3.UP * 0.8, 12, 0.8)
	Sfx.play_at("voice_cursed", ph.global_position, -16.0, 0.3, 0.5)
	ph.queue_free()


func _clear_phantoms() -> void:
	for ph in _phantoms:
		if is_instance_valid(ph):
			ph.queue_free()
	_phantoms.clear()
