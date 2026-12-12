class_name Wyrm
extends Enemy
## The Delver (area r4): the crystal wyrm the dwarf diggers woke under their city ("the diggers go down, hall under hall, until something
## below them opens its eyes"). It is why the city is empty, and why the guardians were left the order "let nothing through".
## A giant (like the Hydra or the Elder Spider): out of reach for a long while, so early on the player hides from it, later it can be fought.
##
## How it hunts: it swims through the ground under the city, shown only by a dust trail and a rumble, and it hunts by the feel of footsteps
## carried through the rock. It cannot break the dwarves' dressed stone: inside the buildings, on the paved courtyard and forecourts, on
## the bridges and by the water it can neither come up nor feel the steps well (the city's `diggable`). Where it stops it rises out of the
## floor and listens, swaying; whatever moves near it then is struck. It comes up under loud things (a fight, a run, a dropped load),
## and eats what it catches there, the cinder imps included. The more of the Heir's trials are passed, the more awake it is (`level`).
## On the surface it fights from its hole: a bite that lunges out along the floor and a slam down on what is close; hurt enough in one
## rising, it goes back down and comes up somewhere else. Killed, it lies out of its hole for good (story mark `delver_slain`).
##
## The body is the user's Meshy crystal wyrm with its own spine chain (tools/assets/rig_wyrm.py), posed from a path every frame
## (actors/enemies/wyrm_body.gd). This node itself is only where the wyrm can be struck: it follows the part of the body nearest the
## player, and it is in the "enemies" group only while some of the body is above the floor.

enum M { DEEP, TRAVEL, RISE, LISTEN, FIGHT, BITE, SLAM, BREACH, DIVE, DEAD }

const SPECIES := "crystal_wyrm"
const STORY_SLAIN := "delver_slain"
const STORY_SEEN := "delver_seen"
const DEPTH := 3.2             ## how far under the floor it swims
const TRAIL_STEP := 0.7
const HOLE_REACH := 9.5        ## how far from its hole the head reaches
const PREY_REACH := 3.0        ## a breach takes what stands this close over it

var city: DwarfCity
var body: WyrmBody
var holder: Node3D             ## the model root, placed in the world on its own (top level)
var mode := M.DEEP
var head := Vector3.ZERO       ## the snout, world
var trail := PackedVector3Array()
var hole := Vector3.ZERO       ## where it is out of the floor
var look := Vector3.FORWARD    ## where the risen head looks (flat)
var emerge := 0.0              ## 0 under the floor .. 1 fully risen
var height := 4.5
var reach := 2.0
var coil := 0.6
var target := Vector3.ZERO
var target_kind := ""          ## roam | noise | player | prey
var prey: Enemy
var _mt := 0.0                 ## time in the current mode
var _mode_len := 0.0
var _sway := 0.0
var _dust_t := 0.0
var _rumble_t := 0.0
var _hear_t := 0.0
var _unheard_t := 0.0
var _pain := 0.0               ## damage taken since it last rose
var _bite_from := Vector3.ZERO
var _bite_to := Vector3.ZERO
var _bite_cd := 0.0
var _struck := false
var _floor_cache := {}
var _spots: Array[Vector3] = []
var _glow := 0.45
var _glow_mats: Array[BaseMaterial3D] = []
var _in_group := true
var _rest_t := 8.0
var _breach_at := Vector3.ZERO
var _last_hit_t := -100.0


static func slain() -> bool:
	var w := GameState.world
	return w != null and float((w.flags.get("story", {}) as Dictionary).get(STORY_SLAIN, 0.0)) >= 1.0


## How awake it is: one step for each trial of the Heir passed (world/city/heir_trials.gd), one more once the vault is open.
static func level() -> int:
	return HeirTrials.seal_count() + (1 if HeirTrials.is_heir() else 0)


static func spawn(c: DwarfCity, region_node: Region, at: Vector3) -> Wyrm:
	var w := Wyrm.new()
	w.monster_id = SPECIES
	w.region_id = region_node.id
	w.city = c
	w.name = "TheDelver"
	region_node.add_child(w)
	w.global_position = at
	w.head = at + Vector3.DOWN * DEPTH
	w.set_meta("giant_id", "delver")
	return w


