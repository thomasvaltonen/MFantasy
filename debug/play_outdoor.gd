extends Node
## Kehittäjäkäynnistin: avaa pelin suoraan ulkoalueelle (kylän laidalle), tallennus pois päältä.
## Käyttö: tools\godot.cmd --path . debug/play_outdoor.tscn   (ikkunallinen)
func _ready() -> void:
	GameState.new_world(194454)
	GameState.world.current_region = "r6"
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var waited := 0
	while waited < 20000 and not _region_ready(w):   # alueen rakennus (luolan generointi) voi kestää, jos välimuisti puuttuu
		await get_tree().physics_frame
		waited += 1
	for _i in 8:
		await get_tree().physics_frame
	var reg: Region = null
	for n in w.get_children():
		if n is Region:
			reg = n
	if reg == null or reg.outdoor == null:
		return
	var c: Vector2 = reg.outdoor.village_center
	var pos := Vector2(c.x + 9.0, c.y)
	var p := get_tree().get_first_node_in_group("player") as Player
	var g: Variant = reg.outdoor.ground_at(pos.x, pos.y)
	if p != null and g != null:
		p.global_position = (g as Vector3) + Vector3(0, 0.6, 0)
		p._yaw = atan2(c.x - pos.x, c.y - pos.y) + PI


func _region_ready(w: Node) -> bool:
	for n in w.get_children():
		if n is Region and (n as Region).outdoor != null:
			return true
	for n in get_tree().get_nodes_in_group("regions"):
		if (n as Region).outdoor != null:
			return true
	return false
