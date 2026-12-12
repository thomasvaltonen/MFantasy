class_name BroodNest
extends Node
## The spider nest as a living thing (user 11.12.2026: the player should feel the nest, and the might of the widow, the elder and the whole brood). One per region,
## made by RoomFeatures when a room lists trip webs or hatching clutches (data/room_features.json `trip_web`, `eggs` with `hatch`; numbers in data/tribes.json `brood`).
##  Trip webs : taut silk across the ways into the brood chambers. Sneaking slips between the threads; walking or running through snaps them, and the den
##              feels it (its alertness rises, `stir`): a pulse runs along the threads and the nearest sleepers wake. The spiders mend a snapped web after a while.
##  Clutches  : egg mounds that hatch when the player blunders next to them (anything but sneaking, after a visible shudder) or when the den is roused and the
##              player is in the room: a swarm of hatchlings scuttles out. Sneaking past leaves them sleeping.
## Looks and numbers are guesses; play-test pending.

var region: Region
var trips: Array = []      ## [{pos, side, half_w, half_h, node, tribe, snapped_at, hinted}]
var clutches: Array = []   ## [{pos, eggs: Array[Node3D], species, count, tribe, state, t}]
var _tick := 0.0
var _said_hatch := false
var _live: Array = []      ## hatchlings still alive


static func of(r: Region) -> BroodNest:
	var n := r.get_node_or_null("BroodNest") as BroodNest
	if n == null:
		n = BroodNest.new()
		n.name = "BroodNest"
		n.region = r
		r.add_child(n)
	return n


static func cfg() -> Dictionary:
	return DataDB.tribes.get("brood", {})


func add_trip(pos: Vector3, side: Vector3, half_w: float, half_h: float, node: Node3D, tribe: String) -> void:
	trips.append({"pos": pos, "side": side, "half_w": half_w, "half_h": half_h, "node": node, "tribe": tribe, "snapped_at": -INF, "hinted": false})


func add_clutch(pos: Vector3, eggs: Array, species: String, count: int, tribe: String) -> void:
	clutches.append({"pos": pos, "eggs": eggs, "species": species, "count": count, "tribe": tribe, "state": "sleeping", "t": 0.0})


func _player() -> Player:
	return region.player if region != null else null


func _physics_process(delta: float) -> void:
	_tick -= delta
	var p := _player()
	if _tick > 0.0 or p == null or p.state == Player.State.DEAD:
		return
	_tick = 0.12
	var now := Time.get_ticks_msec() / 1000.0
	for t: Dictionary in trips:
		_tick_trip(t, p, now)
	for c: Dictionary in clutches:
		_tick_clutch(c, p, 0.12)


func _watch(gid: String) -> TribeWatch:
	return region._tribe_watches.get(gid) as TribeWatch if gid != "" else null


# --- Trip webs ----------------------------------------------------------------------------------------------------------

func _tick_trip(t: Dictionary, p: Player, now: float) -> void:
	if not is_instance_valid(t["node"]):
		return
	var node := t["node"] as Node3D
	if node == null:
		return
	if t["snapped_at"] > -INF:
		if now - float(t["snapped_at"]) >= float(cfg().get("respin_s", 150.0)):
			t["snapped_at"] = -INF
			node.visible = true
			node.scale = Vector3(1, 0.05, 1)
			create_tween().tween_property(node, "scale", Vector3.ONE, 2.5)
		return
	var rel: Vector3 = p.global_position - (t["pos"] as Vector3)
	var along: float = rel.dot(t["side"])
	var across := absf(rel.dot((t["side"] as Vector3).cross(Vector3.UP)))   # distance from the web's plane
	if absf(along) > float(t["half_w"]) or absf(rel.y) > float(t["half_h"]) + 0.8 or across > 0.55:
		return
	if p.sneaking:
		if not bool(t["hinted"]):
			t["hinted"] = true
			Events.message.emit("[The threads hum against your skin. You ease through]", "info")
		return
	t["snapped_at"] = now
	node.visible = false
	var pos := t["pos"] as Vector3
	Sfx.play_at("hit_spirit", pos, 2.0, 0.0, 1.6)
	Fx.shake.emit(0.1, 0.25)
	Events.message.emit("[The threads snap. Far off, the web hums back]", "warn")
	var w := _watch(str(t["tribe"]))
	if w != null:
		w.stir(pos, float(cfg().get("trip_stir", 0.4)))
		_pulse(pos, w)


