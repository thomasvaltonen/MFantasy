class_name OutdoorDiscovery
extends Node3D
## A streamed site with a stable ID whose discovery belongs to the world state.

signal recorded

var reach := 3.0
var _id: String
var _site: Dictionary
var _world: WorldState


func configure(id: String, site: Dictionary, world: WorldState) -> void:
	_id = id
	_site = site
	_world = world
	var prop := make_prop(id, site)
	prop.set_meta("grounded", true)
	add_child(prop)

	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.height = float(site["height"])
	shape.radius = float(prop.get_meta("radius", 0.5))
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	body.add_child(collider)
	add_child(body)
	if is_discovered():
		_kindle()


## A site with a "glow" colour (a lamp) burns once it has been examined.
func _kindle() -> void:
	if not _site.has("glow") or has_node("Glow"):
		return
	var color := Color(str(_site["glow"]))
	var glow := Node3D.new()
	glow.name = "Glow"
	glow.position.y = float(_site["height"]) * 0.82
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.3
	mesh.radial_segments = 8
	mesh.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	var flame := MeshInstance3D.new()
	flame.mesh = mesh
	flame.material_override = m
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.4
	light.omni_range = 9.0
	light.shadow_enabled = false
	light.add_to_group("light_sources")
	glow.add_child(light)
	add_child(glow)


static func make_prop(id: String, site: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var prop := PropKit.make(site["role"], rng, float(site["height"]))
	PropKit.weather(prop, str(site["role"]))
	return prop


func _ready() -> void:
	add_to_group("interactables")


func is_discovered() -> bool:
	return bool(_world.flags.get("outdoor_discoveries", {}).get(_id, false))


func prompt() -> String:
	return "" if is_discovered() else "[E] Examine: %s" % _site["label"]


func interact(_player: Node) -> void:
	if is_discovered():
		return
	if not _world.flags.has("outdoor_discoveries"):
		_world.flags["outdoor_discoveries"] = {}
	_world.flags["outdoor_discoveries"][_id] = true
	if _site.has("story"):   # a deed that tasks count (three lamps, three cairns)
		var key := str(_site["story"])
		Quests.set_story(_world, key, float((_world.flags.get("story", {}) as Dictionary).get(key, 0.0)) + 1.0)
	_kindle()
	Events.message.emit(str(_site["description"]), "info")
	recorded.emit()
