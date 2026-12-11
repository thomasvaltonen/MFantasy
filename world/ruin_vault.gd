class_name RuinVault
extends Node3D
## The stone kin's vault (6.12.2026, decisions.md): the cave's only treasure room, built from the stone kit as one whole with the ruin gate
## and the ruined hall. Origin = the sealed door in the hall's north wall on the vault's floor level; +z runs north into the vault.
## Carved boxes (tools/gen_regions.js): passage z 0..6.6 (x ±1.6), antechamber 5.6..14 (x ±4.2), neck 13.05..17.05 (x ±1.6), vault 16.1..26.5 (x ±4.2).
## Two simple mechanisms, no enemies: (1) the torch bracket beside the outer door sinks the door slab; (2) the two guardian statues in the
## antechamber turn a quarter at a time, and when both face the way in (like every guardian of the stone kin) the inner slab sinks.
## State lives in WorldState.flags (`vault_<region>_*`), so an opened door stays open and a turned statue keeps its facing.

const KIT := "res://assets/props_meshy/%s.glb"
const TINT := Color(0.6, 0.6, 0.62)
const OUTER_DOOR_Z := 0.8
const INNER_DOOR_Z := 14.4
const STATUE_Z := 12.2
const STATUE_X := 2.3
const STATUE_START := [3, 0]   # quarter turns from facing the way in (-z): left statue looks east, right statue looks at the wall
const SLAB_H := 2.5

## [model, height, x, z, yaw, collide]; yaw 0 = the model's front towards +z (into the vault), PI = towards the way in
const PARTS := [
	# the hall-side facade: door frame and two wall pieces set into the hall's north wall, the bracket on the right one
	["dwarf_stone_door_frame", 3.0, 0.0, OUTER_DOOR_Z, PI, false],
	["dwarf_stone_wall", 2.6, -2.75, 0.45, PI, true], ["dwarf_stone_wall", 2.6, 2.75, 0.45, PI, true],
	# antechamber: pillars flank the passage mouth, a collapsed corner, stores by the walls, the inner door set in a wall like the outer one;
	# the statues are mechanisms (below)
	["dwarf_stone_pillar", 4.0, -2.5, 6.3, 0.0, true], ["dwarf_broken_stone_pillar", 2.2, 2.5, 6.3, 0.4, true],
	["dwarf_stone_wall", 2.6, -2.75, INNER_DOOR_Z - 0.95, PI, true], ["dwarf_stone_wall", 2.6, 2.75, INNER_DOOR_Z - 0.95, PI, true],
	["dwarf_fallen_ruins", 0.8, 2.6, 8.0, 1.1, true], ["dwarf_fallen_ruins", 0.6, -3.0, 9.4, 2.6, true],
	["dwarf_stone_urn", 0.9, -3.4, 11.4, 0.3, true], ["dwarf_stone_jar", 0.8, 3.4, 10.4, 0.0, true],
	["dwarf_stone_barrel", 0.9, 3.3, 9.2, 0.6, true],
	["dwarf_stone_door_frame", 3.0, 0.0, INNER_DOOR_Z - 0.6, PI, false],
	# the vault: pillars in the corners, two sarcophagi along the walls, a banner over a plinth behind the chest, between two braziers
	["dwarf_stone_pillar", 4.6, -3.3, 17.4, 0.0, true], ["dwarf_stone_pillar", 4.6, 3.3, 17.4, 0.0, true],
	["dwarf_stone_pillar", 4.6, -3.3, 25.4, 0.0, true], ["dwarf_stone_pillar", 4.6, 3.3, 25.4, 0.0, true],
	["dwarf_stone_wall", 2.4, -3.95, 19.8, PI * 0.5, true], ["dwarf_stone_wall", 2.4, -3.95, 22.6, PI * 0.5, true],
	["dwarf_stone_wall", 2.4, 3.95, 19.8, -PI * 0.5, true], ["dwarf_stone_wall", 2.4, 3.95, 22.6, -PI * 0.5, true],
	["dwarf_stone_sarcophagus", 1.0, -2.8, 21.2, PI * 0.5, true], ["dwarf_stone_sarcophagus", 1.0, 2.8, 21.2, -PI * 0.5, true],
	["dwarf_stone_pedestal", 0.9, 0.0, 25.5, PI, true],
	["dwarf_stone_brazier", 1.4, -1.7, 23.7, 0.0, true], ["dwarf_stone_brazier", 1.4, 1.7, 23.7, 0.0, true],
	["dwarf_stone_pedestal", 1.1, -2.9, 23.7, 0.0, true], ["dwarf_stone_urn", 0.8, -2.9, 19.1, 0.5, true],
	["dwarf_stone_jar", 0.8, 2.9, 23.7, 0.0, true], ["dwarf_stone_bowl", 0.45, 2.9, 19.1, 0.0, false],
	["dwarf_stone_torch_bracket", 0.8, -2.2, 16.4, 0.0, false], ["dwarf_stone_torch_bracket", 0.8, 2.2, 16.4, 0.0, false],
]