func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 0
	holder = _model
	holder.top_level = true
	holder.global_transform = Transform3D(Basis.IDENTITY.scaled(_base_scale), global_position)
	var sk := holder.find_child("Skeleton3D", true, false) as Skeleton3D
	body = WyrmBody.create(sk)
	# the model's own material (EnemyModel only copies StandardMaterial3D; the glTF one is not), its crystals glowing faintly in the dark
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh_i := mi as MeshInstance3D
		mesh_i.extra_cull_margin = 30.0   # the posed body is far from its rest bounds
		for si in mesh_i.mesh.get_surface_count():
			var src := mesh_i.mesh.surface_get_material(si) as BaseMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as BaseMaterial3D
			m.roughness = maxf(m.roughness, Stylize.MIN_ROUGHNESS)
			m.metallic = 0.0
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_texture = m.albedo_texture
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY   # only the purple crystals glow (the default adds the colour on top)
			m.emission_energy_multiplier = _glow
			mesh_i.set_surface_override_material(si, m)
			_glow_mats.append(m)
	holder.visible = false
	_set_group(false)
	add_to_group("delver")
	if _em.ap != null:
		_em.ap.active = false
	_rest_t = 6.0


func _set_group(on: bool) -> void:
	if on == _in_group:
		return
	_in_group = on
	if on:
		add_to_group("enemies")
		add_to_group("giants")
	else:
		remove_from_group("enemies")
		remove_from_group("giants")


# --- The ground -------------------------------------------------------------------------------------------------------------------------

## The floor height at (x, z) (cached on a 1 m grid; the city does not change). NAN where there is none.
func floor_at(p: Vector3) -> float:
	var key := Vector2i(roundi(p.x), roundi(p.z))
	if _floor_cache.has(key):
		return _floor_cache[key]
	var from := Vector3(key.x, 40.0, key.y)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 90.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var y: float = (hit["position"] as Vector3).y if not hit.is_empty() else NAN
	_floor_cache[key] = y
	return y


func surface(p: Vector3) -> Vector3:
	var y := floor_at(p)
	return Vector3(p.x, p.y if is_nan(y) else y, p.z)


func diggable(p: Vector3) -> bool:
	return city != null and city.diggable(Vector3(p.x, floor_at(p), p.z))


## Open ground in the city it can come up through, sampled once on a grid.
func _ensure_spots() -> void:
	if not _spots.is_empty() or city == null:
		return
	for x in range(-96, 82, 5):
		for z in range(-84, 86, 5):
			var p := Vector3(x, 0, z)
			var y := floor_at(p)
			if not is_nan(y) and city.diggable(Vector3(x, y, z)):
				_spots.append(Vector3(x, y, z))


## The open ground nearest `p` (within `max_d`), or `p` itself if none.
func _nearest_spot(p: Vector3, max_d := 14.0) -> Vector3:
	if diggable(p):
		return surface(p)
	_ensure_spots()
	var best := Vector3.INF
	var best_d := max_d
	for s in _spots:
		var d := Vector2(s.x - p.x, s.z - p.z).length()
		if d < best_d:
			best_d = d
			best = s
	return best if best != Vector3.INF else Vector3.INF


# --- Senses ---------------------------------------------------------------------------------------------------------------------------

func _hear_mult() -> float:
	var steps: Array = cfg["wyrm"]["hear_mult"]
	return float(steps[clampi(level(), 0, steps.size() - 1)])


## Does it feel the player's steps from `at`? Steps on dressed stone hardly carry.
func _hears_player(at: Vector3) -> bool:
	_find_player()
	if not _player_alive() or GameState.ghost_mode:
		return false
	var r := _player.noise_radius() * _hear_mult()
	if not diggable(_player.global_position):
		r *= float(cfg["wyrm"]["stone_mult"])
	return Vector2(at.x - _player.global_position.x, at.z - _player.global_position.z).length() < r


## A fresh loud noise in the city (fights, a hit, a stash forced open) it should come to; Vector3.INF if none.
func _heard_noise(at: Vector3) -> Vector3:
	if GameState.noise_age() > 1.2:
		return Vector3.INF
	var p: Vector3 = GameState.noise_pos
	if p.distance_to(at) < float(cfg["wyrm"]["noise_hear_m"]) * _hear_mult():
		return p
	return Vector3.INF


## A creature fighting near it: its scuffle carries through the ground.
func _heard_fight(at: Vector3) -> Enemy:
	var best: Enemy = null
	var best_d := float(cfg["wyrm"]["fight_hear_m"]) * _hear_mult()
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e == self or e.is_dead or e.is_giant or e.dormant or e.buried:
			continue
		if not (e.state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.HUNT, S.FLEE, S.ADV]):
			continue
		var d := Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length()
		if d < best_d and diggable(e.global_position):
			best_d = d
			best = e
	return best


