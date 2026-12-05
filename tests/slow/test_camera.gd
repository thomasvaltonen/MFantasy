extends GutTest
## Kamera ei karkaa kattojen läpi eikä jää kallion sisään matalien kattojen alla (aarrehuoneiden kattotestit poistettu 6.12.2026: erilliset huoneet korvattiin kivikansan holvilla).

var room: Node3D
var player: Player


## Maailma rakennetaan kerran tiedostoa kohden (testit eivät muuta sitä pysyvästi).
func after_all() -> void:
	if room != null:
		room.queue_free()
		room = null
	get_tree().paused = false


func before_all() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 3:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()


## SDF:n mittaustarkkuus (verkon solu 0,7 m, kohina): alle 10 cm pinnan sisäpuolella oleva kamera on pinnan tasolla, ei kallion sisällä.
const AIR_TOL := 0.1


## Ensimmäinen kallion korkeus pisteen yläpuolella (SDF: ilma loppuu).
func _ceiling_y(from: Vector3) -> float:
	var y := 0.0
	while y < 12.0:
		if room.region.cave.sdf.air(from + Vector3(0, y, 0)) > 0.0:
			return from.y + y
		y += 0.05
	return from.y + 12.0


func _cam_after(pos: Vector3, yaw: float, pitch: float) -> Vector3:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player._yaw = yaw
	player._pitch = pitch
	player._cam_pivot.global_position = pos + Vector3(0, player._cam_h, 0)   # kamera on siirretty paikalleen (pehmeä seuranta ei viivytä mittausta)
	for _i in 4:
		await get_tree().physics_frame
		await get_tree().process_frame
	return player._camera.global_position


func test_camera_spring_uses_shape_and_world_mask() -> void:
	assert_not_null(player._spring.shape, "SpringArm käyttää muotoa (ei pelkkää sädettä)")
	assert_true((player._spring.collision_mask & 1) != 0, "SpringArm osuu maailman kerrokseen")
	# rakennettujen osien törmäykset ovat kerroksessa 1
	for tr_node in get_tree().get_nodes_in_group("treasure_rooms"):
		for b in tr_node.find_children("*", "StaticBody3D", true, false):
			assert_true(((b as StaticBody3D).collision_layer & 1) != 0)


func test_camera_never_ends_up_inside_rock_under_low_ceilings() -> void:
	# F8 18:29:19: pelaajan alla/yllä matala kalliokatto, kamera meni kiven sisään (pallon muotoinen jousivarsi alkoi törmäyksen sisältä). Aloitusalueen kaikista matalista kattokohdista otetaan näyte.
	var reg: Region = room.region
	var sdf: CaveSdf = reg.cave.sdf
	var spots: Array = []
	var x := sdf.bounds_min.x + 2.0
	while x < sdf.bounds_max.x - 2.0:
		var z := sdf.bounds_min.z + 2.0
		while z < sdf.bounds_max.z - 2.0:
			var fp: Vector3 = reg.floor_at(x, z)
			if fp.y != -INF and sdf.air(fp + Vector3(0, 0.5, 0)) < -0.2:   # oikea tila, ei hiushalkeama
				var h := 0.4
				while h < 4.0 and sdf.air(fp + Vector3(0, h, 0)) <= 0.0:
					h += 0.1
				if h >= 1.1 and h < 2.8:   # pelaajan kapseli (1,0 m) mahtuu alle
					spots.append(fp)
			z += 2.0
		x += 2.0
	assert_gt(spots.size(), 5, "aloitusalueella on matalia kattokohtia")
	var bad: Array = []
	for i in range(0, spots.size(), maxi(1, spots.size() / 12)):
		for yaw in [0.0, 1.57, 3.14, 4.71]:
			for pitch in [-0.5, 0.2]:
				var cam: Vector3 = await _cam_after(spots[i] + Vector3(0, 0.15, 0), yaw, pitch)
				if sdf.air(cam) >= AIR_TOL:
					bad.append("%s yaw %.1f pitch %.1f ilma %.2f" % [str(cam.snapped(Vector3(0.1, 0.1, 0.1))), yaw, pitch, sdf.air(cam)])
	assert_eq(bad.size(), 0, "kamera kallion sisällä: %s" % str(bad.slice(0, 5)))
