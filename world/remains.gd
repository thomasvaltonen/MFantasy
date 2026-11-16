class_name Remains
extends Node3D
## Edellisen goblinin jäänteet kuolinpaikalla (sukupolvi-kuolema). E tutkii: antaa vähän kokemusta ja syötävää. Kertaluontoinen.

var trace_index := -1
var region_id := ""
var looted := false


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.82, 0.78, 0.66)
	bone.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = trace_index + 17
	for i in 6:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.045
		c.height = rng.randf_range(0.3, 0.55)
		m.mesh = c
		m.material_override = bone
		m.position = Vector3(rng.randf_range(-0.4, 0.4), 0.05, rng.randf_range(-0.4, 0.4))
		m.rotation_degrees = Vector3(90, rng.randf() * 360.0, rng.randf_range(-15, 15))
		add_child(m)
	var skull := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.24
	skull.mesh = s
	skull.material_override = bone
	skull.position = Vector3(0.1, 0.14, -0.05)
	add_child(skull)
	var sash := StandardMaterial3D.new()
	sash.albedo_color = Color(0.3, 0.2, 0.14)
	var bag := MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 0.2
	bs.height = 0.28
	bag.mesh = bs
	bag.material_override = sash
	bag.position = Vector3(-0.25, 0.14, 0.15)
	add_child(bag)


func prompt() -> String:
	return "" if looted else "[E] Tutki jäänteitä"


func interact(_player: Node) -> void:
	if looted:
		return
	looted = true
	var w: WorldState = GameState.world
	if w != null and trace_index >= 0 and trace_index < w.traces.size():
		w.traces[trace_index]["looted"] = true
	var cfg: Dictionary = DataDB.balance.get("generation", {})
	GameState.run.add_xp(float(cfg.get("remains_xp", 30)))
	for i in int(cfg.get("remains_food", 2)):
		var off := Vector3(GameState.rng.randf_range(-0.6, 0.6), 0.0, GameState.rng.randf_range(-0.6, 0.6))
		Pickup.spawn_persistent(get_parent(), region_id, "glow_mushroom", global_position + off + Vector3(0, 0.1, 0))
	if w != null and trace_index >= 0 and trace_index < w.traces.size():
		for gid in w.traces[trace_index].get("gear", []):
			if GameState.run.equipment.has_def(str(gid)):
				GameState.run.equipment.add_item(str(gid))
				Events.message.emit("[Löysit edellisen goblinin varusteen: %s.]" % str(DataDB.equipment["items"][gid]["name"]), "highlight")
	Events.message.emit("[Edellisen goblinin jäänteet. Jotain jäi vielä talteen.]", "highlight")
	for c in get_children():
		if c is MeshInstance3D:
			c.queue_free()


const inspect_kind := "remains"


func appraise_lines(level: int) -> Array:
	var lines: Array = ["Edellisen goblinin jäänteet"]
	var w: WorldState = GameState.world
	if w == null or trace_index < 0 or trace_index >= w.traces.size():
		return lines
	var t: Dictionary = w.traces[trace_index]
	if level >= 2:
		lines.append("Hahmo nro %d   ·   muoto: %s" % [int(t.get("generation", 1)), str(DataDB.forms[str(t["form"])]["name"]) if DataDB.forms.has(str(t["form"])) else "?"])
	if level >= 3:
		lines.append("Tutkitut: " + ("kyllä" if looted else "ei vielä"))
	if level >= 4 and not looted:
		lines.append("Mukana saattaa olla varusteita.")
	return lines
