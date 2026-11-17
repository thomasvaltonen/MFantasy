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
		return "ruumis (%s)" % str(source.cfg["name"])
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


func _mat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func _add(mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	add_child(mi)


func _build() -> void:
	var g: Variant = def.get("glow")
	var glow := Color(g[0], g[1], g[2]) if g is Array else Color(0.5, 0.45, 0.4)
	match str(def["shape"]):
		"mushroom":
			var stem := CylinderMesh.new()
			stem.top_radius = 0.04
			stem.bottom_radius = 0.06
			stem.height = 0.28
			_add(stem, _mat(Color(0.8, 0.85, 0.8)), Vector3(0, 0.14, 0))
			var cap := SphereMesh.new()
			cap.radius = 0.17
			cap.height = 0.22
			_add(cap, _mat(glow, 1.8), Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
		"meat":
			var blob := SphereMesh.new()
			blob.radius = 0.2
			blob.height = 0.34
			_add(blob, _mat(Color(0.65, 0.18, 0.16)), Vector3(0, 0.15, 0), Vector3.ZERO, Vector3(1.2, 0.8, 0.9))
			var bone := CylinderMesh.new()
			bone.top_radius = 0.035
			bone.bottom_radius = 0.035
			bone.height = 0.4
			_add(bone, _mat(Color(0.9, 0.88, 0.8)), Vector3(0.1, 0.2, 0), Vector3(0, 0, 70))
		"gear":
			var tier_cols: Array[Color] = [Color(0.75, 0.7, 0.6), Color(0.5, 0.8, 1.0), Color(1.0, 0.75, 0.3)]
			var tier_col: Color = tier_cols[clampi(int(def["tier"]) - 1, 0, 2)]
			var bundle := BoxMesh.new()
			bundle.size = Vector3(0.34, 0.14, 0.24)
			_add(bundle, _mat(Color(0.3, 0.22, 0.16)), Vector3(0, 0.1, 0), Vector3(0, 25, 0))
			var gem := SphereMesh.new()
			gem.radius = 0.08
			gem.height = 0.16
			_add(gem, _mat(tier_col, 2.2), Vector3(0, 0.24, 0))
		"crystal":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.09
			cone.height = 0.4
			var cm := _mat(glow, 0.9)
			_add(cone, cm, Vector3(0, 0.2, 0), Vector3(0, 0, 8))
			_add(cone, cm, Vector3(0.12, 0.12, 0.05), Vector3(0, 0, -28), Vector3(0.7, 0.7, 0.7))
			_add(cone, cm, Vector3(-0.1, 0.1, -0.05), Vector3(10, 0, 30), Vector3(0.6, 0.6, 0.6))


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


func appraise_lines(level: int) -> Array:
	var lines: Array = [display_name()]
	if source != null:
		lines.append("Vastakuollut. Syöminen täyttää nälkää, ja lihan voi ottaa talteen (T).")
		if level >= 3:
			lines.append("Se hupenee ajan myötä.")
		return lines
	if is_equipment():
		var d: Dictionary = DataDB.equipment["items"][item_id]
		lines.append("%s   ·   taso %d" % [str(DataDB.equipment["slot_names"][d["slot"]]), int(d["tier"])] if level >= 2 else str(d["desc"]))
		if level >= 2:
			lines.append(GameState.run.equipment.describe(item_id))
		if level >= 3:
			lines.append(str(d["desc"]))
		return lines
	var it: Dictionary = DataDB.items[item_id]
	if level >= 2:
		lines.append("Ravinto +%d   ·   HP +%d" % [int(it["hunger"]), int(it["heal"])])
	if level >= 3:
		lines.append("Syöminen kestää %.1f s. Talteen (T) lahjaksi." % float(it["eat_time"]))
	return lines