# --- The loop ---------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if body == null:
		return
	_find_player()
	_mt += delta
	_sway += delta
	_bite_cd -= delta
	match mode:
		M.DEEP:
			_tick_deep(delta)
		M.TRAVEL:
			_tick_travel(delta)
		M.RISE:
			emerge = minf(1.0, _mt / 1.1)
			if _mt >= 1.1:
				_go(M.LISTEN if target_kind != "player" else M.FIGHT)
		M.LISTEN:
			_tick_listen(delta)
		M.FIGHT:
			_tick_fight(delta)
		M.BITE:
			_tick_bite(delta)
		M.SLAM:
			_tick_slam(delta)
		M.BREACH:
			_tick_breach(delta)
		M.DIVE:
			emerge = maxf(0.0, 1.0 - _mt / 0.8)
			if _mt >= 0.8:
				_dive_done()
		M.DEAD:
			_tick_dead(delta)
	_pose()


func _go(m: M) -> void:
	mode = m
	_mt = 0.0
	match m:
		M.RISE:
			_crater(hole)
			Sfx.play_at("wyrm_burst", hole, -4.0, 0.3, 1.15)
			Feel.dust(get_parent(), hole + Vector3.UP * 0.3, 40, 3.0)
			_shake_near(hole, 0.35, 0.8)
		M.LISTEN:
			_mode_len = randf_range(3.5, 5.5)
			Sfx.play_at("wyrm_rattle", hole + Vector3.UP * height, 0.0, 0.5)
			height = randf_range(4.0, 5.4)
			reach = randf_range(3.0, 5.0)
			coil = randf_range(0.6, 1.0)
		M.FIGHT:
			_mode_len = float(cfg["wyrm"]["fight_s"])
			_unheard_t = 0.0
			height = 4.2
			reach = 3.5
			coil = 0.5
			if randf() < 0.6:
				Sfx.play_at("wyrm_call", hole + Vector3.UP * 4.0, 2.0, 1.0)
		M.DIVE:
			Feel.dust(get_parent(), hole + Vector3.UP * 0.3, 30, 2.4)
			Sfx.play_at("wyrm_rumble", hole, -2.0, 0.5)
		M.DEEP:
			_rest_t = float((cfg["wyrm"]["rest_s"] as Array)[clampi(level(), 0, 4)]) * randf_range(0.7, 1.3)
	state = S.CHASE if m in [M.FIGHT, M.BITE, M.SLAM, M.BREACH] else S.IDLE


## Under the city, resting. Wakes for loud noises, fights and (after a rest) to roam.
func _tick_deep(delta: float) -> void:
	_rest_t -= delta
	_hear_t -= delta
	if _hear_t > 0.0:
		return
	_hear_t = 0.4
	if DeepSeal.sealed():
		return   # the deep is closed (world/city/deep_seal.gd)
	if _debut():
		return
	if _sense(true):
		return
	if _rest_t <= 0.0:
		_roam()


## Looks for something to go to from where its head is. `loud_only`: only loud things (it is resting).
func _sense(loud_only: bool) -> bool:
	var at := head
	if _player_alive() and _hears_player(at) and (not loud_only or _player.noise_radius() >= float(DataDB.balance["noise"]["walk"]) - 0.1):
		_travel_to(_player.global_position, "player")
		return true
	var n := _heard_noise(at)
	if n != Vector3.INF:
		_travel_to(n, "noise")
		return true
	var e := _heard_fight(at)
	if e != null:
		prey = e
		_travel_to(e.global_position, "prey")
		return true
	return false


var _debut_tried := false


## The deep seal has been turned (world/city/deep_seal.gd): wherever it is, it goes down and stays down.
func seal_away() -> void:
	if mode == M.DEAD:
		return
	prey = null
	if mode in [M.DEEP, M.TRAVEL]:
		_go(M.DEEP)
	else:
		_dive_after(Vector3.INF, "")


## The first time the player walks out onto the city's bare floor, it shows itself: it comes up a little way ahead of them, in view, takes
## nothing, listens and goes down again. Once (story mark `delver_seen`); a player who has already met it is not shown again.
func _debut() -> bool:
	if _debut_tried or not _player_alive() or GameState.world == null:
		return false
	if float((GameState.world.flags.get("story", {}) as Dictionary).get(STORY_SEEN, 0.0)) >= 1.0:
		_debut_tried = true
		return false
	var p := _player.global_position
	if not diggable(p) or p.x < -70.0:   # past the gate and the first stretch of road, out on the open floor
		return false
	var cam := get_viewport().get_camera_3d()
	var fwd := -cam.global_transform.basis.z if cam != null else Vector3.FORWARD
	fwd.y = 0.0
	if fwd.length() < 0.1:
		return false
	fwd = fwd.normalized()
	for d in [16.0, 14.0, 18.0, 12.0]:
		var spot := _nearest_spot(p + fwd * float(d), 5.0)
		if spot == Vector3.INF or spot.distance_to(p) < 10.0:
			continue
		_debut_tried = true
		head = spot + Vector3.DOWN * DEPTH - fwd * 6.0
		trail = PackedVector3Array()
		for i in int(body.length_world() / TRAIL_STEP) + 4:
			trail.append(head + Vector3.DOWN * (TRAIL_STEP * i))
		target_kind = "roam"
		_begin_breach(spot)
		get_tree().create_timer(9.0).timeout.connect(func() -> void:
			Events.message.emit("[On the dwarves' dressed stone, inside their buildings and on their paving, your steps do not carry down to it.]", "info"))
		return true
	return false