## The tremor runs along the silk: the sleepers of the nearest room turn their heads (a visible and audible sign, not just a number).
func _pulse(pos: Vector3, w: TribeWatch) -> void:
	var woke := 0
	for o in w._living():
		var e := o as Enemy
		if e == null or e.is_giant or e.dormant or e.global_position.distance_to(pos) > float(cfg().get("pulse_m", 26.0)):
			continue
		if e.sleeping or e.state == Enemy.S.IDLE:
			e.sleeping = false
			e.tribe_call(pos)
			woke += 1
			if woke >= 4:
				break


# --- Clutches ------------------------------------------------------------------------------------------------------------

func _tick_clutch(c: Dictionary, p: Player, delta: float) -> void:
	var st := str(c["state"])
	if st == "hatched":
		return
	var pos := c["pos"] as Vector3
	var d := Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length()
	var near := d < float(cfg().get("stir_m", 3.2)) and absf(p.global_position.y - pos.y) < 2.5 and not p.sneaking
	var w := _watch(str(c["tribe"]))
	var roused := w != null and w.mind.phase == TribeMind.Phase.ALARM and d < float(cfg().get("roused_m", 16.0))
	if st == "sleeping":
		if near or roused:
			c["state"] = "stirring"
			c["t"] = 0.0
			Sfx.play_at("hit_spirit", pos, -4.0, 0.0, 1.9)
		return
	c["t"] = float(c["t"]) + delta
	for e: Variant in c["eggs"]:   # shudder: the warning
		var m: Node3D = e as Node3D if is_instance_valid(e) else null   # a hatched egg may already be gone
		if m != null:
			m.scale = m.scale.lerp(Vector3.ONE * (1.0 + 0.25 * sin(float(c["t"]) * 40.0)), 0.5)
	if float(c["t"]) >= float(cfg().get("stir_s", 1.3)):
		_hatch(c, p)


func _hatch(c: Dictionary, p: Player) -> void:
	c["state"] = "hatched"
	var pos := c["pos"] as Vector3
	for e: Variant in c["eggs"]:
		if e != null and is_instance_valid(e):
			(e as Node).queue_free()
	_live = _live.filter(func(x: Variant) -> bool: return x != null and is_instance_valid(x) and not (x as Enemy).is_dead)
	Sfx.play_at("roar", pos, -2.0, 0.3, 1.5)
	Fx.shake.emit(0.12, 0.3)
	if not _said_hatch:
		_said_hatch = true
		Events.message.emit("[The eggs split. The brood pours out]", "warn")
	var n := mini(int(c["count"]), int(cfg().get("max_alive", 12)) - _live.size())
	for i in n:
		var a := TAU * float(i) / float(maxi(n, 1)) + randf() * 0.5
		var at := region.floor_near(pos.x + cos(a) * 1.2, pos.z + sin(a) * 1.2, pos.y + 1.0)
		if at.y == -INF:
			at = pos
		var e := region.spawn_hatchling(str(c["species"]), at)
		_live.append(e)
		_wake(e)
	var w := _watch(str(c["tribe"]))
	if w != null:
		w.stir(pos, float(cfg().get("hatch_stir", 0.25)))


func _wake(e: Enemy) -> void:
	await get_tree().process_frame
	if e != null and is_instance_valid(e):
		e.alarmed()
