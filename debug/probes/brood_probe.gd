extends Node
## Developer tool: the spider nest's mechanics in r2 (world/brood_nest.gd). Lists the trip webs and clutches, walks the player (not sneaking) through the first
## web and next to the first clutch, and prints what the den did; then fires the widow's brood and the elder's rally.
## godot --headless --path . debug/probes/brood_probe.tscn

func _ready() -> void:
	GameState.new_world(4321)
	GameState.world.current_region = "r2"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 90:
		await get_tree().physics_frame
	var reg: Region = room.region
	var nest := reg.get_node_or_null("BroodNest") as BroodNest
	if nest == null:
		print("NO BroodNest")
		get_tree().quit()
		return
	print("trips ", nest.trips.size(), " clutches ", nest.clutches.size())
	for t: Dictionary in nest.trips:
		print("  web ", t["pos"], " tribe ", t["tribe"], " half_w ", t["half_w"], " half_h ", t["half_h"])
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	player.sneaking = false
	var t0: Dictionary = nest.trips[0]
	var w := reg._tribe_watches[str(t0["tribe"])] as TribeWatch
	print("before: phase ", w.mind.phase, " alert ", w.mind.alert)
	player.global_position = (t0["pos"] as Vector3) - Vector3(0, float(t0["half_h"]), 0) + Vector3(0, 0.2, 0)
	for _i in 30:
		await get_tree().physics_frame
	print("after web: snapped=", t0["snapped_at"] > -INF, " phase ", w.mind.phase, " alert ", w.mind.alert)
	var c0: Dictionary = nest.clutches[0]
	player.global_position = (c0["pos"] as Vector3) + Vector3(1.0, 0.2, 0)
	for _i in 120:
		await get_tree().physics_frame
	var hatchlings := 0
	for o in get_tree().get_nodes_in_group("enemies"):
		if (o as Node).has_meta("brood_hatchling"):
			hatchlings += 1
	print("after clutch: state=", c0["state"], " hatchlings=", hatchlings)
	# the big ones
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and e.monster_id in ["widow_giant", "elder_spider"] and e.special != null:
			e.hp = e.max_hp * 0.5
			var sp := e.special as BossSpecial
			var ids: Array = []
			for a: Dictionary in sp.list:
				ids.append(str(a["id"]) + ":" + str(sp._fits(a)))
			print(e.monster_id, " specials fit: ", ids)
	get_tree().quit()
