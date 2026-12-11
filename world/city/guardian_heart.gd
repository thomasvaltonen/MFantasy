class_name GuardianHeart
extends Node3D
## The word stone in a sleeping guardian's chest (area r4; the workshop carving: "hands shape a figure, set a word in its chest").
## A guardian of the dwarf city that sleeps can be unmade without a fight: creep up behind it (the guardians only listen ahead of them,
## Region._process), hold E and work the stone out of its back. If it wakes while you work, it is a fight. The guardian falls still for good
## and is remembered as fallen; the first stone taken is kept (equipment `word_stone`), and every stone pays and is counted (`hearts_taken`).
## A child of the guardian (Region._lay_asleep).

const HOLD_S := 2.6
const XP := 20.0
const ITEM := "word_stone"
const BEHIND_DOT := -0.25   # the player must stand in the half behind the guardian, more or less

var reach := 1.9


func _ready() -> void:
	add_to_group("interactables")


func _guardian() -> Enemy:
	return get_parent() as Enemy


## Usable only on a sleeping city guardian, from behind, while sneaking.
func visible_to(player: Node) -> bool:
	var en := _guardian()
	var p := player as Player
	if en == null or p == null or en.is_dead or not en.dormant or not en.guard_mode or HeirTrials.is_heir():
		return false
	return p.sneaking and behind(en, p.global_position)


static func behind(en: Enemy, at: Vector3) -> bool:
	var to := at - en.global_position
	to.y = 0.0
	if to.length() < 0.05:
		return false
	var fwd := Vector3(-sin(en._facing), 0.0, -cos(en._facing))
	return to.normalized().dot(fwd) < BEHIND_DOT


func prompt() -> String:
	return "[Hold E] Take the word stone"


func interact(player: Node) -> void:
	var p := player as Player
	var en := _guardian()
	if en == null or en.is_dead or not en.dormant:
		return
	if p != null and not p.holding_done(self):
		p.start_hold(self, HOLD_S)
		Sfx.play("step_stone", 0.3, -10.0, 0.6)
		return
	take(en)


## The stone comes out: the guardian falls still for good.
static func take(en: Enemy) -> void:
	var run := GameState.run
	Feel.dust(en.get_parent(), en.global_position + Vector3.UP * 0.8, 30, 2.2)
	Sfx.play("hit_stone", 0.1, -2.0, 0.55)
	en.unmake()
	if run == null:
		return
	run.add_counter("hearts_taken", 1.0)
	run.add_xp(XP, "Word stone")
	if not run.discovered.has("first_word_stone"):
		run.discovered["first_word_stone"] = true
		Pickup.spawn_persistent(en.get_parent(), en.region_id, ITEM, en.global_position + Vector3(0.6, 0.0, 0.6))
		Events.message.emit("[The stone comes free, warm, one word cut into it. The guardian does not move again. The others may take you for one of their own while you carry it.]", "highlight")
	else:
		Events.message.emit("[Another word stone. Another guardian that will not wake.]", "info")