var region_id := "r4"
var ground: Callable   # (x, z, hint y) -> floor point in world space

var _outer: Node3D
var _inner: Node3D
var _statues: Array = []


func _flag(k: String) -> Variant:
	if GameState.world == null:
		return null
	return GameState.world.flags.get("vault_%s_%s" % [region_id, k])


func _set_flag(k: String, v: Variant) -> void:
	if GameState.world != null:
		GameState.world.flags["vault_%s_%s" % [region_id, k]] = v


func _ready() -> void:
	add_to_group("treasure_rooms")
	for p in PARTS:
		var part := _piece(str(p[0]), float(p[1]))
		part.position = Vector3(float(p[2]), 0.0, float(p[3]))
		part.rotation.y = float(p[4])
		add_child(part)
		if bool(p[5]):
			Props.add_box_collider(part, 0.7)
	var banner := CityBanner.make(1.8, 2.6, 17)
	banner.position = Vector3(0.0, 3.9, 25.9)
	banner.rotation.y = PI
	banner.set_meta("hanging", true)
	add_child(banner)
	_frame_posts(OUTER_DOOR_Z)
	_frame_posts(INNER_DOOR_Z - 0.6)
	_cobbles(Rect2(-2.9, 6.3, 6.0, 6.9), 7)
	_cobbles(Rect2(-2.9, 17.0, 6.0, 8.2), 11)
	_outer = _slab(OUTER_DOOR_Z + 0.75, _flag("outer") == true)
	_inner = _slab(INNER_DOOR_Z, _flag("inner") == true)
	var bracket := VaultLever.new()
	bracket.vault = self
	bracket.position = Vector3(2.2, 1.45, -0.05)   # on the hall side of the right wall piece
	add_child(bracket)
	var model := _piece("dwarf_stone_torch_bracket", 0.8)
	model.rotation.y = PI
	bracket.add_child(model)
	bracket.model = model
	for i in 2:
		var st := VaultStatue.new()
		st.vault = self
		st.index = i
		var turns: Variant = _flag("statue%d" % i)
		st.turns = int(turns) if turns != null else int(STATUE_START[i])
		st.position = Vector3(-STATUE_X if i == 0 else STATUE_X, 0.0, STATUE_Z)
		add_child(st)
		_statues.append(st)
	if region_id == "r4":   # the deep seal on the pedestal behind the chest (world/city/deep_seal.gd)
		var seal := DeepSeal.new()
		seal.position = Vector3(0.0, 0.9 + 0.45, 25.5)
		add_child(seal)
	var glow := OmniLight3D.new()   # embers in the vault's braziers: the only light (cold everywhere else)
	glow.light_color = Color(1.0, 0.55, 0.25)
	glow.light_energy = 1.3
	glow.omni_range = 8.0
	glow.position = Vector3(0.0, 1.6, 23.2)
	add_child(glow)
	_settle.call_deferred()
	_limit_view.call_deferred()


## The kit pieces are fine-cut (a floor tile alone is tens of thousands of triangles) and the vault is shut away behind its facade: only the
## facade is drawn from across the city, the rooms behind it only from close by (11.12.2026: the vault drew 4,5 M triangles from the gate).
func _limit_view() -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var z := to_local(gi.global_position).z
		gi.visibility_range_end = 70.0 if z < 1.5 else 32.0
		gi.visibility_range_end_margin = 4.0
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


## A kit piece sized and tinted as delivered, drawn from the city's thinned copy of its shape when there is one (the originals are up to
## 40 000 triangles each; the vault floor alone is 83 tiles).
func _piece(id: String, height: float) -> Node3D:
	var part := Props.make_scene(KIT % id, height, TINT)
	var short := id.trim_prefix("dwarf_")
	if not ResourceLoader.exists(DwarfMasonry.LITE % short):
		return part
	for mi in part.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var full := m.mesh
		var mats := []
		for i in full.get_surface_count():
			mats.append(m.get_surface_override_material(i) if m.get_surface_override_material(i) != null else full.surface_get_material(i))
		var lite := DwarfMasonry.lite_mesh(short, str(m.name))
		if lite == null:
			continue
		m.mesh = lite
		for i in lite.get_surface_count():
			m.set_surface_override_material(i, mats[mini(i, mats.size() - 1)])
	return part


