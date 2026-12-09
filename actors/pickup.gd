class_name Pickup
extends Node3D
## Syötävä esine maassa (sieni, liha, kiviaines). E syö lähimmän.

var item_id := ""
var def: Dictionary
var world_id := -1  # WorldState-id (pysyvä esine)
var region_id := ""
var source: Node  # ruumis, josta tämä on syötävä kohta (ei omaa mallia)


static func spawn(parent: Node, id: String, pos: Vector3) -> Pickup:
	var p := Pickup.new()
	p.item_id = id
	parent.add_child(p)
	p.global_position = pos
	return p


## Asettaa esineen tarkasti lattiaan (säde alaspäin), jotta mikään ei leiju tai uppoa.
func _snap_to_ground() -> void:
	if not is_inside_tree():
		return
	# lattia mitataan esineen pohjan alueelta viidestä pisteestä (keskipiste ja kulmat), esine upotetaan muutaman sentin (core/placement.gd)
	var space := get_world_3d().direct_space_state
	var ground := func(x: float, z: float) -> Vector3:
		var from := Vector3(x, global_position.y + 0.8, z)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -14.0, 0), 1)   # myös ilmassa pudotettu esine päätyy lattialle
		var hit := space.intersect_ray(q)
		return (hit["position"] as Vector3) if not hit.is_empty() else Vector3(x, -INF, z)
	var h := Placement.heights(ground, global_position.x, global_position.z, 0.22)
	var y := Placement.rest_y(h)
	if y != -INF:
		global_position = Vector3(global_position.x, y, global_position.z)
		if world_id >= 0 and GameState.world != null:
			GameState.world.item_moved(region_id, world_id, global_position)   # tallennettu paikka vastaa todellista


func _ready() -> void:
	_snap_to_ground.call_deferred()
	add_to_group("pickups")
	set_meta("grounded", true)
	set_meta("item", item_id)
	add_to_group("inspectables")
	if DataDB.equipment["items"].has(item_id):
		var ed: Dictionary = DataDB.equipment["items"][item_id]
		def = {"name": ed["name"], "eat_time": 0.4, "shape": "gear", "glow": null, "tier": ed["tier"]}
	else:
		def = DataDB.items[item_id]
	if source == null:
		_build()
	else:
		source.tree_exited.connect(queue_free)


func is_equipment() -> bool:
	return str(def.get("shape", "")) == "gear"


func display_name() -> String:
	if source != null:
		return "corpse (%s)" % str(source.cfg["name"])
	return str(def["name"])


## Syöty: ruumis katoaa, esine poistuu.
func consume() -> void:
	if world_id >= 0 and GameState.world != null:
		GameState.world.item_taken(region_id, world_id)
	if source != null and is_instance_valid(source) and source.has_method("eaten"):
		source.eaten()
	queue_free()


static func spawn_corpse(parent: Node, enemy: Node, id: String) -> Pickup:
	var p := Pickup.new()
	p.item_id = id
	p.source = enemy
	parent.add_child(p)
	p.global_position = enemy.global_position
	return p


func _build() -> void:
	# esineet ovat valmiita malleja (data/props.json); malli valitaan esineen muodon mukaan, koko metreinä
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(item_id) + int(global_position.x * 10.0) + int(global_position.z * 10.0)
	var node: Node3D = null
	match str(def["shape"]):
		"mushroom":
			node = PropKit.make("fungus", rng, 0.32)
		"meat":
			node = PropKit.make("meat", rng, 0.32, "width")
		"crystal":
			node = PropKit.make("mineral", rng, 0.4)
		"gear":
			var slot := str(DataDB.equipment["items"].get(item_id, {}).get("slot", ""))
			var role := {"torso": "armor", "hands": "gloves", "amulet": "charm", "head": "crown", "ring": "charm", "weapon": "weapon", "belt": "sack", "boots": "armor"}.get(slot, "sack") as String
			node = PropKit.make(role, rng, 0.45, "width")
	if node == null:
		return
	node.rotation.y = rng.randf() * TAU
	add_child(node)
	var g: Variant = def.get("glow")
	if g is Array:
		_glow_models(node, Color(g[0], g[1], g[2]))   # hehkuvat esineet erottuvat pimeässä
	if item_id == GlowSpot.ITEM:
		_add_glow_light.call_deferred()   # 5.12. käyttäjä: jokainen hehkusieni valaisee kuten alun ryväs (ryppään omaa valoa ei tuplata)


