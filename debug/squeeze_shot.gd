extends Node3D
## Kehittäjätyökalu: kuvat aarrehuoneen ahtaasta kohdasta salin puolelta ja huoneen puolelta (debug/nests/r1_squeeze_*.png).
func _ready() -> void:
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build("r1", false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 1.4
	own.omni_range = 12.0
	add_child(own)
	for _i in 40:
		await get_tree().process_frame
	var info: Dictionary = (r.def["sites"]["rooms"] as Array)[0]
	var tr: Dictionary = (r.def["treasure_rooms"] as Array)[0]
	var hall := Vector2(float(info["hall"][0]), float(info["hall"][1]))
	var door_off := {"+x": Vector2(1, 0), "-x": Vector2(-1, 0), "+z": Vector2(0, 1), "-z": Vector2(0, -1)}[str(tr["door"])] as Vector2
	var half := (float(tr["w"]) if door_off.y == 0.0 else float(tr["d"])) * 0.5
	var door := Vector2(float(tr["pos"][0]), float(tr["pos"][2])) + door_off * (half + 0.2)
	var dir := (hall - door).normalized()
	var at := door + dir * door.distance_to(hall) * 0.45
	var fy := float(tr["pos"][1])
	for k in {"hall": 4.5, "room": -4.5}:
		var d: float = {"hall": 4.5, "room": -4.5}[k]
		var p := at + dir * d
		var g := r.floor_physical(p.x, p.y, fy + 3.0)
		cam.global_position = Vector3(p.x, g.y + 1.0, p.y)
		own.global_position = cam.global_position + Vector3(0, 0.6, 0)
		cam.look_at(Vector3(at.x, g.y + 0.9, at.y))
		for _i in 6:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://debug/nests/r1_squeeze_%s.png" % k)
	get_tree().quit()
