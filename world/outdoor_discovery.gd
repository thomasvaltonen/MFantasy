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


static func make_prop(id: String, site: Dictionary) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	return PropKit.make(site["role"], rng, float(site["height"]))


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
	Events.message.emit(str(_site["description"]), "info")
	recorded.emit()
