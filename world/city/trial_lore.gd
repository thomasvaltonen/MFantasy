class_name TrialLore
extends Node3D
## The Seal of the Third Ruler (world/city/heir_trials.gd), in the Throne Hall: three rune stones before the throne, one cut with a pick,
## one with a hammer, one left smooth. Pressed in the rulers' order (the courtyard carving: pick, hammer, the faceless one) they stay down
## and the seal is the player's; pressed out of order all three grind back up, loudly. Placed out of order on purpose.
## Child of the DwarfCity; `spots` are world positions in the hall, `yaw` turns the glyphs towards the way in.

const ORDER := ["pick", "hammer", "faceless"]
const LAYOUT := ["hammer", "faceless", "pick"]   # what stands at spots[0], [1], [2]
const SINK := 0.16
const NAMES := {"pick": "Rune stone with a pick", "hammer": "Rune stone with a hammer", "faceless": "Smooth rune stone"}

var spots: Array[Vector3] = []
var yaw := 0.0
var _caps := {}       # glyph -> the stone's moving top
var _pressed: Array = []


func _ready() -> void:
	var done := HeirTrials.passed("lore")
	await HeirTrials.physics_ready(self)
	for i in LAYOUT.size():
		var glyph: String = LAYOUT[i]
		var root := Node3D.new()
		spots[i].y = HeirTrials.floor_at(self, spots[i].x, spots[i].z, 2.0, spots[i].y)   # on the hall's paving
		root.position = spots[i]
		root.rotation.y = yaw
		add_child(root)
		HeirTrials.block(root, Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), DwarfMasonry.TRIM)
		var cap := HeirTrials.block(root, Vector3(0, 1.05 - (SINK if done else 0.0), 0), Vector3(0.8, 0.3, 0.8), DwarfMasonry.CARVED, 0.0, false, true)
		_glyph(cap, glyph)
		_caps[glyph] = cap
		var press := RuneStone.new()
		press.trial = self
		press.glyph = glyph
		press.position = Vector3(0, 1.1, 0)
		root.add_child(press)
		var tell := TrialStone.new()
		tell.lines = [NAMES[glyph], _line(glyph), "It moves: pressed, it sinks a hand's width into its base."]
		tell.position = Vector3(0, 1.2, 0)
		root.add_child(tell)


func _line(glyph: String) -> String:
	match glyph:
		"pick":
			return "A pick cut into the top. The first of the rulers held one."
		"hammer":
			return "A hammer cut into the top, worn by many hands."
	return "Left smooth on purpose, like the third ruler's face in the courtyard."


## The mark on a stone's top, raised out of it in darker stone.
func _glyph(cap: MeshInstance3D, glyph: String) -> void:
	var dark := DwarfMasonry.STONE.darkened(0.3)
	var top := 0.17
	match glyph:
		"pick":
			HeirTrials.block(cap, Vector3(0, top, 0.05), Vector3(0.08, 0.04, 0.55), dark, 0.0, false)
			HeirTrials.block(cap, Vector3(0, top, -0.22), Vector3(0.5, 0.04, 0.08), dark, 0.0, false)
		"hammer":
			HeirTrials.block(cap, Vector3(0, top, 0.08), Vector3(0.08, 0.04, 0.5), dark, 0.0, false)
			HeirTrials.block(cap, Vector3(0, top, -0.2), Vector3(0.36, 0.05, 0.18), dark, 0.0, false)
		_:
			var ring := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.28
			cm.bottom_radius = 0.28
			cm.height = 0.02
			ring.mesh = cm
			ring.material_override = CityStone.block_material(DwarfMasonry.TRIM.lightened(0.08), false)
			ring.position = Vector3(0, top - 0.01, 0)
			cap.add_child(ring)


func is_down(glyph: String) -> bool:
	return HeirTrials.passed("lore") or glyph in _pressed


func press(glyph: String) -> void:
	if is_down(glyph):
		return
	var cap: MeshInstance3D = _caps[glyph]
	create_tween().tween_property(cap, "position:y", 1.05 - SINK, 0.3)
	Sfx.play_at("step_stone", cap.global_position, -2.0, 0.05, 0.6)
	_pressed.append(glyph)
	var n := _pressed.size()
	if _pressed[n - 1] != ORDER[n - 1]:
		_reset.call_deferred()
		return
	if n == ORDER.size():
		Sfx.play_at("collapse", spots[1], -10.0, 0.1, 1.4)
		HeirTrials.pass_trial("lore")


func _reset() -> void:
	await get_tree().create_timer(0.45).timeout
	for g in _pressed:
		create_tween().tween_property(_caps[g], "position:y", 1.05, 0.9).set_trans(Tween.TRANS_SINE)
	_pressed.clear()
	var at: Vector3 = spots[1]
	Sfx.play_at("collapse", at, 0.0, 0.1, 0.5)
	Fx.shake.emit(0.15, 0.8)
	HeirTrials.loud(at)
	Events.message.emit("[The stones grind back up, loud enough to carry through the floor. That was not the rulers' order.]", "info")