func _roam() -> void:
	_ensure_spots()
	if _spots.is_empty():
		_go(M.DEEP)
		return
	# roam toward the player's part of the city more often as it wakes: it is looking for what is up there
	var near_player := _player_alive() and randf() < 0.35 + 0.15 * level()
	var pick := _spots[randi() % _spots.size()]
	if near_player:
		for _i in 12:
			var s := _spots[randi() % _spots.size()]
			var d := s.distance_to(_player.global_position)
			if d > 14.0 and d < 34.0:
				pick = s
				break
	_travel_to(pick, "roam")


func _travel_to(p: Vector3, kind: String) -> void:
	target = p
	target_kind = kind
	if mode != M.TRAVEL:
		if mode == M.DEEP:
			# it comes up out of the deep a little way off, not under the player's feet
			var from := p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(26.0, 36.0)
			head = surface(from) + Vector3.DOWN * DEPTH
			trail = PackedVector3Array()
		_go(M.TRAVEL)


func _speed() -> float:
	var steps: Array = cfg["wyrm"]["speed"]
	var s := float(steps[clampi(level(), 0, steps.size() - 1)])
	if target_kind == "player" or target_kind == "prey":
		s *= 1.25
	return s * (float(cfg["enrage"]["enrage_speed"]) if enraged else 1.0)


func _tick_travel(delta: float) -> void:
	_hear_t -= delta
	if _hear_t <= 0.0:
		_hear_t = 0.3
		# a fresher, nearer thing to go to
		if target_kind == "player" and _player_alive() and _hears_player(head):
			target = _player.global_position
		elif target_kind != "player":
			if _player_alive() and _hears_player(head):
				target = _player.global_position
				target_kind = "player"
			elif target_kind == "prey" and prey != null and is_instance_valid(prey) and not prey.is_dead:
				target = prey.global_position
	var flat := Vector3(target.x - head.x, 0, target.z - head.z)
	var step := _speed() * delta
	if flat.length() <= step + 0.4:
		_arrive()
		return
	var dir := flat.normalized()
	# a slow weave, as a snake swims
	var side := Vector3.UP.cross(dir)
	var nh := head + (dir + side * 0.35 * sin(_mt * 1.6)) .normalized() * step
	var fy := floor_at(nh)
	nh.y = (fy if not is_nan(fy) else head.y + DEPTH) - DEPTH
	head = nh
	_lay_trail()
	_surface_signs(delta)


func _lay_trail() -> void:
	if trail.is_empty() or trail[0].distance_to(head) >= TRAIL_STEP:
		trail.insert(0, head)
		var keep := int(body.length_world() / TRAIL_STEP) + 6
		if trail.size() > keep:
			trail.resize(keep)


## What shows on the floor above it as it swims: dust, shaking, the rumble.
func _surface_signs(delta: float) -> void:
	var top := surface(head)
	_dust_t -= delta
	if _dust_t <= 0.0:
		_dust_t = 0.28
		if diggable(top):
			Feel.dust(get_parent(), top + Vector3.UP * 0.1, 6, 1.4)
	_rumble_t -= delta
	if _rumble_t <= 0.0:
		_rumble_t = randf_range(2.2, 3.0)
		Sfx.play_at("wyrm_rumble", top, 4.0, 0.5)
	if _player_alive():
		var d := _player.global_position.distance_to(top)
		if d < 18.0 and fmod(_mt, 0.5) < delta:
			Fx.shake.emit(0.12 * (1.0 - d / 18.0), 0.5)


