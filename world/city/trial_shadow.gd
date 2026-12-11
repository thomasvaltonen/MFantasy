class_name TrialShadow
extends Node3D
## The Seal of the Quiet Step (world/city/heir_trials.gd), in the Sanctuary: the floor between the doors and the name altar is set with
## listening slabs, each a dark flag with a pale ring let into it. A slab rings out when a walking foot comes near it, or when a sneaking foot
## lands on it; the plain stone between the slabs is silent to a sneaking step. Coming in through a door begins the walk; reaching the
## altar unheard and laying a hand on it gives the seal. A ring puts the altar out: the walk begins again from a door.
## Every ring is loud (it carries to the city and to whatever listens below). Child of the DwarfCity; positions are in the city's space.

const WALK_R := 1.35    # a walking (or running) foot this near a slab's middle rings it
const SNEAK_R := 0.5    # a sneaking foot only rings it when it lands on it
const SLAB := 1.0
const DOOR_R := 2.6

var slabs: Array[Vector3] = []
var doors: Array[Vector3] = []
var altar := Vector3.ZERO      ## where a hand is laid on it (its front, at reach from the dais)
var altar_top := Vector3.ZERO  ## the pale mark on its top
var _armed := false
var _ring_cd := 0.0
var _mats: Array = []
var _altar_glow: MeshInstance3D


func _ready() -> void:
	var dark := DwarfMasonry.STONE.darkened(0.25)
	await HeirTrials.physics_ready(self)
	for i in slabs.size():   # each slab is let into the paving, its face just proud of it
		slabs[i].y = HeirTrials.floor_at(self, slabs[i].x, slabs[i].z, 2.0, slabs[i].y)
	altar_top.y = HeirTrials.floor_at(self, altar_top.x, altar_top.z, 4.0, altar_top.y)
	for s in slabs:
		var flag := HeirTrials.block(self, s + Vector3(0, 0.0, 0), Vector3(SLAB, 0.06, SLAB), dark, 0.0, false)
		var ring := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.34
		cm.bottom_radius = 0.34
		cm.height = 0.012
		cm.radial_segments = 20
		ring.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.55, 0.42)
		m.metallic = 0.6
		m.roughness = 0.45
		ring.material_override = m
		ring.position = Vector3(0, 0.03, 0)
		flag.add_child(ring)
		var hole := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.26
		cm2.bottom_radius = 0.26
		cm2.height = 0.014
		hole.mesh = cm2
		hole.material_override = CityStone.block_material(dark, false)
		hole.position = Vector3(0, 0.031, 0)
		flag.add_child(hole)
	# the altar's mark: a pale disc on the altar top that shows whether the walk still counts
	_altar_glow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.35
	disc.bottom_radius = 0.35
	disc.height = 0.02
	_altar_glow.mesh = disc
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.5, 0.48, 0.44)
	gm.emission_enabled = true
	gm.emission = Color(0.75, 0.7, 0.55)
	gm.emission_energy_multiplier = 0.0
	_altar_glow.material_override = gm
	_altar_glow.position = altar_top + Vector3(0, 0.005, 0)
	add_child(_altar_glow)
	var hand := NameAltar.new()
	hand.trial = self
	hand.position = altar
	add_child(hand)
	var tell := TrialStone.new()
	tell.lines = ["Listening slab", "A dark flag with a ring of pale metal let into it. The floor is set with them from the doors to the altar.",
		"The ring sits loose in its stone: a foot would make it sing. The plain flags between them are bedded firm."]
	tell.position = slabs[slabs.size() / 2] + Vector3(0, 0.3, 0) if not slabs.is_empty() else Vector3.ZERO
	add_child(tell)


func armed() -> bool:
	return _armed and not HeirTrials.passed("shadow")


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _process(delta: float) -> void:
	_ring_cd = maxf(0.0, _ring_cd - delta)
	if _altar_glow == null:
		return   # still being laid (_ready waits for the colliders)
	var m := _altar_glow.material_override as StandardMaterial3D
	m.emission_energy_multiplier = move_toward(m.emission_energy_multiplier, 0.9 if armed() else 0.0, delta * 1.5)
	if HeirTrials.passed("shadow"):
		return
	var p := _player()
	if p == null or p.state == Player.State.DEAD:
		return
	var at := p.global_position
	for d in doors:
		if Vector2(at.x - d.x, at.z - d.z).length() < DOOR_R:
			if not _armed:
				_armed = true
				Sfx.play_at("step_stone", altar, -14.0, 0.5, 0.5)
			return
	var moving := Vector2(p.velocity.x, p.velocity.z).length() > 0.4
	if not moving or not p.is_on_floor():
		return
	var r := SNEAK_R if p.sneaking else WALK_R
	for s in slabs:
		if Vector2(at.x - s.x, at.z - s.z).length() < r:
			_ring(s)
			return


func _ring(s: Vector3) -> void:
	if _ring_cd > 0.0:
		return
	_ring_cd = 1.2
	Sfx.play_at("slab_ring", s, 4.0, 0.1, GameState.rng.randf_range(0.9, 1.1))
	HeirTrials.loud(s)
	if _armed:
		_armed = false
		Events.message.emit("[The slab rings through the hall. The mark on the altar goes dark: the walk must begin again from a door.]", "info")


func touch_altar() -> void:
	if HeirTrials.passed("shadow"):
		return
	if not _armed:
		Events.message.emit("[The altar stays cold under your hand. The walk to it must begin at a door, and be heard by nothing.]", "info")
		Sfx.play("denied", 0.3, -6.0)
		return
	HeirTrials.pass_trial("shadow")
