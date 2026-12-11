class_name TrialStrength
extends Node3D
## The Seal of the Hammer (world/city/heir_trials.gd), in the Workshop: three proving stones on their bases, scarred by old blows. Light
## blows only chip them; each takes three heavy blows to split. Every heavy blow is loud: the floor carries it to whatever listens below.
## Split stones stay split (world flags `trial_stone_<i>`). When the third splits, the seal is the player's.
## Child of the DwarfCity; `spots` are world positions on the workshop floor.

const BLOWS := 3
const REACH := 2.7
const XP_STONE := 8.0

var spots: Array[Vector3] = []
var _stones: Array = []    # [{root: Node3D, body: MeshInstance3D, blows: int, at: Vector3}]
var _told := false


static func _flag_key(i: int) -> String:
	return "trial_stone_%d" % i


func _ready() -> void:
	Events.attacked.connect(_on_attacked)
	await HeirTrials.physics_ready(self)
	for i in spots.size():
		var at: Vector3 = spots[i]
		at.y = HeirTrials.floor_at(self, at.x, at.z, 2.0, at.y)   # on the workshop's paving
		var root := Node3D.new()
		root.position = at
		add_child(root)
		var base := HeirTrials.block(root, Vector3(0, 0.2, 0), Vector3(1.6, 0.4, 1.6), DwarfMasonry.TRIM, 0.3 * i)
		base.name = "base"
		var split := _split(i)
		var stone: MeshInstance3D = null
		if not split:
			stone = HeirTrials.block(root, Vector3(0, 1.15, 0), Vector3(1.1, 1.5, 0.95), DwarfMasonry.STONE.darkened(0.08), 0.3 * i + 0.2, true, true)
		else:
			_lay_halves(root, i, false)
		var probe := TrialStone.new()
		probe.trial = self
		probe.index = i
		probe.position = Vector3(0, 1.1, 0)
		root.add_child(probe)
		_stones.append({"root": root, "body": stone, "blows": 0, "at": at})


func _split(i: int) -> bool:
	return GameState.world != null and GameState.world.flags.get(_flag_key(i), false) == true


func stones_left() -> int:
	var n := 0
	for i in _stones.size():
		if not _split(i):
			n += 1
	return n


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _process(_d: float) -> void:
	if _told or HeirTrials.passed("strength"):
		return
	var p := _player()
	if p == null:
		return
	for s in _stones:
		if p.global_position.distance_to(s["at"]) < 4.0:
			_told = true
			Events.message.emit("[Proving stones. Old blows have scarred them, every one of them heavy.]", "info")
			return


## A blow begins: the nearest standing stone in reach takes it, a heavy one counts.
func _on_attacked(heavy: bool) -> void:
	if HeirTrials.passed("strength"):
		return
	var p := _player()
	if p == null:
		return
	var best := -1
	var best_d := REACH
	for i in _stones.size():
		if _split(i):
			continue
		var d := Vector2(p.global_position.x - _stones[i]["at"].x, p.global_position.z - _stones[i]["at"].z).length()
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return
	get_tree().create_timer(0.28).timeout.connect(_land.bind(best, heavy))   # the blow lands a moment after it starts


func _land(i: int, heavy: bool) -> void:
	if not is_inside_tree() or _split(i):
		return
	var s: Dictionary = _stones[i]
	var top: Vector3 = (s["at"] as Vector3) + Vector3.UP * 1.3
	if not heavy:
		Sfx.play_at("hit_stone", top, -8.0, 0.1, 1.3)
		Feel.dust(self, top, 4, 0.8)
		return
	s["blows"] = int(s["blows"]) + 1
	Sfx.play_at("hit_stone", top, 2.0, 0.05, 0.7)
	Feel.dust(self, top, 16, 1.8)
	Fx.shake.emit(0.12, 0.3)
	HeirTrials.loud(s["at"])
	var body: MeshInstance3D = s["body"]
	if int(s["blows"]) < BLOWS:
		if body != null:   # it leans a little further with every blow
			body.rotation.z = 0.05 * int(s["blows"]) * (1.0 if i % 2 == 0 else -1.0)
			body.position.y = 1.15 - 0.04 * int(s["blows"])
		return
	GameState.world.flags[_flag_key(i)] = true
	if body != null:
		body.queue_free()
		s["body"] = null
	_lay_halves(s["root"], i, true)
	Sfx.play_at("collapse", top, 0.0, 0.1, 0.9)
	Feel.dust(self, top, 40, 2.6)
	if GameState.run != null:
		GameState.run.add_xp(XP_STONE, "Proving stone")
	if stones_left() == 0:
		HeirTrials.pass_trial("strength")
	else:
		Events.message.emit("[The proving stone splits. %d still stand.]" % stones_left(), "info")


## The two halves of a split stone, fallen to either side of its base.
func _lay_halves(root: Node3D, i: int, fresh: bool) -> void:
	for side in [-1.0, 1.0]:
		var half := HeirTrials.block(root, Vector3(side * 0.95, 0.3, 0.1 * side), Vector3(0.55, 0.6, 1.3), DwarfMasonry.STONE.darkened(0.08), 0.3 * i + side * 0.4, true, true)
		half.rotation.z = side * 0.25
		if fresh:
			var to := half.position
			half.position = Vector3(side * 0.3, 1.15, 0)
			create_tween().tween_property(half, "position", to, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