## At the end of the swim: comes up under the player (or its prey) if they are right there and still moving, otherwise rises nearby to listen.
func _arrive() -> void:
	var under := surface(head)
	if target_kind == "prey" and prey != null and is_instance_valid(prey) and not prey.is_dead and diggable(prey.global_position):
		_begin_breach(surface(prey.global_position))
		return
	if target_kind == "player" and _player_alive() and diggable(_player.global_position) and _hears_player(head) \
			and Vector2(_player.global_position.x - head.x, _player.global_position.z - head.z).length() < 4.0:
		_begin_breach(surface(_player.global_position))
		return
	var spot := _nearest_spot(under)
	if spot == Vector3.INF:
		_go(M.DEEP)
		return
	_rise_at(spot, (target - spot) if target_kind != "roam" else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))


func _rise_at(at: Vector3, toward: Vector3) -> void:
	hole = at
	look = Vector3(toward.x, 0, toward.z).normalized() if Vector3(toward.x, 0, toward.z).length() > 0.1 else Vector3.FORWARD
	_pain = 0.0
	emerge = 0.0
	_go(M.RISE)


func _tick_listen(delta: float) -> void:
	emerge = 1.0
	# it turns its head slowly, feeling the floor
	look = look.rotated(Vector3.UP, sin(_mt * 0.7) * 0.5 * delta)
	_hear_t -= delta
	if _hear_t <= 0.0:
		_hear_t = 0.2
		if _player_alive() and _hears_player(hole):
			var to := _player.global_position - hole
			if Vector2(to.x, to.z).length() < HOLE_REACH + 2.0:
				target_kind = "player"
				_go(M.FIGHT)
			else:
				_dive_after(_player.global_position, "player")
			return
		var e := _heard_fight(hole)
		if e != null:
			prey = e
			_dive_after(e.global_position, "prey")
			return
	if _mt >= _mode_len:
		_dive_after(Vector3.INF, "")


## Goes back down, then on to `p` (or to rest / roam).
func _dive_after(p: Vector3, kind: String) -> void:
	target = p
	target_kind = kind
	_go(M.DIVE)


func _dive_done() -> void:
	head = hole + Vector3.DOWN * DEPTH
	trail = PackedVector3Array()
	for i in int(body.length_world() / TRAIL_STEP) + 4:
		trail.append(hole + Vector3.DOWN * (DEPTH + TRAIL_STEP * i))
	if DeepSeal.sealed():
		_go(M.DEEP)
	elif target != Vector3.INF and target_kind != "":
		_go(M.TRAVEL)
	elif randf() < 0.4 + 0.12 * level():
		_roam()
	else:
		_go(M.DEEP)


func _tick_fight(delta: float) -> void:
	emerge = 1.0
	if not _player_alive():
		_dive_after(Vector3.INF, "")
		return
	var to := _player.global_position - hole
	var flat := Vector2(to.x, to.z).length()
	var want := Vector3(to.x, 0, to.z).normalized()
	if want != Vector3.ZERO:
		look = look.slerp(want, minf(1.0, 3.0 * delta)).normalized()
	# it strikes only at what it feels: a player who stands still (or creeps) is lost, unless it was just struck from there
	var felt := _hears_player(hole) or Time.get_ticks_msec() / 1000.0 - _last_hit_t < 2.0
	_unheard_t = 0.0 if (felt and flat <= HOLE_REACH + 1.0) else _unheard_t + delta
	if _unheard_t > 3.0:
		if felt:   # out of reach: down and after it
			_dive_after(_player.global_position, "player")
		else:      # lost: it listens a while longer, then goes
			_go(M.LISTEN)
		return
	if _pain >= max_hp * float(cfg["wyrm"]["pain_frac"]):
		Sfx.play_at("wyrm_call", hole + Vector3.UP * 4.0, 4.0, 0.5, 0.85)
		_dive_after(_player.global_position, "player")
		return
	if _mt >= _mode_len:
		_dive_after(_player.global_position, "player")
		return
	if _bite_cd <= 0.0 and felt and flat <= HOLE_REACH:
		if flat < 3.6:
			_go(M.SLAM)
		else:
			_bite_from = _snout()
			_go(M.BITE)
		Sfx.play_at("wyrm_rattle", _snout(), 3.0, 0.3, 1.2)


## The snout now (world).
func _snout() -> Vector3:
	return body.joints[0] if not body.joints.is_empty() else hole + Vector3.UP * height


