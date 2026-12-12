class_name HeirTrials
extends RefCounted
## The Trials of the Heir (area r4, the dwarf city). The dwarves did not leave their city to anyone: they left it to whoever would come back
## and prove to be one of theirs. Three trial halls, each in one of the city's great buildings, each testing one way of being a dwarf:
##   strength - the Workshop: the proving stones (world/city/trial_strength.gd)
##   shadow   - the Sanctuary: through the hall of the sleeping guardians to the name altar unheard (world/city/trial_shadow.gd)
##   lore     - the Throne Hall: the three rulers' rune stones in the order the carvings tell (world/city/trial_lore.gd)
## A passed trial lights its seal (a story mark `trial_<id>` in the world state). With three seals the vault door opens; whoever opens it is
## the heir (story mark `city_heir`): the guardians bow and let the heir pass, as they never let anyone else.
## Every seal also wakes the Delver a little more (actors/enemies/wyrm.gd `level`): the trials are loud, and what lies under the city listens.

const TRIALS := ["strength", "shadow", "lore"]
const NAMES := {"strength": "The Seal of the Hammer", "shadow": "The Seal of the Quiet Step", "lore": "The Seal of the Third Ruler"}
const HEIR := "city_heir"
const SEAL_XP := 50.0
const HEIR_XP := 120.0


static func _story() -> Dictionary:
	var w := GameState.world
	return (w.flags.get("story", {}) as Dictionary) if w != null else {}


static func passed(id: String) -> bool:
	return float(_story().get("trial_" + id, 0.0)) >= 1.0


static func seal_count() -> int:
	var n := 0
	for id in TRIALS:
		if passed(id):
			n += 1
	return n


static func is_heir() -> bool:
	return float(_story().get(HEIR, 0.0)) >= 1.0


## Records a passed trial once, pays for it and tells what it means; false if it had already been passed.
static func pass_trial(id: String) -> bool:
	var w := GameState.world
	if w == null or passed(id):
		return false
	Quests.set_story(w, "trial_" + id, 1.0)
	var run := GameState.run
	if run != null:
		run.add_xp(SEAL_XP, NAMES[id])
		run.add_skill_points(1)
	var left := 3 - seal_count()
	Events.message.emit("[%s is yours. A mark of light runs into the stone under your hand and is gone.]" % NAMES[id], "highlight")
	Events.message.emit("[+1 skill point]", "info")
	var after := "[Two more seals. The vault door waits for three.]" if left == 2 else ("[One more seal.]" if left == 1 else "[Three seals. The vault door will open for you.]")
	Events.message.emit(after, "info")
	Sfx.play("ui_reward", 0.2, -2.0)
	# the floor answers: something under the city turns over
	Fx.shake.emit(0.25, 2.0)
	Sfx.play("wyrm_rumble", 0.5, 2.0, 0.8)
	return true


static func become_heir(tree: SceneTree, at: Vector3) -> bool:
	var w := GameState.world
	if w == null or is_heir() or seal_count() < 3:
		return false
	Quests.set_story(w, HEIR, 1.0)
	if GameState.run != null:
		GameState.run.add_xp(HEIR_XP, "Heir of the city")
	Events.message.emit("[The door knows the three seals. Through the whole city, stone shifts: every guardian turns towards you and goes down on one knee.]", "highlight")
	Events.message.emit("[You are the heir of the dwarf city. Its guardians let you pass.]", "info")
	for o in tree.get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and not e.is_dead and e.guard_mode:
			e.kneel_to(at, 8.0)
	Fx.shake.emit(0.2, 1.6)
	return true


## A trial's stonework: one dressed block of the city's own stone; `solid` gives it a collider.
static func block(parent: Node3D, at: Vector3, size: Vector3, tone: Color, yaw := 0.0, solid := true, carved := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = CityStone.block_material(tone, carved)
	mi.position = at
	mi.rotation.y = yaw
	if not (parent is MeshInstance3D) and at.y - size.y * 0.5 < 0.05:   # only what stands on the floor, not on another block
		mi.set_meta("grounded", true)
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		shape.shape = b
		body.add_child(shape)
		mi.add_child(body)
	return mi


## Top of whatever solid is under (x, z) below `from_y` (the paving of a building, an altar top); `fallback` if nothing.
static func floor_at(node: Node3D, x: float, z: float, from_y := 3.0, fallback := 0.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, from_y - 6.0, z))
	var hit := node.get_world_3d().direct_space_state.intersect_ray(q)
	return float((hit["position"] as Vector3).y) if not hit.is_empty() else fallback


## Waits until the city's colliders can be asked (built this frame, queried two physics frames later).
static func physics_ready(node: Node) -> void:
	var tree := node.get_tree()   # the city may be unloaded while this waits
	await tree.physics_frame
	await tree.physics_frame


## A loud trial noise: the city hears it, and so does whatever is under the city (actors/enemies/wyrm.gd `_heard_noise`).
static func loud(at: Vector3) -> void:
	GameState.note_noise(at)
