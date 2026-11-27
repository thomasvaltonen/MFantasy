class_name Discovery
extends Node3D
## Tutkimuksen palkinto (Näytös I, docs/systems.md 5.12): jokaisella alueen tilalla on todennäköisesti jokin löydettävä. Lajit: `lore` (tieto ja kokemus),
## `stash` (kätkö: kiviä heitettäväksi, joskus varuste).
## Data: data/discoveries.json (tekstit), data/survival.json `discoveries` (luvut). Löydetyt kirjataan alueen tilaan (`found`).

var kind := "lore"
var text := ""
var disc_id := ""
var region_id := ""
var reach := 2.4
var tier := 1
var _used := false
var _visual: Node3D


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
		_:
			var cairn := PropKit.make("pebble", rng, 0.5, "width")
			_visual.add_child(cairn)
			var bone := PropKit.make("bone", rng, 0.5, "width")
			bone.position = Vector3(0.35, 0.0, 0.15)
			_visual.add_child(bone)


## Jokainen osa lasketaan oman kohtansa lattiaan (lattia voi olla epätasainen), hieman upotettuna.
func settle(region: Node3D) -> void:
	for c in _visual.get_children():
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
	return "[E] Search" if kind == "stash" else "[E] Examine"


func _mark_found() -> void:
	_used = true
	if GameState.world != null and region_id != "":
		var st: Dictionary = GameState.world.region(region_id)
		if not st.has("found"):
			st["found"] = []
		(st["found"] as Array).append(disc_id)


func interact(_player: Node) -> void:
	if _used:
		return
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
