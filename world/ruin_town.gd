class_name RuinTown
extends RefCounted
## Ruined stone settlement assembled from the stone kit as architecture (user's line 7.12.2026): foundations (paved floors), connected
## wall runs with corner pillars, doorways and arches, partly collapsed corners with rubble where the wall fell, roof slabs that survive
## only on the side away from the collapse, a raised dais with stairs, paved streets and a walled forecourt. The layout is data
## (data/ruins.json); this file only knows how to build a wall, a house, a court and a street out of kit pieces.
## Everything is placed on the drawn floor through `base` (local x, z -> floor y, -INF = none) and marked `grounded`.

const KIT := "res://assets/props_meshy/%s.glb"
const TINT := Color(0.6, 0.6, 0.62)
const SEG := 2.8            # nominal wall segment length (m)
const WALL_ASPECT := 0.93   # kit wall: height / width
const TILE := 1.5           # paved tile size (m)

var _root: Node3D
var _base: Callable
var _rng := RandomNumberGenerator.new()
var _standing: Array = []   # centres of full-height wall segments of the current building (a roof slab needs two under it)


static func load_layout(id: String) -> Dictionary:
	var f := FileAccess.open("res://data/ruins.json", FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return (d as Dictionary).get(id, {}) if d is Dictionary else {}


## Builds the settlement under `parent` (local space) and returns its root node.
static func build(parent: Node3D, layout: Dictionary, base: Callable) -> Node3D:
	var t := RuinTown.new()
	return t._build(parent, layout, base)


func _build(parent: Node3D, layout: Dictionary, base: Callable) -> Node3D:
	_base = base
	_rng.seed = int(layout.get("seed", 1))
	_root = Node3D.new()
	_root.name = "RuinTown"
	_root.set_meta("grounded", true)
	parent.add_child(_root)
	for s in layout.get("structures", []):
		match str(s["type"]):
			"path":
				_path(s)
			"wall":
				_wall(s)
			"arch":
				_arch(s)
			"court":
				_court(s)
			"house", "tower", "temple":
				_walled(s)
	return _root


# --- placing -----------------------------------------------------------------

## Floor under a footprint: the lowest of the sampled points (a piece buried a little is better than a piece floating).
func _floor_min(pts: Array) -> float:
	var lo := INF
	for p in pts:
		var y: float = _base.call(p.x, p.y)
		if y == -INF:
			return -INF
		lo = minf(lo, y)
	return lo


func _put(model: String, height: float, x: float, z: float, yaw: float, o: Dictionary = {}) -> Node3D:
	var span: Vector2 = o.get("span", Vector2.ZERO)   # half extent along the piece's own x axis, for the footprint sample
	var dir := Vector2(cos(yaw), -sin(yaw))
	var fy := _floor_min([Vector2(x, z), Vector2(x, z) + dir * span.x, Vector2(x, z) - dir * span.x])
	if fy == -INF:
		return null
	var n := Props.make_scene(KIT % model, height, TINT)
	n.position = Vector3(x, fy + float(o.get("lift", 0.0)) - float(o.get("sink", 0.0)), z)
	n.rotation = Vector3(float(o.get("pitch", 0.0)), yaw, float(o.get("roll", 0.0)))
	if o.has("scale"):
		n.scale = o["scale"]
	n.set_meta("grounded", true)
	_root.add_child(n)
	match str(o.get("collide", "none")):
		"box":
			Props.add_box_collider(n, float(o.get("shrink", 0.8)))
		"mesh":   # stairs: the real steps are solid, so they can be climbed
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).create_trimesh_collision()
		"legs":   # arch / doorway: only the two sides are solid
			var sz: Vector3 = n.get_meta("size")
			for sd in [-1.0, 1.0]:
				var body := StaticBody3D.new()
				body.collision_layer = 1
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(sz.x * 0.23, sz.y, sz.z * 0.8)
				cs.shape = bx
				cs.position = Vector3(sd * sz.x * 0.385, sz.y * 0.5, 0.0)
				body.add_child(cs)
				n.add_child(body)
	return n


