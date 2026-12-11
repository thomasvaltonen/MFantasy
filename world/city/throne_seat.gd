class_name ThroneSeat
extends Node3D
## The high seat at the end of the dwarf city's Throne Hall (area r4, world/city/dwarf_city.gd).
## The city's guardians were left with one order, "let nothing through", and no word to end it was ever cut (the workshop carving). The long
## relief on the hall wall shows what the seat was for: the one on the high seat points at the stone, and the figures rise from it.
## Taking the seat once that relief has been read countermands the order for the player: every guardian of the city turns to the seat and
## kneels, and from then on lets the player pass. The order itself still stands, so they go on driving out everything else (the cinder imps
## included). The countermand is a story mark in the world state (`city_command`) and is kept with the world.

const inspect_kind := "throne_seat"
const STORY := "city_command"
const XP := 60.0
const KNEEL_S := 6.0          # how long the awake guardians kneel before they go back to their rounds
const ANSWER_SPEED := 30.0    # metres a second: the answer runs out through the city from the seat

var reach := 3.0


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")


static func commanded() -> bool:
	var w := GameState.world
	return w != null and float((w.flags.get("story", {}) as Dictionary).get(STORY, 0.0)) >= 1.0


## The relief that tells what the seat is for must have been read.
static func knows_the_seat(run: RunState) -> bool:
	return run != null and run.discovered.has("obj_carving_throne")


## Records the countermand and pays for it once; false if it had already been given.
static func command(run: RunState, world: WorldState) -> bool:
	if world == null or commanded():
		return false
	Quests.set_story(world, STORY, 1.0)
	if run != null:
		run.add_xp(XP, "The high seat")
	return true


func prompt() -> String:
	return "" if commanded() else "[E] Take the high seat"


func interact(_player: Node) -> void:
	if commanded():
		return
	if not knows_the_seat(GameState.run):
		Sfx.play("step_stone", 0.1, -4.0, 0.7)
		Events.message.emit("[Cold stone, worn smooth by someone who sat here long. Nothing answers. The long relief on this hall's wall may show what the seat was for.]", "info")
		return
	if command(GameState.run, GameState.world):
		_answer()


## The guardians answer: the nearest first, the answer running out through the city; the sleeping ones stay kneeling, the awake ones
## let go of whatever they were after, turn to the seat and kneel for a while.
func _answer() -> void:
	var seat := global_position
	Fx.shake.emit(0.3, 1.4)
	Sfx.play("voice_grind", 0.0, 2.0, 0.55)
	Events.message.emit("[You climb onto the high seat and point at the stone, as the relief shows.]", "info")
	for o in get_tree().get_nodes_in_group("enemies"):
		var en := o as Enemy
		if en == null or en.is_dead or not en.guard_mode:
			continue
		var d := en.global_position.distance_to(seat)
		get_tree().create_timer(clampf(d / ANSWER_SPEED, 0.3, 4.0)).timeout.connect(func() -> void:
			if not is_instance_valid(en) or en.is_dead:
				return
			if not en.dormant:
				en.kneel_to(seat, KNEEL_S)
			Feel.dust(en.get_parent(), en.global_position, 14, 1.6)
			if d < 30.0:
				Sfx.play("voice_grind", 0.15, -4.0 - d * 0.2, 0.7))
	get_tree().create_timer(1.8).timeout.connect(func() -> void:
		Events.message.emit("[Stone grinds on stone, near and then everywhere. Every guardian in the city turns toward the seat and kneels.]", "info"))
	get_tree().create_timer(4.5).timeout.connect(func() -> void:
		Events.message.emit("[The order still stands: let nothing through. But you are no longer the stranger it names.]", "info"))


func appraise_lines(level: int) -> Array:
	var l: Array = ["The high seat", "A seat cut from one block, at the end of the hall, facing the way in."]
	if commanded():
		l.append("The guardians knelt to it once. They still let you pass.")
	elif level >= 2:
		l.append("The right armrest is worn most at its tip, as if a hand rested there pointing, again and again.")
	return l