## Bite: draws back (0.75 s, the crystals flare and rattle), lunges low along the floor to where the target was, holds, comes back.
func _tick_bite(_delta: float) -> void:
	emerge = 1.0
	var wind := float(cfg["wyrm"]["bite_windup_s"]) / (1.3 if enraged else 1.0)
	var t := _mt
	if t < wind:
		var u := t / wind
		reach = lerpf(3.5, 1.2, u)
		height = lerpf(4.2, 6.0, u)
		coil = lerpf(0.5, 1.0, u)
		_glow_to(lerpf(0.45, 2.2, u))
		if _player_alive():
			_bite_to = surface(_player.global_position) + Vector3.UP * 0.9
			var to := _bite_to - hole
			look = Vector3(to.x, 0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.2 else look
		_struck = false
	elif t < wind + 0.22:
		var u := (t - wind) / 0.22
		var dist := Vector2(_bite_to.x - hole.x, _bite_to.z - hole.z).length()
		reach = lerpf(1.2, minf(dist, HOLE_REACH), u * u)
		height = lerpf(6.0, maxf(_bite_to.y - hole.y, 0.8), u)
		coil = lerpf(1.0, 0.0, u)
	elif t < wind + 0.6:
		if not _struck:
			_struck = true
			_strike_at(_snout(), 2.4, damage_value(), float(cfg["knockback"]))
			Fx.punch.emit(2.0)
	elif t < wind + 1.3:
		var u := (t - wind - 0.6) / 0.7
		reach = lerpf(reach, 3.5, u)
		height = lerpf(height, 4.2, u)
		coil = lerpf(0.0, 0.5, u)
		_glow_to(lerpf(2.2, 0.45, u))
	else:
		_bite_cd = float(cfg["wyrm"]["bite_cd_s"])
		_go(M.FIGHT)


## Slam: rears up high (0.9 s), then brings its head down on what is close to its hole.
func _tick_slam(_delta: float) -> void:
	emerge = 1.0
	var wind := 0.9 / (1.3 if enraged else 1.0)
	var t := _mt
	if t < wind:
		var u := t / wind
		height = lerpf(4.2, 8.0, u)
		reach = lerpf(3.5, 0.5, u)
		_glow_to(lerpf(0.45, 2.2, u))
		if _player_alive():
			_bite_to = surface(_player.global_position)
		_struck = false
	elif t < wind + 0.2:
		var u := (t - wind) / 0.2
		var dist := Vector2(_bite_to.x - hole.x, _bite_to.z - hole.z).length()
		height = lerpf(8.0, 1.0, u * u)
		reach = lerpf(0.5, clampf(dist, 2.0, 4.5), u)
	elif t < wind + 0.7:
		if not _struck:
			_struck = true
			var at := surface(_snout())
			Feel.dust(get_parent(), at + Vector3.UP * 0.2, 36, 3.2)
			Sfx.play_at("wyrm_burst", at, 0.0, 0.2, 1.3)
			_shake_near(at, 0.45, 0.6)
			_strike_at(at, 3.2, damage_value() * 0.9, float(cfg["knockback"]) * 1.2)
	elif t < wind + 1.4:
		var u := (t - wind - 0.7) / 0.7
		height = lerpf(1.0, 4.2, u)
		reach = lerpf(reach, 3.5, u)
		_glow_to(lerpf(2.2, 0.45, u))
	else:
		_bite_cd = float(cfg["wyrm"]["bite_cd_s"]) * 0.8
		_go(M.FIGHT)


## Comes up under `at`: a telegraph on the floor (cracks, dust, the rattle, shaking), then bursts out through it.
func _begin_breach(at: Vector3) -> void:
	_breach_at = at
	hole = at
	_pain = 0.0
	emerge = 0.0
	look = (Vector3(head.x - at.x, 0, head.z - at.z) * -1.0).normalized() if Vector2(head.x - at.x, head.z - at.z).length() > 0.3 else look
	_go(M.BREACH)
	Sfx.play_at("wyrm_rattle", at, 4.0, 0.3, 0.8)
	Sfx.play_at("wyrm_rumble", at, 6.0, 0.3, 1.2)


func _tick_breach(_delta: float) -> void:
	var tele := float(cfg["wyrm"]["breach_tele_s"])
	if _mt < tele:
		emerge = 0.0
		if fmod(_mt, 0.12) < get_physics_process_delta_time():
			Feel.dust(get_parent(), _breach_at + Vector3(randf_range(-1.2, 1.2), 0.1, randf_range(-1.2, 1.2)), 5, 1.2 + 2.0 * _mt / tele)
		_shake_near(_breach_at, 0.08 + 0.25 * _mt / tele, 0.2)
		return
	if not _struck and _mt >= tele:
		_struck = true
		height = 7.5
		reach = 0.6
		coil = 0.2
		Sfx.play_at("wyrm_burst", _breach_at, 6.0, 0.2)
		_crater(_breach_at)
		Sfx.play_at("wyrm_call", _breach_at + Vector3.UP * 5.0, 4.0, 0.5)
		Feel.dust(get_parent(), _breach_at + Vector3.UP * 0.3, 70, 5.0)
		_shake_near(_breach_at, 0.7, 1.0)
		_strike_at(_breach_at, PREY_REACH, damage_value() * 1.2, float(cfg["knockback"]) * 1.4, true)
		_mark_seen()
	emerge = minf(1.0, (_mt - tele) / 0.35)
	if _mt >= tele + 0.9:
		height = lerpf(7.5, 4.2, minf(1.0, (_mt - tele - 0.9) / 0.6))
		reach = lerpf(0.6, 3.5, minf(1.0, (_mt - tele - 0.9) / 0.6))
	if _mt >= tele + 1.5:
		_struck = false
		_bite_cd = 1.0
		if _player_alive() and _player.global_position.distance_to(hole) < HOLE_REACH + 2.0:
			target_kind = "player"
			_go(M.FIGHT)
		else:
			_go(M.LISTEN)


## Damage at `at`: the player, and (from a breach) whatever small creature stands there is taken.
func _strike_at(at: Vector3, radius: float, dmg: float, kb: float, eats := false) -> void:
	if _player_alive() and Vector2(_player.global_position.x - at.x, _player.global_position.z - at.z).length() < radius and absf(_player.global_position.y - at.y) < 3.5:
		_player.take_hit(dmg, hole, kb, cfg["name"])
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e == self or e.is_dead or e.is_giant:
			continue
		if Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() < radius + e.body_radius:
			e.take_hit_by_enemy(dmg * (4.0 if eats else 1.5), hole, kb, self)
	if prey != null and (not is_instance_valid(prey) or prey.is_dead):
		prey = null


## The floor broken open where it came up: slabs of rock tipped outward round a dark hole. It stays a while, then settles.
func _crater(at: Vector3) -> void:
	if get_parent() == null or OS.get_cmdline_user_args().has("--no-enemies"):
		return
	var c := Node3D.new()
	c.name = "WyrmHole"
	get_parent().add_child(c)
	c.global_position = at + Vector3.UP * 0.02
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.02, 0.018, 0.02)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pit := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.7
	disc.bottom_radius = 1.7
	disc.height = 0.02
	disc.radial_segments = 14
	pit.mesh = disc
	pit.material_override = dark
	c.add_child(pit)
	var stone := Faceted.material(Color(0.2, 0.19, 0.18), 0.0)
	for i in 14:
		var a := TAU * float(i) / 14.0 + rng.randf_range(-0.15, 0.15)
		var d := rng.randf_range(1.7, 2.5)
		var slab := Faceted.instance(Faceted.rock(rng.randf_range(0.35, 0.65), rng, 0.45), stone)
		slab.position = Vector3(cos(a) * d, rng.randf_range(0.05, 0.25), sin(a) * d)
		slab.rotation = Vector3(0, -a, 0)
		slab.rotate_object_local(Vector3.FORWARD, rng.randf_range(0.35, 0.8))   # tipped up and outward
		c.add_child(slab)
	var tw := c.create_tween()
	tw.tween_interval(40.0)
	tw.tween_property(c, "position:y", c.position.y - 0.6, 6.0)
	tw.tween_callback(c.queue_free)


