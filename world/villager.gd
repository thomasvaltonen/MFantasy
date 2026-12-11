class_name Villager
extends Node3D
## Kylän asukas: päivällä kulkee työpisteeltä toiselle ja puuhaa, yöksi menee kotiinsa (näkymättömiin). Ei vahingoitettavissa (käyttäjän linja:
## toistaiseksi vain vartijoita voi vahingoittaa). Kulkee alueen navigointiverkkoa.

const SPEED := 1.25

var model_id := "vil_villager_man"
var tint := Color.WHITE
var home := Vector3.ZERO           ## kotiovi
var spots: Array = []              ## työ- ja oleskelupisteet [paikka, katseen kohde, animaatio]
var region: Region

var _em: EnemyModel
var _path := PackedVector3Array()
var _i := 0
var _wait := 0.0
var _task: Array = []
var _inside := false
var _facing := 0.0
var _rng := RandomNumberGenerator.new()
var _body: CollisionShape3D
var _fleeing := false
var wary := false          ## valpas kylä: sisään jo hämärissä, ulkona lyhyempiä hetkiä
var evening: Array = []    ## iltapaikat (majatalo) [paikka, katseen kohde, animaatio]; tyhjä = ei käy illalla majatalossa
var unafraid := false      ## has chosen to deal with the player: never raises the village alarm and does not flee it
var keeper := false        ## majatalon isäntä: pysyy paikallaan spots[0]:ssa vuorokauden ympäri (ei mene kotiin)


func is_inside() -> bool:
	return _inside


func facing_dir() -> Vector3:
	return Vector3(sin(_facing), 0.0, cos(_facing))


## Epäilevä katse: pysähtyy ja kääntyy.
func look_at_player(at: Vector3) -> void:
	if _fleeing or _inside:
		return
	_path = PackedVector3Array()
	_wait = 2.0
	_facing = atan2(at.x - global_position.x, at.z - global_position.z)
	_em.root.rotation.y = _facing + PI   # mallin juuri katsoo -Z:aan, _facing on atan2(x, z)
	_em.play("idle", 1.0, 0.2)


func flee_home() -> void:
	if _inside or keeper:
		return
	_fleeing = true
	_go(home, [])


func calm_down() -> void:
	_fleeing = false
	_wait = _rng.randf_range(2.0, 8.0)


func _ready() -> void:
	add_to_group("villagers")
	_rng.seed = hash([model_id, tint]) ^ (GameState.world.world_seed if GameState.world != null else 0)
	_em = EnemyModel.create(model_id, tint, 1.0)
	add_child(_em.root)
	_em.play("idle")
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	_body = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.6
	_body.shape = cap
	_body.position.y = 0.85
	sb.add_child(_body)
	add_child(sb)
	_wait = _rng.randf_range(0.5, 4.0)


func is_night() -> bool:
	if GameState.world == null:
		return false
	var h := Ecology.hour_of(GameState.world.play_seconds)
	return Ecology.is_night(h) or (wary and h >= 18.0)


var _view_t := 0.0


## Kaukana olevat asukkaat kevyemmiksi kuten viholliset: ei varjoa, ei animaatiota, lopulta ei piirretä (balance.json world.enemy_lod).
func _tick_view(delta: float) -> void:
	_view_t -= delta
	if _view_t > 0.0 or region == null or region.player == null:
		return
	_view_t = 0.5
	var lc: Dictionary = DataDB.balance["world"]["enemy_lod"]
	var d := global_position.distance_to(region.player.global_position)
	for n in _em.root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.visibility_range_end = float(lc["hide_dist"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < float(lc["shadow_dist"]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _em.ap != null:
		_em.ap.active = d < float(lc["anim_dist"])


func _process(delta: float) -> void:
	_tick_view(delta)
	if _inside:
		if not is_night() and not _fleeing:
			_set_inside(false)
		return
	if _fleeing and _i >= _path.size():
		if global_position.distance_to(home) < 1.5:
			_set_inside(true)
			return
		_go(home, [])
	if _i < _path.size():
		_walk(delta)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if keeper:
		if not spots.is_empty() and global_position.distance_to(spots[0][0]) > 0.6:
			_go(spots[0][0], spots[0])
		else:
			_wait = 6.0
		return
	if is_night():
		if global_position.distance_to(home) < 1.2:
			_set_inside(true)
		else:
			_go(home, [])
		return
	var s: Variant = pick_spot(hour_now())
	if s != null:
		_go(s[0], s)


func hour_now() -> float:
	return Ecology.hour_of(GameState.world.play_seconds) if GameState.world != null else 12.0


## Päivärytmi (V3): aamulla töihin (työpisteet), päivällä mihin tahansa, illalla (17-21) majataloon, jos asukas käy siellä; yöllä kotona (is_night).
func pick_spot(h: float) -> Variant:
	if h >= 17.0 and not evening.is_empty() and not wary:
		return evening[_rng.randi() % evening.size()]
	if spots.is_empty():
		return null
	if h < 11.0:
		var work := spots.filter(func(x: Array) -> bool: return str(x[2]) == "work")
		if not work.is_empty() and _rng.randf() < 0.75:
			return work[_rng.randi() % work.size()]
	return spots[_rng.randi() % spots.size()]


func _go(to: Vector3, task: Array) -> void:
	_task = task
	if region == null or region.nav_maps.is_empty() or NavigationServer3D.map_get_iteration_id(region.nav_maps[0]) == 0:
		_wait = 1.0
		return
	_path = NavigationServer3D.map_get_path(region.nav_maps[0], global_position, to, true)
	_i = 1
	if _path.size() < 2:
		_path = PackedVector3Array()
		_wait = 2.0
		return
	_em.play("walk", SPEED / 1.6, 0.2)


func _walk(delta: float) -> void:
	var target := _path[_i]
	var to := target - global_position
	var flat := Vector2(to.x, to.z).length()
	if flat < 0.25:
		_i += 1
		if _i >= _path.size():
			_arrive()
		return
	var player := region.player if region != null else null
	if player != null and player.global_position.distance_to(global_position + to.normalized() * 0.8) < 0.9:
		_em.play("idle", 1.0, 0.2)   # joku seisoo edessä: odotetaan
		return
	var speed := SPEED * (2.8 if _fleeing else 1.0)   # pakeneva juoksee
	_em.play("jog" if _fleeing else "walk", speed / (3.5 if _fleeing else 1.6), 0.2)
	global_position = global_position.move_toward(target, speed * delta)
	_facing = lerp_angle(_facing, atan2(to.x, to.z), minf(1.0, 6.0 * delta))
	_em.root.rotation.y = _facing + PI   # mallin juuri katsoo -Z:aan, _facing on atan2(x, z)


func _arrive() -> void:
	_path = PackedVector3Array()
	_wait = _rng.randf_range(5.0, 16.0)
	if _task.size() >= 3:
		var look: Vector3 = _task[1]
		_facing = atan2(look.x - global_position.x, look.z - global_position.z)
		_em.root.rotation.y = _facing + PI   # mallin juuri katsoo -Z:aan, _facing on atan2(x, z)
		_em.play(str(_task[2]) if _em.has_anim(str(_task[2])) else "idle", 1.0, 0.3, true)
	else:
		_em.play("idle", 1.0, 0.3)


func _set_inside(on: bool) -> void:
	_inside = on
	visible = not on
	_body.disabled = on
	process_priority = 0
	if not on:
		_wait = _rng.randf_range(1.0, 5.0)
