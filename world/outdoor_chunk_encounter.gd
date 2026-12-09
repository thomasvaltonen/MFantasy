class_name OutdoorChunkEncounter
extends Node3D
## An authored encounter stays anchored to its tile and records durable state by ID.

signal recorded

var member: Enemy
var _id: String
var _entry: Dictionary
var _world: WorldState


func configure(id: String, entry: Dictionary, world: WorldState) -> void:
	_id = id
	_entry = entry
	_world = world


func _ready() -> void:
	var saved := _saved()
	if bool(saved.get("defeated", false)):
		return
	member = Enemy.new()
	member.monster_id = _entry["species"]
	member.is_guard = true
	if _entry.has("temper"):
		member.set_meta("temper", str(_entry["temper"]))
	member.defend_radius = float(_entry["defend_radius"])
	member.defend_center = global_position
	member.post = global_position
	member.set_presence("guarding", global_position)
	member.position.y = 0.12
	add_child(member)
	member.hp = clampf(float(saved.get("hp", member.max_hp)), 0.001, member.max_hp)
	Events.enemy_died.connect(_on_enemy_died)


func is_near(world_position: Vector3, radius: float) -> bool:
	if not is_instance_valid(member):
		return false
	var offset := world_position - member.global_position
	return Vector2(offset.x, offset.z).length_squared() <= radius * radius


func _exit_tree() -> void:
	if not is_instance_valid(member) or member.is_dead:
		return
	if not is_equal_approx(member.hp, float(_saved().get("hp", member.max_hp))):
		_record({"hp": member.hp})


func _on_enemy_died(enemy: Node) -> void:
	if enemy == member:
		_record({"defeated": true})


func _saved() -> Dictionary:
	return _world.flags.get("outdoor_encounters", {}).get(_id, {})


func _record(state: Dictionary) -> void:
	if not _world.flags.has("outdoor_encounters"):
		_world.flags["outdoor_encounters"] = {}
	_world.flags["outdoor_encounters"][_id] = state
	recorded.emit()