func _tile(x: float, z: float, yaw: float) -> void:
	var half := TILE * 0.5
	var ys: Array = []
	for o in [Vector2(half, 0), Vector2(-half, 0), Vector2(0, half), Vector2(0, -half), Vector2.ZERO]:
		var y: float = _base.call(x + o.x, z + o.y)
		if y == -INF:
			return
		ys.append(y)
	var sx: float = (ys[0] - ys[1]) / TILE   # floor slope along x and z: the tile lies in the floor's plane, so a slope gives a tilted tile, not steps
	var sz: float = (ys[2] - ys[3]) / TILE
	if absf(sx) > 0.3 or absf(sz) > 0.3:
		return
	var hi := maxf(maxf(ys[0], ys[1]), maxf(ys[2], ys[3]))
	var n := Props.make_scene(KIT % "dwarf_cobblestone_floor_tile", 0.07 * TILE, TINT)
	var avg: float = (ys[0] + ys[1] + ys[2] + ys[3]) * 0.25
	n.position = Vector3(x, maxf(avg, ys[4]) + 0.06, z)
	n.basis = Basis(Quaternion(Vector3.UP, Vector3(-sx, 1.0, -sz).normalized())) * Basis(Vector3.UP, yaw)
	n.set_meta("grounded", true)
	_root.add_child(n)


func _paved(x0: float, x1: float, z0: float, z1: float, worn: float, margin: float = 0.0) -> void:
	var nx := int(ceil((x1 - x0) / TILE))
	var nz := int(ceil((z1 - z0) / TILE))
	for i in nx:
		for j in nz:
			if _rng.randf() < worn:
				continue
			_tile(x0 + (float(i) + 0.5) * (x1 - x0) / float(nx), z0 + (float(j) + 0.5) * (z1 - z0) / float(nz), float(_rng.randi() % 4) * PI * 0.5)


func _rubble(x: float, z: float, spread: float, count: int) -> void:
	for _i in count:
		var h := _rng.randf_range(0.45, 0.85)
		_put("dwarf_fallen_ruins", h, x + _rng.randf_range(-spread, spread), z + _rng.randf_range(-spread, spread), _rng.randf() * TAU, {"collide": "box", "sink": 0.02})


# --- damage ------------------------------------------------------------------

## 0 = standing, 1 = lowered and leaning, 2 = stump, 3 = gone. Damage is greatest at the collapse point `q` and fades with distance, so a
## fallen wall keeps its remnants at the edges of the break.
func _damage(p: Vector2, q: Vector2, reach: float, course: int) -> int:
	if reach <= 0.0:
		return 0
	var r := reach * (1.0 + 0.45 * float(course))
	var d := p.distance_to(q)
	if d < r * 0.4:
		return 3
	if d < r * 0.7:
		return 2
	if d < r:
		return 1
	return 1 if (course == 0 and _rng.randf() < 0.08) else 0


# --- structures --------------------------------------------------------------

## A straight run of wall segments a -> b (local xz). `door` = segment index that becomes a doorway (-1 none).
func _run(a: Vector2, b: Vector2, courses: int, q: Vector2, reach: float, door: int, ends: Array = [true, true]) -> void:
	var len := a.distance_to(b)
	var n := maxi(1, int(round(len / SEG)))
	var seg := len / float(n)
	var dir := (b - a) / maxf(len, 0.001)
	var yaw := atan2(-dir.y, dir.x)   # the kit wall's long axis is its x axis
	var hw := seg * WALL_ASPECT
	for i in n:
		var p := a + dir * (seg * (float(i) + 0.5))
		var span := Vector2(seg * 0.5, 0.0)
		if i == door:
			_put("dwarf_stone_door_frame", seg * 1.03, p.x, p.y, yaw, {"span": span, "collide": "legs"})
			continue
		for c in courses:
			var lvl := _damage(p, q, reach, c)
			var lift := hw * float(c)
			var lower := c > 0 and _damage(p, q, reach, c - 1) >= 3
			if lvl >= 3:
				if c == 0:
					_rubble(p.x, p.y, 0.7, 2)
				continue
			if lower:
				continue   # nothing to stand on
			var o := {"span": span, "collide": "box", "lift": lift}
			if lvl == 1:
				o["sink"] = hw * 0.18
				o["roll"] = deg_to_rad(_rng.randf_range(-7.0, 7.0))
			elif lvl == 2:
				o["sink"] = hw * 0.55
				o["roll"] = deg_to_rad(_rng.randf_range(-12.0, 12.0))
				o["pitch"] = deg_to_rad(_rng.randf_range(-5.0, 5.0))
			_put("dwarf_stone_wall", hw, p.x, p.y, yaw, o)
			if lvl == 0 and c == courses - 1:
				_standing.append(p)
			if lvl == 2 and c == courses - 1:
				_rubble(p.x, p.y, 0.8, 1)
	for k in 2:
		if bool(ends[k]):
			_pillar(a if k == 0 else b, hw * float(courses), q, reach)


