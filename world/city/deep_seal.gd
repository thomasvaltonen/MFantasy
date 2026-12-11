class_name DeepSeal
extends Node3D
## The deep seal in the dwarf city's vault (world/ruin_vault.gd, r4): a stone wheel on the pedestal behind the chest. Only the heir can turn it
## (world/city/heir_trials.gd). Turned, it closes the halls under the city: the Delver (actors/enemies/wyrm.gd) goes down and never comes up
## again (story mark `delver_sealed`). The other way to end it is to kill it.

const inspect_kind := "deep_seal"
const STORY := "delver_sealed"
const XP := 150.0

var reach := 2.0
var _wheel: MeshInstance3D


static func sealed() -> bool:
	var w := GameState.world
	return w != null and float((w.flags.get("story", {}) as Dictionary).get(STORY, 0.0)) >= 1.0


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")
	_wheel = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.42
	cm.height = 0.14
	cm.radial_segments = 10
	_wheel.mesh = cm
	_wheel.material_override = CityStone.block_material(DwarfMasonry.CARVED, true)
	_wheel.rotation.x = PI * 0.5   # stood on edge, facing the way in
	add_child(_wheel)
	if sealed():
		_wheel.rotation.z = PI * 0.5


func prompt() -> String:
	if sealed() or Wyrm.slain():
		return ""
	return "[E] Turn the deep seal" if HeirTrials.is_heir() else ""


func interact(_player: Node) -> void:
	if sealed() or Wyrm.slain() or not HeirTrials.is_heir() or GameState.world == null:
		return
	Quests.set_story(GameState.world, STORY, 1.0)
	create_tween().tween_property(_wheel, "rotation:z", PI * 0.5, 2.0).set_trans(Tween.TRANS_SINE)
	Sfx.play_at("collapse", global_position, -4.0, 0.2, 0.45)
	Sfx.play("wyrm_rumble", 0.5, 4.0, 0.6)
	Fx.shake.emit(0.35, 3.0)
	if GameState.run != null:
		GameState.run.add_xp(XP, "The deep seal")
	Events.message.emit("[Far below, stone slides over stone, hall after hall. The deep under the city is closed. What swims there will not come up again.]", "highlight")
	for o in get_tree().get_nodes_in_group("delver"):
		(o as Wyrm).seal_away()


func appraise_lines(level: int) -> Array:
	var l: Array = ["The deep seal"]
	if level >= 2:
		l.append("A stone wheel on its edge, cut with the long relief's creature curled round its rim.")
	if level >= 3:
		l.append("It turns for the heir: the halls under the city close behind it, the way the diggers closed them when they fled.")
	return l
