class_name CityCache
extends Stash
## A hiding place of the dwarf city (area r4), built into the stonework so that it looks like part of the city, not like a pile set down on
## the floor (user 12.12.2026: hide the stashes better, make the player earn them, make them look natural). Each has its own reason and its
## own way of being earned:
##   loose_block   a stone of a plinth sits a finger proud of its neighbours: seen only by someone who looks closely (close reach)
##   names_hollow  the stone under the list of names carries the mark for those who left: it answers only someone who has read the list
##   drain         a flagstone with an iron ring over a dry drain: heavy and loud, the guardians nearby may hear it
##   imp_plunder   what the cinder imps dragged to their hearth: searched under their noses
## The contents are a small find (stones and always a piece of gear) kept in the area state like any other stash.

const STONE_TONE := Color(0.50, 0.45, 0.385)

var needs := ""        # a discovery that must be known before the place answers (e.g. obj_carving_sanctuary)
var face_yaw := 0.0    # which way the stone faces (out of the wall)
var lore := ""         # one more line, said the first time it is found


## Puts one of the city's hiding places at `at` (world space, on its floor), facing `yaw`; a place already found and emptied is not rebuilt,
## one found but not emptied shows opened. Returns null when nothing is placed.
static func place(parent: Node, region_id: String, style: String, id: String, at: Vector3, yaw: float, needs := "", lore := "") -> CityCache:
	var did := "%s_%s" % [region_id, id]
	var st: Dictionary = GameState.world.region(region_id) if GameState.world != null else {}
	var done: bool = did in (st.get("found", []) as Array)
	if done and ((st.get("finds", {}) as Dictionary).get(did, []) as Array).is_empty():
		return null
	var c := CityCache.new()
	c.name = "CityCache_" + id
	c.style = style
	c.small_find = did
	c.region_id = region_id
	c.face_yaw = yaw
	c.needs = needs
	c.lore = lore
	c.position = at
	c.set_meta("grounded", true)
	parent.add_child(c)
	if done:
		c.show_opened()
	return c


func _ready() -> void:
	sure_gear = true
	gear_tier = 2
	super._ready()
	if style in ["loose_block", "names_hollow"]:
		reach = 1.4   # only someone standing right at the stone notices it


## Built into the stonework: it stays where it was set (a stash on open floor is moved to the nearest flat spot).
func _settle_flat() -> void:
	if style == "imp_plunder":
		super._settle_flat()


func prompt() -> String:
	if needs != "" and (GameState.run == null or not GameState.run.discovered.has(needs)):
		return ""
	return super.prompt()


func _fill_small() -> void:
	super._fill_small()
	if GameState.run != null:
		GameState.run.add_xp(10.0, "Hidden in the city")
	if lore != "":
		Events.message.emit(lore, "info")


func _build(done: bool) -> void:
	if not style in ["loose_block", "names_hollow", "drain", "imp_plunder"]:
		super._build(done)
		return
	for c in _look.get_children():
		_look.remove_child(c)
		c.queue_free()
	var turn := Basis(Vector3.UP, face_yaw)
	match style:
		"loose_block", "names_hollow":
			# one stone of the plinth, a little lighter and standing a finger proud; pulled out it lies on the floor before a dark hollow
			var size := Vector3(0.62, 0.34, 0.34)
			if done:
				_stone(Transform3D(turn * Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.12), turn * Vector3(0.35, 0.17, 0.55)), size, 0.95)
				_box(Transform3D(turn, turn * Vector3(0, 0.3, -0.12)), Vector3(0.56, 0.3, 0.3), Color(0.025, 0.022, 0.02))
			else:
				_stone(Transform3D(turn, turn * Vector3(0, 0.3, -0.13)), size, 1.12)
			if style == "names_hollow" and not done:
				# the small mark cut beside each name of those who left
				_box(Transform3D(turn, turn * Vector3(0.0, 0.34, 0.045)), Vector3(0.07, 0.11, 0.01), Color(0.06, 0.05, 0.045))
		"drain":
			# a square flag with an iron ring, a hand's width lower than the paving round it; lifted, it leans aside off the dark drain
			var flag := Vector3(0.95, 0.16, 0.95)
			if done:
				_box(Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0)), Vector3(0.8, 0.12, 0.8), Color(0.02, 0.018, 0.016))
				_stone(Transform3D(Basis(Vector3.FORWARD, 0.25) * Basis(Vector3.UP, 0.4), Vector3(0.95, 0.04, 0.1)), flag, 1.0)
			else:
				_stone(Transform3D(Basis.IDENTITY, Vector3(0, -0.085, 0)), flag, 0.92)
			_ring(Vector3(0.0, 0.0 if not done else 0.12, 0.25 if not done else 0.1))
		"imp_plunder":
			pass   # the heap itself is the imps' hearth (world/dens/den_fissures.gd); this is only the place to search


## A hand-cut stone of the city's own kind (the same shape and surface as the masonry).
func _stone(xf: Transform3D, size: Vector3, shade: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = CityStone.block(abs(hash(small_find)) % CityStone.VARIANTS)
	var m := CityStone.block_material(STONE_TONE * shade)
	mi.material_override = m
	mi.transform = xf * Transform3D(Basis.from_scale(size), Vector3.ZERO)
	_look.add_child(mi)


func _box(xf: Transform3D, size: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	mi.material_override = m
	mi.transform = xf
	_look.add_child(mi)


func _ring(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.06
	tm.outer_radius = 0.085
	tm.rings = 10
	tm.ring_segments = 5
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.13, 0.11)
	m.metallic = 0.6
	m.roughness = 0.7
	mi.material_override = m
	mi.position = at
	_look.add_child(mi)
