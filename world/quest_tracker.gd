class_name QuestTracker
extends Node
## Counts the player's deeds for tasks: kills, visited places, and tells once when a task can be handed in.

var world: World
var _t := 0.0
var _told: Dictionary = {}


func _ready() -> void:
	Events.enemy_killed.connect(_on_killed)
	for id in Quests.defs():   # jo valmiita ei ilmoiteta uudelleen latauksen jälkeen
		if Quests.state(GameState.world, GameState.run, id) == Quests.READY:
			_told[id] = true


func _on_killed(e: Node) -> void:
	var foe := e as Enemy
	if foe != null:
		Quests.record_kill(GameState.world, foe.monster_id)


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5 or world == null or world.region == null or world.player == null or GameState.world == null:
		return
	_t = 0.0
	var pos := world.player.global_position
	var places: Dictionary = DataDB.quests.get("places", {})
	for pid in places:
		var p: Dictionary = places[pid]
		if str(p["region"]) != world.region.id:
			continue
		var z := float(p["z"]) if p.has("z") else world.region.forest.path_z(float(p["x"])) + float(p["z_off"])
		if Vector2(pos.x - float(p["x"]), pos.z - z).length() <= float(p["radius"]):
			Quests.record_visit(GameState.world, str(pid))
	for id in Quests.defs():
		if _told.has(id) or not Quests.accepted(GameState.world, id):
			continue
		if Quests.state(GameState.world, GameState.run, id) == Quests.READY:
			_told[id] = true
			Events.message.emit("[%s: done. Tell the %s]" % [str(Quests.defs()[id]["title"]), str(Quests.defs()[id]["giver"])], "highlight")
