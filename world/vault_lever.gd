class_name VaultLever
extends Node3D
## The torch bracket beside the vault's outer door (world/ruin_vault.gd): pulled down once, it sinks the door slab.

const inspect_kind := "vault_lever"

var vault: RuinVault
var model: Node3D
var reach := 1.9


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")
	if vault != null and vault.outer_open() and model != null:
		model.rotation.x = 0.6


func prompt() -> String:
	if vault == null or vault.outer_open():
		return ""
	return "[E] Pull: torch bracket"


func interact(_player: Node) -> void:
	if vault == null or vault.outer_open():
		return
	if vault.region_id == "r4" and HeirTrials.seal_count() < 3:   # the dwarf city's vault opens only for its heir (world/city/heir_trials.gd)
		Sfx.play("denied", 0.3, -4.0)
		Events.message.emit("[The bracket will not move. Three marks are cut in the stone around it: a hammer, a closed eye, a smooth face. %d of them hold a light.]" % HeirTrials.seal_count(), "info")
		return
	Sfx.play("step_stone", 0.1, 0.0, 0.6)
	if model != null:
		create_tween().tween_property(model, "rotation:x", 0.6, 0.35)
	vault.pull_lever()


func appraise_lines(level: int) -> Array:
	var l: Array = ["Torch bracket"]
	if level >= 2:
		l.append("It holds no torch, and the stone around its base is worn smooth, as if it was pulled more often than lit.")
	if level >= 3:
		l.append("A seam runs from the bracket into the wall towards the doorway.")
	if vault != null and vault.region_id == "r4" and not vault.outer_open():
		l.append("Around it, three marks: a hammer, a closed eye, a smooth face. %d of 3 lit." % HeirTrials.seal_count())
	return l
