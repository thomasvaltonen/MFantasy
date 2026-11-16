class_name LootChest
extends Node3D
## Harvinainen arkku: E avaa. Antaa syötävää ja vähän kokemusta. Avaus on kertaluontoinen.

var opened := false
var world_id := -1
var region_id := ""


func show_opened() -> void:
	opened = true
	for c in get_children():
		if c is Node3D and not (c is StaticBody3D):
			c.queue_free()
	if Props.exists("ChestOpened"):
		add_child(Props.make("ChestOpened", 1.0))


func _ready() -> void:
	add_to_group("interactables")


func prompt() -> String:
	return "" if opened else "[E] Avaa arkku"


func interact(player: Node) -> void:
	if opened:
		return
	var cfg: Dictionary = DataDB.balance["world"]["props"]["chest"]
	show_opened()
	if world_id >= 0 and GameState.world != null:
		GameState.world.chest_opened(region_id, world_id)
	for spec in cfg["loot"]:
		for i in int(spec.get("count", 1)):
			var off := Vector3(GameState.rng.randf_range(-0.7, 0.7), 0.0, GameState.rng.randf_range(0.5, 1.1)).rotated(Vector3.UP, rotation.y)
			Pickup.spawn_persistent(get_parent(), region_id, str(spec["item"]), global_position + off)
	if GameState.run != null:
		GameState.run.add_xp(float(cfg.get("xp", 0)))
	Sfx.play("chest")
	Events.counter.emit("chests_opened", 1.0)
	Events.message.emit("[Arkku avattiin. +%d XP]" % int(cfg.get("xp", 0)), "info")
	Fx.shake.emit(0.06, 0.15)