func _shake_near(at: Vector3, amount: float, dur: float) -> void:
	if _player_alive():
		var d := _player.global_position.distance_to(at)
		if d < 30.0:
			Fx.shake.emit(amount * clampf(1.0 - d / 30.0, 0.0, 1.0), dur)


func _glow_to(e: float) -> void:
	for m in _glow_mats:
		m.emission_energy_multiplier = e


## The first time the player sees it come up, the city's name for it is told.
func _mark_seen() -> void:
	var w := GameState.world
	if w == null or not _player_alive() or _player.global_position.distance_to(hole) > 40.0:
		return
	if float((w.flags.get("story", {}) as Dictionary).get(STORY_SEEN, 0.0)) >= 1.0:
		return
	Quests.set_story(w, STORY_SEEN, 1.0)
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		Events.message.emit("[Something vast came up through the floor and went down again. It does not see. It felt the ground move.]", "highlight"))


# --- Being struck ---------------------------------------------------------------------------------------------------------------------

func take_hit(amount: float, from_pos: Vector3, _knockback: float, heavy: bool, sneak: bool = false, _side: bool = false, attacker: Node = null) -> void:
	if is_dead or emerge < 0.3:
		return
	killed_by_player = attacker is Player
	_last_hit_t = Time.get_ticks_msec() / 1000.0
	hp -= amount
	_pain += amount
	provoked = true
	if not enraged and hp > 0.0 and hp / max_hp <= float(cfg["enrage"]["enrage_hp_frac"]):
		enraged = true
		Sfx.play_at("wyrm_call", _snout(), 6.0, 0.2, 0.8)
	GameState.note_noise(global_position)
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.5, 0), DamageNumber.fmt(amount), "sneak" if sneak else ("heavy" if heavy else "hit"))
	Events.enemy_hit.emit(self)
	CombatImpact.hit(self, from_pos, heavy, hp <= 0.0)
	_glow_to(1.6)
	get_tree().create_timer(0.12).timeout.connect(func() -> void:
		if not is_dead and mode in [M.FIGHT, M.LISTEN, M.RISE]:
			_glow_to(0.45))
	if hp <= 0.0:
		_die()
		return
	if mode == M.LISTEN:
		target_kind = "player"
		_go(M.FIGHT)