func _pillar(p: Vector2, wall_h: float, q: Vector2, reach: float) -> void:
	var lvl := _damage(p, q, reach, 0)
	var h := wall_h * 1.08
	if lvl >= 3:
		_rubble(p.x, p.y, 0.5, 1)
		_put("dwarf_broken_stone_pillar", h * 0.45, p.x, p.y, _rng.randf() * TAU, {"collide": "box"})
	elif lvl >= 1:
		_put("dwarf_broken_stone_pillar", h * 0.8, p.x, p.y, _rng.randf() * TAU, {"collide": "box"})
	else:
		_put("dwarf_stone_pillar", h, p.x, p.y, 0.0, {"collide": "box"})


func _point_of(corner: String, c: Vector2, half: Vector2) -> Vector2:
	var sx := 1.0 if corner.contains("e") else -1.0
	var sz := 1.0 if corner.contains("s") else -1.0
	return c + Vector2(sx * half.x, sz * half.y)


## A free-standing wall run from the data: from, to, h, ruin (0..1), collapse "from" or "to" (which end fell).
func _wall(s: Dictionary) -> void:
	var a := Vector2(s["from"][0], s["from"][1])
	var b := Vector2(s["to"][0], s["to"][1])
	var courses := maxi(1, int(round(float(s.get("h", 2.6)) / (SEG * WALL_ASPECT))))
	var q := a if str(s.get("collapse", "from")) == "from" else b
	_run(a, b, courses, q, 2.0 + float(s.get("ruin", 0.0)) * 10.0, -1, [s.get("pillar_from", true), s.get("pillar_to", true)])
	_rubble_line(a, b, q, float(s.get("ruin", 0.0)))


func _rubble_line(a: Vector2, b: Vector2, q: Vector2, ruin: float) -> void:
	if ruin <= 0.0:
		return
	var dir := (b - a).normalized()
	var side := Vector2(-dir.y, dir.x)
	for i in 3:
		var p := q + (dir if q == a else -dir) * (1.5 + float(i) * 1.1) + side * _rng.randf_range(-0.9, 0.9)
		_put("dwarf_fallen_ruins", _rng.randf_range(0.4, 0.75), p.x, p.y, _rng.randf() * TAU, {"collide": "box"})


func _arch(s: Dictionary) -> void:
	var h := float(s.get("h", 3.4))
	_put("dwarf_stone_arch", h, float(s["c"][0]), float(s["c"][1]), float(s.get("yaw", 0.0)), {"collide": "legs", "span": Vector2(h * 0.48, 0.0)})


func _path(s: Dictionary) -> void:
	var a := Vector2(s["from"][0], s["from"][1])
	var b := Vector2(s["to"][0], s["to"][1])
	var w := float(s.get("width", 3.0)) * 0.5
	_paved(minf(a.x, b.x) - (w if absf(b.x - a.x) < 0.01 else 0.0), maxf(a.x, b.x) + (w if absf(b.x - a.x) < 0.01 else 0.0),
		minf(a.y, b.y) - (w if absf(b.y - a.y) < 0.01 else 0.0), maxf(a.y, b.y) + (w if absf(b.y - a.y) < 0.01 else 0.0), float(s.get("worn", 0.2)))


## An open paved court; the listed sides ("e", "w") get low walls.
func _court(s: Dictionary) -> void:
	var c := Vector2(s["c"][0], s["c"][1])
	var half := Vector2(s["size"][0], s["size"][1]) * 0.5
	_paved(c.x - half.x, c.x + half.x, c.y - half.y, c.y + half.y, float(s.get("worn", 0.18)))
	var reach := 2.0 + float(s.get("ruin", 0.0)) * 10.0
	for side in s.get("walls", []):
		var x := c.x + (half.x if str(side) == "e" else -half.x) + (0.4 if str(side) == "e" else -0.4)
		var a := Vector2(x, c.y - half.y)
		var b := Vector2(x, c.y + half.y)
		_run(a, b, 1, a, reach, -1, [true, false])
	_furnish(s, c)