## Every piece rests on its own floor point (the carved floor is flat, its edges round into the walls).
func _settle() -> void:
	if not ground.is_valid():
		return
	var base_y := global_position.y + 1.2
	var local := func(x: float, z: float) -> Vector3: return ground.call(x, z, base_y)
	for n in get_children():
		var node := n as Node3D
		if node == null or node is Light3D or node is CollisionObject3D or node is VaultLever or node.has_meta("slab") or node.has_meta("hanging"):
			continue
		var targets: Array = [node]
		if node is VaultStatue:
			targets = [(node as VaultStatue).model]
		for t in targets:
			var flat := (t as Node3D).has_meta("flat")
			if flat and Placement.seat_tile(t, local):
				continue
			if not Placement.settle_node(t, local, 1.2, 0.3 if flat else INF, true):
				(t as Node3D).visible = false   # no floor under it: hidden, not freed (a freshly tinted mesh warns when freed)
				for c in (t as Node3D).get_children():
					if c is CollisionObject3D:
						c.queue_free()


## The door frame's two posts collide (the frame itself has no collider: the opening must stay walkable).
func _frame_posts(z: float) -> void:
	for sx in [-1.0, 1.0]:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.5, 3.0, 0.8)
		cs.shape = bs
		sb.position = Vector3(sx * 1.15, 1.5, z)
		sb.add_child(cs)
		add_child(sb)


func _cobbles(r: Rect2, salt: int) -> void:
	var nx := int(r.size.x / 1.02) + 1
	var nz := int(r.size.y / 1.02) + 1
	for i in nx:
		for j in nz:
			if (i * 3 + j * 5 + salt) % 7 == 6:
				continue   # a few tiles missing: worn, not new
			var tile := _piece("dwarf_cobblestone_floor_tile", 0.07)
			tile.position = Vector3(r.position.x + float(i) * 1.02, 0.0, r.position.y + float(j) * 1.02)
			tile.rotation.y = float((i + j + salt) % 4) * PI * 0.5
			tile.set_meta("flat", true)
			add_child(tile)


## A door slab: a stone wall piece standing in the door frame. Open = sunk into the floor and hidden. The collider is added only once the
## region has baked its navigation (the mesh runs through, so the chest counts as reachable; nothing walks here but the player).
func _slab(z: float, open: bool) -> Node3D:
	var slab := _piece("dwarf_stone_wall", SLAB_H)
	slab.position = Vector3(0.0, 0.0, z)
	slab.set_meta("slab", true)
	add_child(slab)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, SLAB_H, 0.6)
	cs.shape = bs
	cs.position = Vector3(0.0, SLAB_H * 0.5, 0.0)
	sb.add_child(cs)
	slab.set_meta("body", sb)
	if open:
		sb.free()
		slab.visible = false
		slab.position.y = -SLAB_H
		return slab
	var reg := _region()
	if reg != null:   # the vault is built during Region.build, before the navigation bake
		reg.build_finished.connect(func() -> void: if slab.visible: slab.add_child(sb), CONNECT_ONE_SHOT)
	else:
		slab.add_child(sb)
	return slab


func _region() -> Region:
	var n: Node = get_parent()
	while n != null and not (n is Region):
		n = n.get_parent()
	return n as Region


func _sink(slab: Node3D) -> void:
	var sb: Variant = slab.get_meta("body")
	if sb is Node and (sb as Node).is_inside_tree():
		(sb as Node).queue_free()
	Sfx.play_at("collapse", slab.global_position, -6.0, 0.2, 0.55)
	var tw := create_tween()
	tw.tween_property(slab, "position:y", -SLAB_H - 0.1, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: slab.visible = false)


func pull_lever() -> void:
	if _flag("outer") == true:
		return
	_set_flag("outer", true)
	_sink(_outer)
	Events.message.emit("[Stone grinds behind the wall. The slab in the doorway sinks into the floor.]", "info")
	if region_id == "r4":
		HeirTrials.become_heir(get_tree(), global_position)


func statue_turned() -> void:
	if _flag("inner") == true:
		return
	for st in _statues:
		if (st as VaultStatue).turns % 4 != 0:
			return
	_set_flag("inner", true)
	_sink(_inner)
	Events.message.emit("[Both guardians face the way in. Somewhere below, stone gives way.]", "info")


func inner_open() -> bool:
	return _flag("inner") == true


func outer_open() -> bool:
	return _flag("outer") == true


func save_statue(i: int, turns: int) -> void:
	_set_flag("statue%d" % i, turns)


func appraise_lines(level: int) -> Array:
	var l: Array = ["Vault of the stone kin"]
	if level >= 2:
		l.append("Built deeper than the hall and sealed from it: what the stone kin kept here, they meant to keep.")
	if level >= 3:
		l.append("No tracks in the dust past the doorway. Nobody has been inside since it was closed.")
	return l
