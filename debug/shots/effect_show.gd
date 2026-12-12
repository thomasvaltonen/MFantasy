extends Node
## Developer tool: a numbered show of the effects added 10.-11.12., run with the game's own code in the start cave.
## Use: godot --path . debug/shots/effect_show.tscn            (arrows: next/previous, up: replay, down: slow motion, B: brightness)
##      godot --path . debug/shots/effect_show.tscn -- <dir>   (runs every number once, saves a picture of each and quits)

var w: Node
var player: Player
var shows: Array = []          ## {name, where, len, play: Callable}
var index := 0
var _t := 0.0
var _steps: Array = []         ## {at, do: Callable}
var _arts: Array = []          ## enemy abilities being ticked: {e, a}
var _home := Vector3.ZERO
var _yaw := 0.0
var _forward := Vector3.FORWARD
var _keep := {}
var _vision := 0
const SIGHT := [5, 8, 1]   ## dark sight levels B steps through: middle, bright, as a new goblin sees
var _number: Label
var _name: Label
var _where: Label
var _ready_to_run := false


func _ready() -> void:
	GameState.new_world(4321)
	GameState.autosave_enabled = false
	GameState.dry_start = true
	GameState.intro_pending = false
	GameState.ghost_mode = true
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	var guard := 0
	while (w.get("region") == null or not Events.enemy_died.is_connected(w.region._on_enemy_died)) and guard < 20000:
		guard += 1
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.immortal = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	for n in get_tree().get_nodes_in_group("nests"):
		n.free()
	await _frames(90)
	_home = player.global_position
	var spot := _floor_at(5.0, 0.0)
	for i in 32:   # the first heading with open floor well ahead
		var a := TAU * i / 32.0
		var p: Vector3 = w.region.floor_near(_home.x + cos(a) * 7.0, _home.z + sin(a) * 7.0, _home.y + 1.0)
		if p.y != -INF and absf(p.y - _home.y) < 0.6 and _clear(p):
			spot = p
			break
	_forward = Vector3(spot.x - _home.x, 0, spot.z - _home.z).normalized()
	_yaw = atan2(-_forward.x, -_forward.z) + 0.35   # the goblin would otherwise stand in front of everything
	_apply_sight()
	_build_labels()
	_build_shows()
	_keep = {"region": w.region.get_children(), "player": player.get_children(), "world": w.get_children()}
	_ready_to_run = true
	_select(0)
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3:   # <dir> <number> <seconds,seconds,...>: pictures of one effect at exact moments
		await _moments(args[0], int(args[1]) - 1, args[2].split(","))
	elif not args.is_empty():
		await _capture(args[0])


# --- The list ----------------------------------------------------------------------------------------------------

func _build_shows() -> void:
	_add("Fireball", "your spell: flight and burst", 2.6, _fireball)
	_add("Venom Spit", "your spell; spiders spit the same ball", 2.6, _spit)
	_add("Bloodlust", "your skill: the red aura", 4.0, func() -> void: player._effect_bloodlust(_eff("blood_rush"), 1.0))
	_add("Predator's Sight", "red mist on prey, seen through rock", 4.5, _sight)
	_add("Root", "your spell: roots hold the target", 4.5, _root)
	_add("Fire Elemental", "your summon", 7.0, _summon)
	_add("Ground spikes", "golems, and your skill", 4.5, func() -> void: _ability("earth_golem", "spikes", 6.0))
	_add("Web", "Cave Spider, Brood Warden", 5.0, func() -> void: _ability("cave_spider", "web", 4.5))
	_add("Embers", "Cinder Imp, Ash Fiend", 5.0, func() -> void: _ability("cinder_imp", "embers", 4.5))
	_add("Fire Wall", "your spell", 4.0, func() -> void: RouteArts.fire_wall(player, _eff("fire_wall"), 1.0))
	_add("Crystal shards", "Crystal Imp: volley and shatter", 3.5, func() -> void: _ability("crystal_imp", "volley", 6.5))
	_add("Burrowing", "Magma Gecko: dig, mound, burst", 4.8, func() -> void: _ability("marsh_rat", "burrow", 7.0))
	_add("Life Drain", "Grave Lich, Hollow Wraith, and your skill", 4.8, func() -> void: _ability("grave_lich", "drain", 3.5))
	_add("Bones rebuilding", "Rattling Skeleton", 5.5, func() -> void: _ability("rattling_skeleton", "reknit", 3.5))
	_add("Shadow step", "Void Step, and vanishing enemies", 2.5, func() -> void: _later(0.5, func() -> void: RouteArts.void_step(player, _eff("void_step"), 1.0)))
	_add("Play Dead", "your skill", 4.0, func() -> void: player.feign_death(3.0))
	_add("Hit on flesh", "a light blow, then a heavy one", 2.8, func() -> void: _hits("rock_lizard"))
	_add("Hit on shell", "a light blow, then a heavy one", 2.8, func() -> void: _hits("cave_spider"))
	_add("Hit on bone", "a light blow, then a heavy one", 2.8, func() -> void: _hits("rattling_skeleton"))
	_add("Hit on stone", "a light blow, then a heavy one", 2.8, func() -> void: _hits("young_golem"))
	_add("Hit on spirit", "a light blow, then a heavy one", 2.8, func() -> void: _hits("cursed_goblin"))
	_add("Red edge when you are hit", "from the left, behind, then the right", 3.0, _hurt)
	_add("View squeeze", "on a weighty blow", 2.0, func() -> void: _later(0.5, func() -> void: Fx.punch.emit(3.5)))
	_add("Footing dust", "jumping and landing", 2.0, func() -> void: _later(0.5, func() -> void: Feel.dust(w.region, player.global_position, 18, 3.0)))
	_add("Item flies to you", "picking something up (a plain block stands in for the item)", 2.0, _pickup)
	_add("Healing number", "when you get health back", 2.0, func() -> void: _later(0.4, func() -> void:
		DamageNumber.spawn(w.region, player.global_position + Vector3(0, player.body_height() + 0.3, 0), "+12", "heal")))
	_add("Refused action", "the stamina bar blinks (bottom of the screen)", 2.0, func() -> void: _later(0.5, func() -> void: Fx.denied.emit("stamina")))
	_add("Transformation flash", "evolving: flash, squeeze and name card", 4.5, _evolve)
	_add("Area name card", "arriving somewhere", 4.0, func() -> void: _later(0.3, func() -> void: Fx.title.emit("The Mad Tower", "")))


