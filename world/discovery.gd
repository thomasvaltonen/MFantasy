class_name Discovery
extends Node3D
## Tutkimuksen palkinto (Näytös I, docs/systems.md 5.12): jokaisella alueen tilalla on todennäköisesti jokin löydettävä. Lajit: `lore` (tieto ja kokemus),
## `stash` (kätkö: kiviä heitettäväksi, joskus varuste) ja `rockfall` (ympäristön laukaisin: irtokivet, jotka voi pudottaa viholliselle; vaarallinen myös pelaajalle).
## Data: data/discoveries.json (tekstit), data/survival.json `discoveries` (luvut). Löydetyt kirjataan alueen tilaan (`found`).

var kind := "lore"
var text := ""
var disc_id := ""
var region_id := ""
var reach := 2.4
var tier := 1
var _used := false
var _visual: Node3D
var _rubble: Node3D


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("discoveries")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(disc_id)
	_visual = Node3D.new()
	add_child(_visual)
	match kind:
		"stash":
			_visual.add_child(PropKit.make("sack", rng, 0.6, "width"))
		"rockfall":
			_rubble = Node3D.new()
			for i in 3:   # kolme kiveä kehällä: eivät mene toistensa sisään
				var r := PropKit.make("rock", rng, rng.randf_range(0.65, 0.85), "width")
				var a := TAU * float(i) / 3.0 + rng.randf_range(-0.2, 0.2)
				r.position = Vector3(cos(a) * 0.75, 0.0, sin(a) * 0.75)
				_rubble.add_child(r)
			_visual.add_child(_rubble)
		_:
			var cairn := PropKit.make("pebble", rng, 0.5, "width")
			_visual.add_child(cairn)
			var bone := PropKit.make("bone", rng, 0.5, "width")
			bone.position = Vector3(0.35, 0.0, 0.15)
			_visual.add_child(bone)


## Jokainen osa lasketaan oman kohtansa lattiaan (lattia voi olla epätasainen), hieman upotettuna.
func settle(region: Node3D) -> void:
	var holder: Node3D = _rubble if _rubble != null else _visual
	for c in holder.get_children():
		var n := c as Node3D
		if n == null:
			continue
		var p := n.global_position
		var f: Vector3 = region.floor_physical(p.x, p.z, p.y + 0.6)
		if f.y != -INF and absf(f.y - p.y) < 0.8:
			n.global_position.y = f.y - 0.04


func prompt() -> String:
	if _used:
		return ""
	return {"lore": "[E] Examine", "stash": "[E] Search", "rockfall": "[E] Dislodge the stones"}.get(kind, "[E] Examine")


func _mark_found() -> void:
	_used = true
	if GameState.world != null and region_id != "":
		var st: Dictionary = GameState.world.region(region_id)
		if not st.has("found"):
			st["found"] = []
		(st["found"] as Array).append(disc_id)


func interact(player: Node) -> void:
	if _used:
		return
	var cfg: Dictionary = DataDB.survival["discoveries"]
	var run: RunState = GameState.run
	match kind:
		"lore":
			_mark_found()
			Events.message.emit("[%s]" % text, "highlight")
			run.add_xp(float(DataDB.balance["progression"]["discovery_xp_observation"]))   # merkit ja jäljet: keskitaso
			run.add_counter("discoveries", 1.0)
			_visual.visible = true
		"stash":
			_mark_found()
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(disc_id + "loot")
			run.pouch["mineral"] = int(run.pouch.get("mineral", 0)) + 2
			var msg := "[%s Stones (2) added to the pouch.]" % text
			if rng.randf() < 0.35:
				var gear := RegionGen.pick_equipment(rng, tier)
				run.equipment.add_item(gear)
				msg = "[%s Stones (2) and a piece of gear.]" % text
			Events.message.emit(msg, "highlight")
			run.add_counter("discoveries", 1.0)
			run.add_counter("secrets_found", 1.0)
			_visual.visible = false
		"rockfall":
			_mark_found()
			Events.message.emit("[The stones groan. Get clear.]", "warn")
			_fall(player)


func _fall(player: Node) -> void:
	var rf: Dictionary = (DataDB.survival["discoveries"] as Dictionary)["rockfall"]
	Sfx.play_at("step_stone", global_position, 2.0, 0.0)
	await get_tree().create_timer(float(rf["delay_s"])).timeout
	if not is_inside_tree():
		return
	var r := float(rf["radius"])
	var dmg := float(rf["damage"])
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and e.global_position.distance_to(global_position) <= r:
			e.take_hit(dmg, global_position, float(rf["knockback"]), true, false)
	var p := player as Player
	if p != null and p.global_position.distance_to(global_position) <= r:
		p.take_hit(dmg * 0.5, global_position, float(rf["knockback"]), "rockfall")
	Sfx.play_at("step_stone", global_position, 6.0, 0.0)
	Fx.shake.emit(0.3, 0.5)
	Awareness.broadcast(get_tree(), "noise", global_position, self, "")
	if GameState.run != null:
		GameState.run.add_counter("rockfalls", 1.0)
		GameState.run.add_counter("discoveries", 1.0)
	if _rubble != null:
		_rubble.scale = Vector3(1.6, 0.5, 1.6)   # kivet romahtaneet lattialle
