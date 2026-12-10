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
			if bool(Quests.defs()[id].get("auto", false)):   # nobody to report to: the reward comes where the deed is done
				Quests.claim(GameState.world, GameState.run, id)
				continue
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
		var at := Vector2(float(p.get("x", 0.0)), float(p.get("z", 0.0)))
		if p.has("room"):   # metsän huone nimellä
			if world.region.forest == null:
				continue
			var rw: Variant = world.region.forest.room_world(str(p["room"]))
			if rw == null:
				continue
			at = Vector2((rw as Vector3).x, (rw as Vector3).z)
		elif p.has("z_off"):   # metsätien kohta: kaistan omat koordinaatit (x tien suunnassa, poikkeama tiestä)
			if world.region.forest == null:
				continue
			var w := world.region.forest.road_world(float(p["x"]), float(p["z_off"]))
			at = Vector2(w.x, w.z)
		if p.has("y") and absf(pos.y - float(p["y"])) > 3.0:   # a place on one floor of a tower
			continue
		if Vector2(pos.x, pos.z).distance_to(at) <= float(p["radius"]):
			Quests.record_visit(GameState.world, str(pid))
	for id in Quests.defs():
		if _told.has(id) or not Quests.accepted(GameState.world, id):
			continue
		if Quests.state(GameState.world, GameState.run, id) == Quests.READY:
			_told[id] = true
			Events.message.emit("[%s: done. Tell the %s]" % [str(Quests.defs()[id]["title"]), str(Quests.defs()[id]["giver"])], "highlight")