## Pieni oma valo hehkusienelle; ei varjoja ja häivytys etäisyyden mukaan (monta valoa alueella). Ei kuulu ryhmään light_sources (kuten GlowSpot).
func _add_glow_light() -> void:
	if not is_inside_tree():
		return
	for gs in get_tree().get_nodes_in_group("glow_spots"):
		if Vector2((gs as Node3D).global_position.x - global_position.x, (gs as Node3D).global_position.z - global_position.z).length() < 2.0:
			return
	var l := OmniLight3D.new()
	l.name = "GlowLight"
	l.light_color = Color(0.4, 0.95, 0.65)
	l.light_energy = 0.9
	l.omni_range = 4.5
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 28.0
	l.distance_fade_length = 8.0
	l.position = Vector3(0, 0.5, 0)
	add_child(l)


func _glow_models(root: Node, col: Color) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var mesh := mi.mesh.duplicate() as Mesh   # oma kopio: jaettua mallia ei muuteta
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i) as StandardMaterial3D
			var m: StandardMaterial3D = src.duplicate() if src != null else StandardMaterial3D.new()
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 0.9
			(mesh as ArrayMesh).surface_set_material(i, m)
		mi.mesh = mesh


## Pysyvä esine: kirjataan WorldStateen, jotta se säilyy alueen vapautuksen ja tallennuksen yli.
static func spawn_persistent(parent: Node, p_region: String, id: String, pos: Vector3) -> Pickup:
	var w: WorldState = GameState.world
	if w == null or p_region == "":
		return spawn(parent, id, pos)
	var wid := w.new_id()
	(w.region(p_region)["items"] as Array).append({"id": wid, "type": id, "pos": [pos.x, pos.y, pos.z]})
	var p := spawn(parent, id, pos)
	p.world_id = wid
	p.region_id = p_region
	return p


var inspect_kind: String:
	get:
		return "gear" if is_equipment() else ("corpse" if source != null else "food")


func meal_size() -> String:
	return str(source.cfg.get("size", "")) if is_instance_valid(source) else ""


func meal_duration() -> float:
	var ordinary := float(def["eat_time"])
	if not is_instance_valid(source):
		return ordinary
	return float(DataDB.survival["heavy_eating"]["time"].get(meal_size(), ordinary))


func meal_family() -> String:
	return source.family() if is_instance_valid(source) and source.has_method("family") else ""


func appraise_lines(level: int) -> Array:
	var lines: Array = [display_name()]
	if source != null:
		var carry: Dictionary = DataDB.survival["carry"]
		lines.append("Too heavy to drag." if meal_size() in carry["too_big"] else
			"Press %s to drag it." % KeyBindings.key_name("stash"))
		if level >= 2:
			lines.append("Eating takes %.1f s. Feeding can draw attention." % meal_duration())
		if level >= 3:
			var effect: Dictionary = DataDB.survival["heavy_eating"]["family_effects"].get(meal_family(), {})
			if effect.has("appraise"):
				lines.append(str(effect["appraise"]))
		return lines
	if is_equipment():
		var d: Dictionary = DataDB.equipment["items"][item_id]
		lines.append("%s   ·   tier %d" % [str(DataDB.equipment["slot_names"][d["slot"]]), int(d["tier"])] if level >= 2 else str(d["desc"]))
		if level >= 2:
			lines.append(GameState.run.equipment.describe(item_id))
		if level >= 3:
			lines.append(str(d["desc"]))
		return lines
	var it: Dictionary = DataDB.items[item_id]
	if level >= 2:
		lines.append("Nutrition +%d   ·   HP +%d" % [int(it["hunger"]), int(it["heal"])])
	if level >= 3:
		lines.append("Eating takes %.1f s. Keep it with %s." % [meal_duration(), KeyBindings.key_name("stash")])
	return lines
