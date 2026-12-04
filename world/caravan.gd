class_name Caravan
extends Node3D
## Travellers with a handcart walking the road back and forth (a route follower, not an enemy). The player must step aside: the party stops when someone
## stands on the road ahead of it (a plain Node3D with a StaticBody3D child for the cart: moving an AnimatableBody3D by script did not take effect in this setup), calls out once, and walks on as soon as the road is clear. It never attacks and is never in the way of anything else.

signal blocked_by_player

var route: Array = []        # Vector3 points along the road (ground positions)
var speed := 1.5
var yield_dist := 4.5        # stops when the player is within this distance ahead on the road
var _i := 1                  # next route point
var _dir := 1                # +1 outward, -1 back
var _waiting := false
var _called_out := false
var _wait_t := 0.0
var _anims: Array = []       # AnimationPlayers of the walkers
var ground: Callable         # (x, z) -> Vector3 tai null: maanpinta (kärry ja kulkijat seuraavat maan korkeutta, kärry kallistuu rinteen mukaan)
var cart: Node3D             # kärryn malli (kallistus)
var walkers: Array = []      # kulkijoiden mallit (kukin omalle maan korkeudelleen)


func _ready() -> void:
	if route.size() >= 2:
		position = route[0]


func _physics_process(delta: float) -> void:
	if route.size() < 2:
		return
	var target: Vector3 = route[_i]
	var to := target - global_position
	to.y = 0.0
	var dir := to.normalized() if to.length() > 0.001 else Vector3.ZERO
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	_waiting = false
	if pl != null:
		var rel := pl.global_position - global_position
		rel.y = 0.0
		if rel.length() < yield_dist and rel.dot(dir) > 0.0 and absf(_cross2(dir, rel.normalized())) < 0.8:
			_waiting = true   # someone stands on the road ahead
	if _waiting:
		_wait_t += delta
		if not _called_out:
			_called_out = true
			blocked_by_player.emit()
			Events.message.emit("[The travellers wait for you to clear the road]", "info")
	else:
		_wait_t = 0.0
		_called_out = false
		var step := minf(speed * delta, to.length())
		position += dir * step
		if dir.length() > 0.0:
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 4.0 * delta))
		_follow_ground()
		if to.length() < 0.4:
			_i += _dir
			if _i >= route.size():
				_dir = -1
				_i = route.size() - 2
			elif _i < 0:
				_dir = 1
				_i = 1
	for ap in _anims:
		if ap != null and is_instance_valid(ap):
			var want := "Idle" if _waiting else "Walk"
			if ap.has_animation(want) and ap.current_animation != want:
				ap.play(want)


func _follow_ground() -> void:
	if not ground.is_valid():
		return
	var g: Variant = ground.call(global_position.x, global_position.z)
	if g == null:
		return
	global_position.y = (g as Vector3).y
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	if cart != null:   # kallistus: maan korkeusero kärryn etu- ja takapään välillä
		var a: Variant = ground.call(global_position.x + fwd.x * 1.1, global_position.z + fwd.z * 1.1)
		var b: Variant = ground.call(global_position.x - fwd.x * 1.1, global_position.z - fwd.z * 1.1)
		if a != null and b != null:
			cart.rotation.x = atan2((a as Vector3).y - (b as Vector3).y, 2.2)
	for wk in walkers:
		var n := wk as Node3D
		var q: Variant = ground.call(n.global_position.x, n.global_position.z)
		if q != null:
			n.position.y = (q as Vector3).y - global_position.y


static func _cross2(a: Vector3, b: Vector3) -> float:
	return a.x * b.z - a.z * b.x


func is_waiting() -> bool:
	return _waiting
