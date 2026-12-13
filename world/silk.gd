extends RefCounted
## Silk spun for the spot it hangs in: every spoke ends on the cave rock, the spiral is torn where there is nothing to hold it,
## and no two webs share a shape (user's F8 report 13.12.2026: no ready-made round webs floating in the air).

const SPOKES := 12

var _cave: Node
var _rng: RandomNumberGenerator
var _meshes: Array = []   ## [TriangleMesh, AABB] of the cave chunks within reach
var _st := SurfaceTool.new()
var _threads := 0


func _init(cave: Node, around: Vector3, reach: float, rng: RandomNumberGenerator) -> void:
	_cave = cave
	_rng = rng
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := AABB(around - Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
	for n in cave.get_children():
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not mi.get_aabb().intersects(box):
			continue
		if not mi.has_meta("tris"):
			mi.set_meta("tris", mi.mesh.generate_triangle_mesh())
		_meshes.append([mi.get_meta("tris"), mi.get_aabb().grow(0.1)])


## First rock met going from `from` to `to`: {"position", "normal"} or empty.
func _hit(from: Vector3, to: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for entry: Array in _meshes:
		if (entry[1] as AABB).intersects_segment(from, to) == null:
			continue
		var h: Dictionary = (entry[0] as TriangleMesh).intersect_segment(from, to)
		if not h.is_empty() and from.distance_to(h["position"]) < best_d:
			best_d = from.distance_to(h["position"])
			best = h
	return best


## One web near a floor point, drawn against the closest wall or corner. False when there is no rock to hang it from.
func spin(floor_p: Vector3, max_r: float = 3.0) -> bool:
	var chest := floor_p + Vector3(0, _rng.randf_range(0.9, 1.6), 0)
	if _cave.sdf.air(chest) >= 0.0:
		return false
	var wall := {}
	var wall_d := 6.0
	var first := _rng.randf() * TAU
	for i in 12:
		var h := _hit(chest, chest + Vector3.RIGHT.rotated(Vector3.UP, first + TAU * i / 12.0) * wall_d)
		if not h.is_empty():
			wall = h
			wall_d = chest.distance_to(h["position"])
	if wall.is_empty():
		return false
	var toward: Vector3 = ((wall["position"] as Vector3) - chest).normalized()
	var hub := chest + toward * maxf(0.0, wall_d - _rng.randf_range(0.8, 1.3))
	# of a few planes through the hub, the one the rock holds best
	var best: Array = []
	var best_side := Vector3.ZERO
	var best_score := 0.0
	for i in 6:
		var side := toward.rotated(Vector3.UP, PI * i / 6.0)
		var ends := _ends(hub, side, max_r)
		var score := 0.0
		for e: Dictionary in ends:
			if not e.is_empty():
				score += 1.0 + (0.6 if (e["position"] as Vector3).y > hub.y + 0.2 else 0.0)
		if score > best_score:
			best_score = score
			best = ends
			best_side = side
	# held only from below it would stand in the air like a tent
	if not best.any(func(e: Dictionary) -> bool: return not e.is_empty() and (e["position"] as Vector3).y > hub.y + 0.2):
		return false
	return _weave(hub, best_side, best, Vector2(1.4, 1.4), 1.0)


## A web with a fixed hub and plane (a taut trap across a way): spokes reach for the rock, the spiral fills `half`.
func stretch(hub: Vector3, side: Vector3, half: Vector2, thick: float = 1.3) -> bool:
	return _weave(hub, side, _ends(hub, side, 12.0), half, thick)   # long guy lines up to the roof and walls


## Where each spoke of a web in this plane meets rock (empty dictionary: it meets none).
func _ends(hub: Vector3, side: Vector3, max_r: float) -> Array:
	var out: Array = []
	var turn := _rng.randf() * TAU
	for i in SPOKES:
		var a := turn + TAU * i / SPOKES + _rng.randf_range(-0.17, 0.17)
		var dir := side * cos(a) + Vector3.UP * sin(a)
		var h := _hit(hub, hub + dir * max_r)
		if not h.is_empty() and hub.distance_to(h["position"]) < 0.25:
			h = {}
		out.append(h)
	return out


func _weave(hub: Vector3, side: Vector3, ends: Array, half: Vector2, thick: float) -> bool:
	var held: Array = []
	for e: Dictionary in ends:
		if not e.is_empty():
			held.append(e)
	if held.size() < 4:
		return false
	var tips: Array = []
	for e: Dictionary in held:
		var tip: Vector3 = e["position"]
		tips.append(tip)
		_thread(hub, tip, 0.012 * thick)
		# the thread splays where it is glued to the rock
		var n: Vector3 = e["normal"]
		var along := n.cross((tip - hub).normalized()).normalized()
		for s in [-1.0, 1.0]:
			var foot: Vector3 = tip + along * s * _rng.randf_range(0.08, 0.24)
			var on := _hit(foot + n * 0.25, foot - n * 0.25)
			if not on.is_empty():
				_thread(tip.lerp(hub, minf(0.3, 0.22 / maxf(0.3, hub.distance_to(tip)))), on["position"], 0.008 * thick)
	# the sticky spiral: uneven turns, only between spokes long and close enough, with holes torn in it
	var reach: Array = []
	for tip: Vector3 in tips:
		var d := (tip - hub).normalized()
		var x := d.dot(side) / half.x
		var y := d.y / half.y
		var limit := 1.0 / maxf(0.01, sqrt(x * x + y * y))
		reach.append(minf(limit, hub.distance_to(tip) * 0.9))
	var r := 0.14
	while r < maxf(half.x, half.y):
		for i in tips.size():
			var j := (i + 1) % tips.size()
			var a: Vector3 = hub.direction_to(tips[i])
			var b: Vector3 = hub.direction_to(tips[j])
			var ra := r * _rng.randf_range(0.9, 1.1)
			var rb := r * _rng.randf_range(0.9, 1.1)
			if ra > float(reach[i]) or rb > float(reach[j]) or a.angle_to(b) > 1.5 or _rng.randf() < 0.14:
				continue
			var from := hub + a * ra
			var to := hub + b * rb
			var mid := from.lerp(to, 0.5) + Vector3(0, -0.07 * from.distance_to(to), 0)
			_thread(from, mid, 0.008 * thick)
			_thread(mid, to, 0.008 * thick)
		r += _rng.randf_range(0.13, 0.22)
	# a few loose ends hanging off
	for i in 3:
		var k := _rng.randi() % tips.size()
		var from := hub.lerp(tips[k], _rng.randf_range(0.35, 0.8))
		var to := from + Vector3(_rng.randf_range(-0.12, 0.12), -_rng.randf_range(0.2, 0.6), _rng.randf_range(-0.12, 0.12))
		if _cave.sdf.air(to) < 0.0:
			_thread(from, to, 0.007 * thick)
	return true


## A thread as two crossed ribbons, seen from every side.
func _thread(a: Vector3, b: Vector3, width: float) -> void:
	if a.is_equal_approx(b):
		return
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	for turn in [side, along.cross(side)]:
		var w: Vector3 = turn * width * 0.5
		for v: Vector3 in [a - w, a + w, b + w, a - w, b + w, b - w]:
			_st.add_vertex(v)
	_threads += 1


## Everything spun so far as one mesh in world coordinates (null when nothing hung).
func mesh(material: Material) -> MeshInstance3D:
	if _threads == 0:
		return null
	var m := MeshInstance3D.new()
	m.mesh = _st.commit()
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
