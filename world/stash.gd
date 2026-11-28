class_name Stash
extends LootChest
## Kätkö ilman kassia ja valoa (data/stashes.json): kivenalusta, jäännökset, kaivettava maa, siirrettävä laatta tai jälkien pää. Sisältö kuten arkussa
## (alueen tila); pienet löydöt käyttävät omaa paikallista sisältöään. Kehote näkyy vain aivan läheltä ja kohti katsottaessa.

var style := "niche"
var sure_gear := false      # pesän löytö: aina varuste (muissa pienissä löydöissä joskus)
var small_find := ""        # tutkimuspalkinnon tunnus (ei alueen arkkulistassa): sisältö on kiviä ja joskus varuste
var gear_tier := 1
var revealed := false       # `traces`: näkyy vasta tarkkailun jälkeen
var _look: Node3D
var _marks: Node3D
var _hinted := false


static func cfg() -> Dictionary:
	return DataDB.stashes


static func style_cfg(s: String) -> Dictionary:
	return cfg()["styles"][s]


## Painotettu tyylin valinta; siemen määrää.
static func pick_style(table: String, seed_v: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var w: Dictionary = cfg()[table]
	var total := 0.0
	for k in w:
		total += float(w[k])
	var roll := rng.randf() * total
	for k in w:
		roll -= float(w[k])
		if roll <= 0.0:
			return str(k)
	return str(w.keys()[0])


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("stashes")
	if style == "traces":
		add_to_group("inspectables")
	reach = float(cfg()["reach"])
	_look = Node3D.new()
	add_child(_look)
	_build(false)


func holds_map() -> bool:
	if small_find != "" or GameState.world == null:
		return false
	return contents().any(func(it: Dictionary) -> bool: return str(it.get("kind", "")) == "key" and str(it.get("id", "")) == "map")


func _is_found() -> bool:
	if small_find == "":
		return opened
	return GameState.world != null and small_find in (GameState.world.region(region_id).get("found", []) as Array)


## Kehote vain, kun pelaaja katsoo kohti (tähtäin suunnilleen kätkössä).
func visible_to(player: Node3D) -> bool:
	var p := player as Player
	if p == null:
		return true
	var to := global_position - p.global_position
	to.y = 0.0
	return to.length() < 0.9 or p.forward().dot(to.normalized()) > 0.45


func prompt() -> String:
	if style == "traces" and not revealed and not opened:
		return ""
	if small_find != "":
		return "" if _is_found() else str(style_cfg(style)["prompt"])
	if not opened:
		return str(style_cfg(style)["prompt"])
	var n := contents().size()
	return "[E] Search again (%d)" % n if n > 0 else ""


## Pito-aika sekunteina (0 = heti). Laatta: pienet muodot hitaammin, suuret nopeammin.
func hold_time(player: Player) -> float:
	var sc := style_cfg(style)
	var t := float(sc["hold_s"])
	if bool(sc.get("by_size", false)):
		t /= clampf(player._form_scale(), 0.66, 2.0)
	return 0.0 if opened or _is_found() else t


func interact(player: Node) -> void:
	var p := player as Player
	var t := hold_time(p) if p != null else 0.0
	if t > 0.0 and not p.holding_done(self):
		p.start_hold(self, t)
		return
	_open(p)


func _open(player: Player) -> void:
	var sc := style_cfg(style)
	var first := not opened and not _is_found()
	if first:
		_noise(float(sc["noise"]))
		Events.message.emit(str(sc["found"]), "highlight")
	if small_find != "":
		_give_small(first)
		_build(true)
		return
	super.interact(player)


## Pieni löytö: kaksi kiveä pussiin ja joskus varuste.
func _give_small(first: bool) -> void:
	if not first or GameState.run == null:
		return
	opened = true
	var st: Dictionary = GameState.world.region(region_id)
	if not st.has("found"):
		st["found"] = []
	(st["found"] as Array).append(small_find)
	var run := GameState.run
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(small_find + "loot")
	run.pouch["mineral"] = int(run.pouch.get("mineral", 0)) + 2
	var msg := "[Stones (2) added to the pouch.]"
	if sure_gear or rng.randf() < 0.35:
		run.equipment.add_item(RegionGen.pick_equipment(rng, gear_tier))
		msg = "[Stones (2) and a piece of gear.]"
	Events.message.emit(msg, "info")
	run.add_xp(float(DataDB.balance["progression"]["discovery_xp_object"]))   # löydetyt tavarat: pienin taso
	run.add_counter("discoveries", 1.0)
	run.add_counter("secrets_found", 1.0)
	Sfx.play("chest_open", 0.2, -8.0)


func _noise(radius: float) -> void:
	GameState.note_noise(global_position)
	Awareness.broadcast(get_tree(), "noise", global_position, self, "", radius)


## LootChest kutsuu tätä avatessa: vaihdetaan avattu ulkoasu.
func show_opened() -> void:
	opened = true
	if _look != null:
		_build(true)


## Tarkkailu paljastaa jäljet (`traces`).
func reveal() -> void:
	if revealed:
		return
	revealed = true
	if _marks != null:
		_marks.visible = true
	Events.message.emit("[You notice a trail of marks]", "info")


func appraise_lines(_level: int) -> Array:
	reveal()
	return ["Disturbed ground", "Small marks lead across the floor and stop."]


func _process(_delta: float) -> void:
	if style != "traces" or revealed or opened or _hinted:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and pl.global_position.distance_to(global_position) < float(cfg()["trace_hint_range"]):
		_hinted = true
		Events.message.emit("[%s]" % str(cfg()["trace_hint"]), "info")


# --- Ulkoasu ----------------------------------------------------------------------------

## Jokainen jälki omalle kohdalleen lattiaan (rinteessä tasaan asetetut leijuivat tai katosivat maan sisään); ilman lattiaa jälki jää pois.
func _snap_marks() -> void:
	var region := get_parent() as Region
	if region == null or not is_inside_tree():
		return
	for m in _marks.get_children():
		var mi := m as Node3D
		var w := mi.global_position
		var g := region.floor_physical(w.x, w.z, global_position.y + 1.2)
		if g.y == -INF or absf(g.y - global_position.y) > 1.6:
			mi.visible = false
		else:
			mi.global_position.y = g.y + 0.012

func _flat(color: Color, size: Vector3, pos: Vector3, yaw := 0.0, tilt := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	m.material_override = mat
	m.position = pos
	m.rotation = Vector3(tilt, yaw, 0)
	_look.add_child(m)
	return m


func _disc(color: Color, radius: float, height: float, pos: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.8
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 14
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	m.material_override = mat
	m.position = pos + Vector3(0, height * 0.5, 0)
	_look.add_child(m)


func _prop(role: String, rng: RandomNumberGenerator, size: float, pos: Vector3, yaw := 0.0, stretch := Vector3.ONE) -> Node3D:
	var n := PropKit.make(role, rng, size, "width", stretch)
	_look.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	return n


const CLOTH := Color(0.28, 0.10, 0.07)
const EARTH := Color(0.13, 0.09, 0.06)


func _build(done: bool) -> void:
	for c in _look.get_children():
		_look.remove_child(c)
		c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s%d%s" % [region_id, world_id, small_find])
	match style:
		"niche":
			_prop("rock", rng, 0.9, Vector3(0, 0.06 if not done else 0.0, -0.1 if not done else -0.6), 0.4, Vector3(1.0, 0.35, 0.8))
			if done:
				_flat(CLOTH, Vector3(0.42, 0.025, 0.3), Vector3(0.1, 0.02, 0.25), 0.7)
			else:
				_flat(CLOTH, Vector3(0.2, 0.035, 0.28), Vector3(0.14, 0.05, 0.2), 0.5, -0.25)
				_flat(Color(0.18, 0.12, 0.07), Vector3(0.045, 0.02, 0.4), Vector3(-0.12, 0.03, 0.27), -0.3)
		"remains":
			_prop("skull", rng, 0.32, Vector3(-0.35, 0.0, 0.1) if not done else Vector3(-0.55, 0.0, -0.2), rng.randf() * TAU)
			for i in 4:
				var spread := 1.0 if not done else 1.7
				_prop("bone", rng, 0.5, Vector3(rng.randf_range(-0.35, 0.45), 0.0, rng.randf_range(-0.35, 0.35)) * spread, rng.randf() * TAU)
			_flat(CLOTH, Vector3(0.5, 0.03, 0.34), Vector3(0.12, 0.02, -0.05), 1.1)
		"dig":
			if done:
				_disc(Color(0.04, 0.03, 0.02), 0.5, 0.02, Vector3.ZERO)
				_disc(EARTH, 0.42, 0.22, Vector3(0.8, 0.0, 0.2))
			else:
				_disc(EARTH, 0.55, 0.07, Vector3.ZERO)
				for i in 3:
					_prop("pebble", rng, 0.34 - i * 0.08, Vector3(0.42, 0.05 + i * 0.12, -0.28), rng.randf() * TAU)
		"slab":
			var off := Vector3(1.15, 0.0, 0.35) if done else Vector3.ZERO
			var slab := _prop("rock", rng, 1.7, off + Vector3(0, 0.05, 0), 0.3, Vector3(1.0, 0.28, 0.75))
			slab.rotation.z = 0.09
			if done:
				_disc(Color(0.03, 0.02, 0.02), 0.55, 0.02, Vector3.ZERO)
			for i in 3:
				_flat(Color(0.07, 0.06, 0.05), Vector3(0.7, 0.008, 0.045), Vector3(1.0, 0.012, -0.1 + i * 0.28), 0.25)
		"traces":
			for i in 3:
				_flat(Color(0.06, 0.05, 0.04), Vector3(0.28, 0.006, 0.03), Vector3(rng.randf_range(-0.2, 0.2), 0.01, rng.randf_range(-0.2, 0.2)), rng.randf() * TAU)
			if done:
				_disc(Color(0.04, 0.03, 0.02), 0.35, 0.02, Vector3.ZERO)
			_marks = Node3D.new()
			_look.add_child(_marks)
			var dir := Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			var side := dir.cross(Vector3.UP)
			for i in 9:
				var at := dir * (0.5 + i * 0.5) + side * (0.14 if i % 2 else -0.14)
				var m := _flat(Color(0.55, 0.48, 0.30), Vector3(0.1, 0.006, 0.17), at + Vector3(0, 0.015, 0), atan2(dir.x, dir.z))
				_look.remove_child(m)
				_marks.add_child(m)
			_marks.visible = revealed or done
			_marks.set_meta("audit_skip", true)   # litteät jäljet seuraavat maastoa eivätkä kuulu kätkön tilavuuteen
			_snap_marks()
