extends Node
## Kehittäjätyökalu: kuva yksittäisestä hehkusienestä (ei alun ryppään vieressä) aloitusalueella; tarkistaa sienen oman valon.
## Käyttö: godot --path . debug/shots/glow_shot.tscn -- <kuva> [n: monesko sieni]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(194454)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var pk: Pickup = null
	var waited := 0
	var nth := int(a[1]) if a.size() > 1 else 0
	while waited < 20000 and pk == null:
		await get_tree().physics_frame
		waited += 1
		if waited % 60 != 0:
			continue
		var cands: Array = []
		for n in get_tree().get_nodes_in_group("pickups"):
			var p := n as Pickup
			if p != null and p.item_id == GlowSpot.ITEM and p.has_node("GlowLight"):
				cands.append(p)
		if cands.size() > nth:
			pk = cands[nth]
	print("GLOW lights ", get_tree().get_nodes_in_group("pickups").filter(func(n: Node) -> bool: return n.has_node("GlowLight")).size(), " at ", pk.global_position)
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.global_position = pk.global_position + Vector3(2.2, 1.4, 2.2)
	cam.look_at(pk.global_position)
	cam.current = true
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null:
		pl.visible = false
	for _i in 40:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