func _add(title: String, where: String, length: float, play: Callable) -> void:
	shows.append({"name": title, "where": where, "len": length, "play": play})


func _eff(skill: String) -> Dictionary:
	return DataDB.skills[skill]["active"]["effect"]


func _fireball() -> void:
	var e := _enemy("rock_lizard", 7.0)
	_later(0.5, func() -> void:
		var ball := player._loose(_mid(e), float(_eff("fireball")["speed"]), Color(1.0, 0.45, 0.1), true)
		ball.struck.connect(func(at: Vector3, _direct: Enemy) -> void: player._explode_fire(at, 1.0, _eff("fireball")))
		Sfx.play_at("cast_fire", player.global_position, 2.0, 0.0))


func _spit() -> void:
	var e := _enemy("rock_lizard", 8.0)
	_later(0.5, func() -> void:
		var shot := player._loose(_mid(e), float(_eff("venom_breath")["speed"]), Color(0.45, 0.9, 0.25), false)
		shot.struck.connect(func(at: Vector3, _direct: Enemy) -> void:
			Flipbook.once(w.region, "venom_splash", 1.6, at, 24.0)
			Sfx.play_at("splash_venom", at, 2.0, 0.0))
		Sfx.play_at("spit_venom", player.global_position, 0.0, 0.0))


func _sight() -> void:
	var e := _enemy("rock_lizard", 6.0)
	_later(0.4, func() -> void: PreyMist.show_on(e, e.body_radius, e.body_height, 3.8))


func _root() -> void:
	var e := _enemy("rock_lizard", 4.5)
	_later(0.4, func() -> void:
		e.root(3.5)
		Sfx.play_at("root_burst", e.global_position, 4.0, 0.0))


func _summon() -> void:
	_enemy("rock_lizard", 7.0)
	_later(0.3, func() -> void: player._effect_summon(_eff("summon_elemental"), 1.0))


## The enemy ability itself, ticked by hand so the creature does nothing else.
func _ability(species: String, art: String, dist: float) -> void:
	var e := _enemy(species, dist)
	_later(0.4, func() -> void:
		var a: Dictionary = DataDB.survival["advantages"][art]
		e._adv_kind = art
		e.state = Enemy.S.ADV
		e._art = EnemyArt.new(e)
		e._art.begin(art, a)
		_arts.append({"e": e, "a": a}))


func _hits(species: String) -> void:
	var e := _enemy(species, 2.8)
	_later(0.5, func() -> void: _blow(e, false))
	_later(1.6, func() -> void: _blow(e, true))


func _blow(e: Enemy, heavy: bool) -> void:
	player.state = Player.State.ATTACK
	player._atk_heavy = heavy
	e.take_hit(2.0, player.global_position, 0.0, heavy, false, false, player)
	player.state = Player.State.MOVE


func _hurt() -> void:
	var right := _forward.cross(Vector3.UP)
	var from := [-right, -_forward, right]
	for i in 3:
		var dir: Vector3 = from[i]
		_later(0.3 + 0.8 * i, func() -> void: Fx.hurt.emit(dir, 0.2))


func _pickup() -> void:
	var item := Node3D.new()
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.18
	mesh.mesh = box
	item.add_child(mesh)
	w.region.add_child(item)
	item.global_position = _floor_at(2.5, 0.0) + Vector3(0, 0.15, 0)
	_later(0.7, func() -> void:
		Feel.fly_to(item, player, player.body_height() * 0.6)
		item.queue_free())


func _evolve() -> void:
	_later(0.4, func() -> void:
		Sfx.play("evolve_reveal", 0.5)
		Fx.flash.emit(Color(1.0, 0.92, 0.72), 0.8)
		Fx.punch.emit(9.0)
		Fx.shake.emit(0.25, 0.6))
	_later(1.2, func() -> void: Fx.title.emit("Goblin Brute", "You have changed"))


