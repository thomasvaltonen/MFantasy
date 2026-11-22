extends Node
## Kehittäjätyökalu: kuvat aarrehuoneen oviaukosta pelaajan kuvakulmasta (käytävästä, oven luota, huoneen sisältä). Käyttö: godot --path . debug/room_door_shot.tscn -- <alue> <huone-indeksi> <kuvan-etuliite> [siemen]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(int(a[3]) if a.size() > 3 else 7)
	GameState.world.current_region = a[0]
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 6:
		await get_tree().physics_frame
	var reg: Region = w.get("region")
	var done := [false]
	reg.build_finished.connect(func() -> void: done[0] = true)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var idx := int(a[1])
	var tr: Dictionary = reg.def["treasure_rooms"][idx]
	var site: Dictionary = {}
	for rs in reg.def["sites"]["rooms"]:
		if int(rs["tr"]) == idx:
			site = rs
	var pts: Array = reg.def["cave"]["tubes"][int(site["tube"])]["points"]
	var d0 := Vector3(pts[0][0], pts[0][1], pts[0][2])
	var d1 := Vector3(pts[1][0], pts[1][1], pts[1][2])
	var out := Vector3(d1.x - d0.x, 0.0, d1.z - d0.z).normalized()   # oviaukolta käytävää pitkin poispäin huoneesta
	var p := get_tree().get_first_node_in_group("player") as Player
	var views := [["tunnel", d0 + out * 7.0, -out], ["door", d0 + out * 2.2, -out], ["inside", d0 - out * 3.0, out], ["side", d0 + out * 3.0 + Vector3(out.z, 0, -out.x) * 1.6, (-out + Vector3(-out.z, 0, out.x) * 0.5).normalized()]]
	for v in views:
		var f := reg.floor_near(v[1].x, v[1].z, d0.y + 1.0)
		p.global_position = f + Vector3(0, 0.3, 0)
		var dir: Vector3 = v[2]
		p._yaw = atan2(-dir.x, -dir.z)
		p._pitch = -0.1
		for _i in 40:
			await get_tree().physics_frame
		p.global_position = f + Vector3(0, 0.3, 0)
		for _i in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[2], v[0]])
	get_tree().quit()
