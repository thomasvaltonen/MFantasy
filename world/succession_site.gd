class_name SuccessionSite
extends Node3D
## The visible side of Succession at one destroyed den: signs and scouts of whoever is claiming it, bodies left as bait,
## and the new den once they settle. Changes that would pop into view wait until the player is not right there.

var region: Region
var nest_id := ""
var _t := 0.0
var _signs: Node3D
var _scouts: Array = []
var _told := ""


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or GameState.world == null or region.player == null:
		return
	_t = 0.5
	tick()


func tick() -> void:
	var n := GameState.world.nest(region.id, nest_id)
	if n.is_empty() or not n.has("succ") or Succession.phase(n) == "settled":
		_clear()
		return
	_take_bait(n)
	var hour := GameState.world.game_hours
	var away := region.player.global_position.distance_to(global_position) >= float(DataDB.ecology["nest"]["spawn_min_player_dist"])
	if away:
		var guard := 0
		while guard < 8:
			guard += 1
			var event := Succession.advance(n, hour)
			if event == "":
				break
			if event == "settle":
				_clear()
				region.build_settled_nest(n)
				return
	var s: Dictionary = n["succ"]
	if str(s["phase"]) != "claim":
		_clear()
		return
	if _signs == null:
		_build_signs(str(s["claim"]))
	_scouts = _scouts.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead)
	if away:
		while _scouts.size() < int(s["scouts"]):
			_scouts.append(_spawn_scout(str(s["claim"]), _scouts.size()))
	var near := region.player.global_position.distance_to(global_position) < float(Succession.cfg()["notice_m"])
	if near and _told != str(s["claim"]):
		_told = str(s["claim"])
		Events.message.emit(str(Succession.cfg()["messages"]["claim"]) % str(DataDB.monsters[_told]["name"]), "info")


## A body lying (not carried) in the ruin is dragged off by its kind, which then comes to stay.
func _take_bait(n: Dictionary) -> void:
	var radius := float(Succession.cfg()["lure_radius"])
	for node in get_tree().get_nodes_in_group("pickups"):
		var pk := node as Pickup
		if pk == null or pk.source == null or not is_instance_valid(pk.source) or pk == region.player._carry:
			continue
		if pk.global_position.distance_to(global_position) > radius or not pk.source.has_meta("dragged"):
			continue
		var species: String = (pk.source as Enemy).monster_id
		if not Succession.lure(n, species, GameState.world.game_hours):
			continue
		AbilityFx.burst(region, pk.global_position + Vector3(0, 0.3, 0), Color(0.35, 0.3, 0.2), 18, 2.0, 0.08)
		Sfx.play_at("dissolve", pk.global_position, 2.0, 0.0)
		Events.message.emit(str(Succession.cfg()["messages"]["lure"]) % str(DataDB.monsters[species]["name"]), "highlight")
		pk.consume()
		_clear()
		return


func _spawn_scout(species: String, index: int) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = region.id
	var ang := 1.3 + index * PI
	var at := global_position + Vector3(cos(ang), 0.0, sin(ang)) * 3.0
	var floor_at: Vector3 = region.floor_near(at.x, at.z, global_position.y + 2.0)
	if floor_at.y == -INF or absf(floor_at.y - global_position.y) > 2.0:
		floor_at = global_position
	e.nest_pos = floor_at
	e.position = floor_at + Vector3(0, 0.15, 0)
	e.set_presence("guarding", floor_at)
	e.set_meta("scout_of", nest_id)
	region.add_child(e)
	return e


## Marks of the newcomer on the rubble: strands, stacked bones or turned soil, by the family's den style.
func _build_signs(species: String) -> void:
	_signs = Node3D.new()
	add_child(_signs)
	var family := str(DataDB.monsters[species].get("family", ""))
	var look: Dictionary = (Succession.cfg()["signs"] as Dictionary).get(family, Succession.cfg()["signs"]["default"])
	var rgb: Array = look["color"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(rgb[0], rgb[1], rgb[2])
	mat.emission_enabled = true
	mat.emission = mat.albedo_color * 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nest_id + species)
	for i in 14:
		var ang := rng.randf() * TAU
		var r := rng.randf_range(1.2, 3.6)
		var at := global_position + Vector3(cos(ang), 0.0, sin(ang)) * r
		var floor_at: Vector3 = region.floor_near(at.x, at.z, global_position.y + 2.0)
		if floor_at.y == -INF or absf(floor_at.y - global_position.y) > 2.0:
			continue
		var piece := MeshInstance3D.new()
		match str(look["shape"]):
			"strand":
				var box := BoxMesh.new()
				box.size = Vector3(0.025, rng.randf_range(0.9, 2.0), 0.025)
				piece.mesh = box
				piece.rotation = Vector3(rng.randf_range(-0.9, 0.9), ang, rng.randf_range(-0.9, 0.9))
				floor_at.y += box.size.y * 0.35
			"bone":
				var rod := CylinderMesh.new()
				rod.top_radius = 0.045
				rod.bottom_radius = 0.065
				rod.height = rng.randf_range(0.5, 1.1)
				rod.radial_segments = 5
				piece.mesh = rod
				piece.rotation = Vector3(rng.randf_range(-0.4, 0.4), ang, rng.randf_range(-0.4, 0.4))
				floor_at.y += rod.height * 0.4
			_:
				var clod := PrismMesh.new()
				clod.size = Vector3(0.45, rng.randf_range(0.18, 0.42), 0.4)
				piece.mesh = clod
				piece.rotation.y = ang
				floor_at.y += clod.size.y * 0.35
		piece.material_override = mat
		_signs.add_child(piece)
		piece.global_position = floor_at


## Signs go; living scouts stay in the world as ordinary creatures.
func _clear() -> void:
	if _signs != null:
		_signs.queue_free()
		_signs = null