# --- Running -----------------------------------------------------------------------------------------------------

func _select(i: int) -> void:
	index = posmod(i, shows.size())
	var s: Dictionary = shows[index]
	_number.text = str(index + 1)
	_name.text = s["name"]
	_where.text = s["where"]
	_restart()


func _restart() -> void:
	_steps.clear()
	_arts.clear()
	_t = 0.0
	for pair in [[w.region, "region"], [player, "player"], [w, "world"]]:
		for c in (pair[0] as Node).get_children():
			if not c in _keep[pair[1]]:
				c.free()
	player._summon = null
	player._buffs.clear()
	player._lust = {}
	player._feign_t = 0.0
	player._anim_lock = 0.0
	player.state = Player.State.MOVE
	player.global_position = _home
	player.velocity = Vector3.ZERO
	player.facing = atan2(-_forward.x, -_forward.z)
	player._yaw = _yaw
	player._pitch = -0.34
	player.vitals.heal(99999.0)
	(shows[index]["play"] as Callable).call()


func _later(seconds: float, step: Callable) -> void:
	_steps.append({"at": seconds, "do": step})


func _physics_process(delta: float) -> void:
	if not _ready_to_run:
		return
	_t += delta
	for step in _steps.duplicate():
		if _t >= float(step["at"]):
			_steps.erase(step)
			(step["do"] as Callable).call()
	for run in _arts.duplicate():
		var e: Enemy = run["e"]
		if not is_instance_valid(e) or e._art.kind == "":
			_arts.erase(run)
			continue
		e._art.tick(delta, run["a"])
		e.velocity.y = -3.0
		e.move_and_slide()
		if e._art.kind != "burrow":
			e.velocity = Vector3.ZERO
		e._model.rotation.y = e._facing
	if _t >= float(shows[index]["len"]) and OS.get_cmdline_user_args().is_empty():
		_restart()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not _ready_to_run or key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_RIGHT:
			_select(index + 1)
		KEY_LEFT:
			_select(index - 1)
		KEY_UP:
			_restart()
		KEY_DOWN:
			Engine.time_scale = 1.0 if Engine.time_scale < 1.0 else 0.35
		KEY_B:
			_vision = (_vision + 1) % SIGHT.size()
			_apply_sight()
		_:
			return
	get_viewport().set_input_as_handled()


func _apply_sight() -> void:
	if player.run.skills.owned.has("dark_sight"):
		player.run.skills.owned["dark_sight"]["level"] = SIGHT[_vision]
		player.sync_vision_light()


# --- Stage -------------------------------------------------------------------------------------------------------

func _floor_at(dist: float, side: float) -> Vector3:
	var at := _home + _forward * dist + _forward.cross(Vector3.UP) * side
	var p: Vector3 = w.region.floor_near(at.x, at.z, _home.y + 1.0)
	return Vector3(at.x, _home.y, at.z) if p.y == -INF else p + Vector3(0, 0.05, 0)


func _clear(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.8, 0), _home + Vector3(0, 0.8, 0), 1)
	q.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _mid(e: Enemy) -> Vector3:
	return e.global_position + Vector3.UP * e.body_height * 0.5


func _enemy(species: String, dist: float) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = w.region.id
	w.region.add_child(e)
	e.global_position = _floor_at(dist, 0.0)
	var to := _home - e.global_position
	e._facing = atan2(-to.x, -to.z)
	e._model.rotation.y = e._facing
	e.max_hp = 500.0
	e.hp = 500.0
	e._player = player
	e.set_physics_process(false)
	return e


func _build_labels() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(30, 260)
	layer.add_child(box)
	_number = _label(box, 84, Color(1.0, 0.85, 0.3))
	_name = _label(box, 34, Color.WHITE)
	_where = _label(box, 22, Color(0.8, 0.8, 0.8))
	var keys := _label(box, 20, Color(0.65, 0.75, 0.9))
	keys.text = "Right / Left: next, previous    Up: replay    Down: slow motion\nB: brighter / as a new goblin sees    Click: mouse look"


func _label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _moments(dir: String, number: int, times: PackedStringArray) -> void:
	await _frames(10)   # aimed spells need the camera to have turned
	_select(number)
	for time in times:
		while _t < float(time):
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		DirAccess.make_dir_recursive_absolute(str(dir.path_join("%02d_%s.png" % [number + 1, time])).get_base_dir())   # output folders under debug/output are created on demand
		img.save_png(dir.path_join("%02d_%s.png" % [number + 1, time]))
	get_tree().quit()


func _capture(dir: String) -> void:
	for i in shows.size():
		_select(i)
		await _frames(int(minf(float(shows[i]["len"]) * 0.45, 2.4) * 60.0))
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540)
		DirAccess.make_dir_recursive_absolute(str(dir.path_join("%02d.png" % (i + 1))).get_base_dir())   # output folders under debug/output are created on demand
		img.save_png(dir.path_join("%02d.png" % (i + 1)))
		print("shown ", i + 1, " ", shows[i]["name"])
		await _frames(30)
	get_tree().quit()