func take_hit_by_enemy(amount: float, _from_pos: Vector3, _knockback: float, attacker: Enemy = null) -> void:
	if is_dead or emerge < 0.3:
		return
	hp = maxf(hp - amount, 1.0)   # the guardians wear at it, but only the player brings it down
	if attacker != null and mode in [M.LISTEN, M.FIGHT] and _bite_cd <= 0.0:
		prey = attacker


func _die() -> void:
	if is_dead:
		return
	is_dead = true
	state = S.DEAD
	_set_group(false)
	GameState.kills += 1
	Events.enemy_killed.emit(self)
	Events.enemy_died.emit(self)
	Sfx.play_at("wyrm_call", _snout(), 8.0, 0.2, 0.6)
	_shake_near(hole, 0.6, 1.5)
	if GameState.world != null:
		Quests.set_story(GameState.world, STORY_SLAIN, 1.0)
	_go(M.DEAD)


func _tick_dead(_delta: float) -> void:
	# falls out of its hole and lies along the floor; the crystals go dark
	var u := minf(1.0, _mt / 2.2)
	emerge = 1.0
	height = lerpf(height, 0.9, u * 0.15)
	reach = lerpf(reach, 13.0, u * 0.12)
	coil = lerpf(coil, 0.0, u * 0.2)
	_glow_to(lerpf(0.45, 0.04, u))
	if _mt > 1.2 and _mt - get_physics_process_delta_time() <= 1.2:
		Feel.dust(get_parent(), hole + look * 8.0, 50, 3.0)
		Sfx.play_at("wyrm_burst", hole + look * 8.0, 2.0, 0.2, 0.7)
	if _mt > 4.0:
		set_physics_process(false)


# --- Pose -------------------------------------------------------------------------------------------------------------------------------

func _pose() -> void:
	var L := body.length_world()
	if mode == M.DEEP or (mode == M.TRAVEL) or (mode == M.BREACH and emerge <= 0.0):
		holder.visible = false
		_set_group(false)
		global_position = surface(head)
		return
	holder.visible = true
	var h := lerpf(-1.0, height, emerge)
	var path: PackedVector3Array
	if h < 0.8:
		path = PackedVector3Array()
		path.append(hole + Vector3.UP * h + look * 0.4)
		path.append(hole + Vector3.UP * (h - 0.4))
		var k := 1
		while WyrmBody._path_len(path) < L * 1.05 + 2.0:
			path.append(hole + Vector3.DOWN * 2.0 * k)
			k += 1
	else:
		var sway := sin(_sway * 0.9) * (0.6 if mode == M.LISTEN else 0.25)
		if mode in [M.BITE, M.SLAM, M.BREACH, M.DEAD]:
			sway = 0.0
		path = WyrmBody.risen_path(hole, look, h, reach * emerge, sway, coil, L)
	body.pose_along(path)
	# strikable where the body is out of the floor, nearest the player
	var above := emerge > 0.3 and not is_dead
	_set_group(above)
	if above and _player_alive():
		var nb: Array = body.nearest(_player.global_position)
		var p: Vector3 = nb[0]
		var fy := floor_at(p)
		if not is_nan(fy) and p.y < fy + 0.4:
			p = hole + Vector3.UP * 1.0
		global_position = p + Vector3.DOWN * 1.0
	else:
		global_position = hole


func appraise_lines(level_n: int) -> Array:
	var l: Array = [cfg["name"], "Something from under the city. It does not see: it feels the ground."]
	if level_n >= 2:
		l.append("It cannot come up through dressed stone. On the paving and inside the halls your steps hardly reach it.")
	if level_n >= 3:
		l.append("Hurt enough at one time, it goes back down and comes up somewhere else.")
	return l
