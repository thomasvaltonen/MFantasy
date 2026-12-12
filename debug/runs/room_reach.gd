extends Node
## Kehittäjätyökalu: alueen tilojen kävelyverkkoyhteydet. Käyttö: godot --headless --path . debug/runs/room_reach.tscn -- r2
## Tulostaa tilan tavoitettavuuden aloituspisteestä ja kävelyreitin olemassaolon linkin päätepisteiden välillä.

const FLOOR_OFFSETS := [
	Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4),
	Vector2(0.3, 0.3), Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3),
]


## A room needs a reachable floor point. Taking the nearest point to the room centre
## can select a decorative ledge on a separate navigation island.
func _room_point(r: Region, map: RID, hall: Array, start: Vector3) -> Variant:
	var candidate: Variant = null
	for off: Vector2 in FLOOR_OFFSETS:
		var x := float(hall[0]) + off.x * float(hall[3])
		var z := float(hall[2]) + off.y * float(hall[4])
		var floor := r.floor_near(x, z, float(hall[1]) + 2.0)
		if floor.y == -INF:
			continue
		var point := NavigationServer3D.map_get_closest_point(map, floor + Vector3.UP * 0.2)
		if point.distance_to(floor) > 1.0:
			continue
		if _connected(map, start, point):
			return point
		if candidate == null:
			candidate = point
	return candidate


func _connected(map: RID, a: Vector3, b: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(map, a, b, true)
	return not path.is_empty() and (path[path.size() - 1] as Vector3).distance_to(b) < 1.5


func _ready() -> void:
	var rid: String = OS.get_cmdline_user_args()[0]
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	for _i in 20:
		await get_tree().physics_frame
	var map: RID = r.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map)
	await get_tree().physics_frame
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, r.spawn_point())
	var spaces: Dictionary = DataDB.region_def(rid).get("spaces", {})
	var pts := {}
	var bad := []
	for k in spaces:
		var p: Variant = _room_point(r, map, spaces[k]["hall"], start)
		pts[k] = p
		if p == null:
			print("ROOM %s: ei kävelyverkkoa salissa" % k)
			bad.append(k)
		elif not _connected(map, start, p):
			print("ROOM %s: ei reittiä aloituspisteestä (verkkopiste %s)" % [k, str((p as Vector3).snapped(Vector3.ONE * 0.1))])
			bad.append(k)
	print("ROOMS %d, tavoittamatta %d: %s" % [spaces.size(), bad.size(), str(bad)])
	for l in DataDB.region_def(rid).get("space_links", []):
		var a: Variant = pts.get(str(l[0]))
		var b: Variant = pts.get(str(l[1]))
		var ok: bool = a != null and b != null and _connected(map, a, b)
		print("LINK %s-%s %s: %s" % [l[0], l[1], l[2] if l.size() > 2 else "", "ok" if ok else "POIKKI"])
	get_tree().quit()