## A walled rectangle: house, tower or temple.
func _walled(s: Dictionary) -> void:
	var c := Vector2(s["c"][0], s["c"][1])
	var size := Vector2(s["size"][0], s["size"][1])
	var half := size * 0.5
	var courses := maxi(1, int(round(float(s.get("h", 2.6)) / (SEG * WALL_ASPECT))))
	var collapse := str(s.get("collapse", ""))
	var ruin := float(s.get("ruin", 0.0))
	var q := _point_of(collapse, c, half) if collapse != "" else Vector2(1e6, 1e6)
	var reach := 2.0 + ruin * 10.0 if collapse != "" else 0.0
	var skip: Array = s.get("skip", [])
	var door := str(s.get("door", ""))
	var sides := {
		"n": [Vector2(-half.x, -half.y), Vector2(half.x, -half.y)], "s": [Vector2(-half.x, half.y), Vector2(half.x, half.y)],
		"w": [Vector2(-half.x, -half.y), Vector2(-half.x, half.y)], "e": [Vector2(half.x, -half.y), Vector2(half.x, half.y)],
	}
	_paved(c.x - half.x + 0.3, c.x + half.x - 0.3, c.y - half.y + 0.3, c.y + half.y - 0.3, 0.2 + ruin * 0.25)   # the foundation floor
	_standing.clear()
	for side in sides:
		if skip.has(side):
			continue
		var a: Vector2 = c + sides[side][0]
		var b: Vector2 = c + sides[side][1]
		var len := a.distance_to(b)
		var n := maxi(1, int(round(len / SEG)))
		_run(a, b, courses, q, reach, (n / 2) if side == door else -1, [false, false])
	for corner in ["nw", "ne", "sw", "se"]:
		var on_skipped := false
		for sd in skip:
			if corner.contains(str(sd)):
				on_skipped = true
		if not on_skipped:
			_pillar(_point_of(corner, c, half), SEG * WALL_ASPECT * float(courses), q, reach)
	_roof(c, half, courses, q, reach, float(s.get("roof", 0.0)), collapse)
	for b in s.get("blocks", []):   # [x, z, size x, size y, size z, yaw]: a raised platform
		_put("dwarf_stone_pedestal", 1.0, c.x + float(b[0]), c.y + float(b[1]), float(b[5]), {"collide": "mesh", "scale": Vector3(float(b[2]) / 0.73, float(b[3]), float(b[4]) / 0.73)})
	_furnish(s, c)


## Roof slabs rest on the wall tops: only cells on the building's edge ring, and only those away from the collapse; one slab lies fallen inside.
func _roof(c: Vector2, half: Vector2, courses: int, q: Vector2, reach: float, share: float, collapse: String) -> void:
	if share <= 0.0:
		return
	var nx := maxi(1, int(ceil(half.x * 2.0 / SEG - 0.01)))
	var nz := maxi(1, int(ceil(half.y * 2.0 / SEG - 0.01)))
	var cw := half.x * 2.0 / float(nx)
	var cd := half.y * 2.0 / float(nz)
	var diag := half.length() * 2.0
	var top := SEG * WALL_ASPECT * float(courses)
	for i in nx:
		for j in nz:
			if nx > 2 and nz > 2 and i > 0 and i < nx - 1 and j > 0 and j < nz - 1:
				continue   # nothing holds up the middle
			var p := c + Vector2(-half.x + (float(i) + 0.5) * cw, -half.y + (float(j) + 0.5) * cd)
			if collapse != "" and p.distance_to(q) / diag < 1.0 - share:
				continue
			var held := 0
			for w in _standing:
				if p.distance_to(w) < maxf(cw, cd) * 0.95:
					held += 1
			if held < 2:
				continue   # a slab needs standing wall under two of its edges
			var sl := _put("dwarf_cobblestone_floor_tile", 0.07 * maxf(cw, cd) * 1.04, p.x, p.y, float(_rng.randi() % 2) * PI * 0.5, {"lift": top - 0.02})
			if sl != null:
				sl.rotation.x = deg_to_rad(_rng.randf_range(-2.5, 2.5))
	if collapse != "":
		var inward := (c - q).normalized()
		var fp := q + inward * 1.6
		var fs := _put("dwarf_cobblestone_floor_tile", 0.07 * SEG, fp.x, fp.y, _rng.randf() * TAU, {"lift": 0.5})
		if fs != null:
			fs.rotation.x = deg_to_rad(24.0)
			fs.rotation.z = deg_to_rad(_rng.randf_range(-8.0, 8.0))


## furnish: [model, height, x, z, yaw, collide, (lift)] relative to the structure's centre.
func _furnish(s: Dictionary, c: Vector2) -> void:
	for f in s.get("furnish", []):
		var lift := float(f[6]) if f.size() > 6 else 0.0
		_put(str(f[0]), float(f[1]), c.x + float(f[2]), c.y + float(f[3]), float(f[4]), {"collide": str(f[5]) if f[5] is String else ("box" if bool(f[5]) else "none"), "lift": lift, "shrink": 0.7})

