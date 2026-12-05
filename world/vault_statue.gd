class_name VaultStatue
extends Node3D
## A turnable guardian statue in the vault's antechamber (world/ruin_vault.gd). Each use turns it a quarter clockwise; `turns` = quarter
## turns from facing the way in (-z). When both face the way in, the inner door opens; after that the statues no longer turn.

const inspect_kind := "vault_statue"

var vault: RuinVault
var index := 0
var turns := 0
var model: Node3D
var reach := 2.0
var _busy := false


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("inspectables")
	model = Props.make_scene(RuinVault.KIT % "dwarf_guardian_statue", 2.2, RuinVault.TINT)
	model.rotation.y = _yaw()
	add_child(model)
	Props.add_box_collider(model, 0.7)


func _yaw() -> float:
	return PI - float(turns) * PI * 0.5


func prompt() -> String:
	if vault == null or vault.inner_open() or _busy:
		return ""
	return "[E] Turn: statue"


func interact(_player: Node) -> void:
	if vault == null or vault.inner_open() or _busy:
		return
	_busy = true
	turns = (turns + 1) % 4
	vault.save_statue(index, turns)
	Sfx.play("step_stone", 0.1, 2.0, 0.45)
	var tw := create_tween()
	tw.tween_property(model, "rotation:y", model.rotation.y - PI * 0.5, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		model.rotation.y = _yaw()
		_busy = false
		vault.statue_turned())


func appraise_lines(level: int) -> Array:
	var l: Array = ["Guardian statue"]
	if level >= 2:
		l.append("The base sits in a worn stone ring: it can be turned.")
	if level >= 3:
		l.append("The guardians of the stone kin all keep watch the same way: towards whoever comes in.")
	return l
