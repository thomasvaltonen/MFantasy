class_name LavaField
extends Node
## The lava of a region as a hazard (13.12.2026, user: lava hurts whoever touches it and creatures do not walk over it as if it were nothing).
## world/magma_habitat.gd registers every stretch of river and every pool; the navigation bake carves them out (carve), so paths go round, and
## whoever stands in lava burns. Creatures of the magma faction are at home in the heat and take no harm,
## and giants step over it. Numbers: survival.json "lava".

const EDGE_M := 0.15

var region: Region
var areas: Array = []   ## [outline: PackedVector2Array (world xz), floor y]
var _t := 0.0


func _ready() -> void:
	add_to_group("lava_fields")


static func of(r: Region) -> LavaField:
	if r.lava == null:
		r.lava = LavaField.new()
		r.lava.name = "LavaField"
		r.lava.region = r
		r.add_child(r.lava)
	return r.lava


## One stretch of a river: a quad from a to b (world points on the floor), `half` metres to each side.
func add_segment(a: Vector3, b: Vector3, half: float) -> void:
	var along := Vector2(b.x - a.x, b.z - a.z)
	if along.length() < 0.01:
		return
	along = along.normalized()
	var side := Vector2(-along.y, along.x) * half
	var p := Vector2(a.x, a.z) - along * 0.15
	var q := Vector2(b.x, b.z) + along * 0.15
	areas.append([PackedVector2Array([p + side, q + side, q - side, p - side]), (a.y + b.y) * 0.5])


func add_pool(outline: PackedVector2Array, floor_y: float) -> void:
	areas.append([outline, floor_y])


## True when a body whose feet are at `p` (world) stands in lava; above it (a jump) is safe.
func covers(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for a: Array in areas:
		var y: float = a[1]
		if p.y < y - 0.8 or p.y > y + 0.45:
			continue
		if Geometry2D.is_point_in_polygon(q, a[0]):
			return true
	return false


## Cuts the lava out of the walkable ground with a narrow margin (a full body radius on top shut the big creatures out of the whole room).
func carve(src: NavigationMeshSourceGeometryData3D) -> void:
	for a: Array in areas:
		for wide: PackedVector2Array in Geometry2D.offset_polygon(a[0], EDGE_M):
			var verts := PackedVector3Array()
			for q: Vector2 in wide:
				verts.append(Vector3(q.x, 0.0, q.y))
			src.add_projected_obstruction(verts, float(a[1]) - 0.8, 1.8, true)


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or areas.is_empty():
		return
	var cfg: Dictionary = DataDB.survival["lava"]
	_t = float(cfg["tick_s"])
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and p.state != Player.State.DEAD and covers(p.global_position):
		p.apply_slow(float(cfg["slow_mult"]), _t + 0.15)
		p.take_hit(float(cfg["player_damage"]), p.global_position, 0.0, "The lava took you.", "fire", false)
		Sfx.play_at("burst_fire", p.global_position, -6.0, 0.25)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and e.faction != "magma" and e.body_radius <= 1.05 and covers(e.global_position):
			e.burn(float(cfg["creature_damage"]))
