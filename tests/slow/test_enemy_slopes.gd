extends GutTest
## Jahtaaja kulkee loivan ylämäen ja matalan askelman yli eikä pyöri paikallaan kuin edessä olisi ylipääsemätön este.
## Oire (pelissä): pienikin ylämäki pysäytti vihollisen. Mahdolliset syyt: (1) reitin pisteeseen ei "saavuta" kun etäisyys lasketaan 3D:nä ja piste on ylempänä,
## (2) CharacterBody3D tulkitsee lattian jyrkän kohdan seinäksi. Testissä on kaksi tilannetta: ilman navigointiverkkoa (puhdas fysiikka) ja leivotulla verkolla (reitin pisteet).

var tw: TestWorld
const ORIGIN := Vector3(0.0, 0.0, 24.0)


func before_each() -> void:
	GameState.world = null
	tw = load("res://world/test_world/test_world.tscn").instantiate()
	add_child_autofree(tw)
	for _i in 5:
		await get_tree().physics_frame


func _static_box(parent: Node3D, center: Vector3, size: Vector3, rot_z_deg := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	parent.add_child(b)
	b.position = center
	b.rotation_degrees = Vector3(0, 0, rot_z_deg)
	return b


## Rakentaa rampin (kulma astetta, nousu ylös +x-suuntaan) ja tasanteen. Palauttaa tasanteen pinnan keskipisteen.
func _build_ramp(root: Node3D, angle_deg: float, run: float) -> Vector3:
	var th := deg_to_rad(angle_deg)
	var len := run / cos(th)
	var rise := len * sin(th)
	# alalattia
	_static_box(root, Vector3(-4.0, -0.5, 0.0), Vector3(16.0, 1.0, 8.0))
	# ramppi: pinta alkaa pisteestä (0, 0) ja nousee kulmassa th
	var c := Vector3(len * 0.5 * cos(th) + 0.5 * sin(th), len * 0.5 * sin(th) - 0.5 * cos(th), 0.0)
	_static_box(root, c, Vector3(len, 1.0, 8.0), angle_deg)
	# tasanne rampin päässä
	_static_box(root, Vector3(run + 4.0, rise - 0.5, 0.0), Vector3(8.0, 1.0, 8.0))
	return Vector3(run + 4.0, rise, 0.0)


func _bake(root: Node3D) -> void:
	var region := NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_slope = 50.0
	nm.agent_max_climb = 0.5
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	root.add_child(region)
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, root)
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	region.navigation_mesh = nm


## Jahtaaja alkaa rampin alapuolelta; pelaaja on tasanteella. Palauttaa [saavutti tasanteen, suurin x, kuinka monta kertaa katse kääntyi yli 120 astetta (pyöriminen)].
func _chase(angle_deg: float, with_nav: bool, run: float = 6.0, start_z: float = 0.0) -> Array:
	var root := Node3D.new()
	root.position = ORIGIN
	tw.add_child(root)
	var top := _build_ramp(root, angle_deg, run)
	if with_nav:
		_bake(root)
	for _i in 6:
		await get_tree().physics_frame
	var p := tw.player
	var goal := ORIGIN + top + Vector3(1.0, 0.3, 0.0)
	p.global_position = goal
	var e := Enemy.new()
	e.monster_id = "test_enemy"
	e.region_id = "testworld"
	tw.add_child(e)
	e.global_position = ORIGIN + Vector3(-5.0, 0.1, start_z)
	e.set_presence("hunting", goal)
	e.hunt_player()
	var max_x := -INF
	var spins := 0
	var last_f := e._facing
	for _i in 720:
		await get_tree().physics_frame
		p.global_position = goal
		p.velocity = Vector3.ZERO
		p.vitals.hp = p.vitals.max_hp
		max_x = maxf(max_x, e.global_position.x - ORIGIN.x)
		if absf(angle_difference(last_f, e._facing)) > 2.0:
			spins += 1
		last_f = e._facing
	var reached := e.global_position.y - ORIGIN.y > top.y - 0.4 and e.global_position.x - ORIGIN.x > run - 0.5
	tw.remove_child(root)   # heti pois: jonossa vapautettu verkko ja seuraavan kulman verkko olisivat hetken päällekkäin (reunojen yhdistämisvirhe)
	root.free()
	tw.remove_child(e)
	e.free()
	for _i in 3:
		await get_tree().physics_frame
	return [reached, max_x, spins]


func test_chaser_climbs_gentle_slope_physics_only() -> void:
	for a in [8.0, 15.0, 25.0]:
		var r: Array = await _chase(a, false)
		assert_true(r[0], "ilman verkkoa: %.0f° ylämäki ylitetään (suurin x %.1f)" % [a, r[1]])


func test_chaser_climbs_gentle_slope_on_baked_mesh() -> void:
	for a in [8.0, 15.0, 25.0]:
		var r: Array = await _chase(a, true)
		assert_true(r[0], "verkolla: %.0f° ylämäki ylitetään (suurin x %.1f)" % [a, r[1]])
		assert_lt(int(r[2]), 6, "verkolla: ei pyöri paikallaan (%.0f°, katseen käännöksiä %d)" % [a, r[2]])


func test_chaser_starting_at_the_mesh_edge_does_not_spin_in_place() -> void:
	# Verkon reunalla (alle 0,5 m reunasta, eroosion ulkopuolella) reitin ensimmäinen piste on lähtöpisteen projektio, 0,3-0,5 m sivussa tai takana: sen valinta vuoroin eteen ja taakse
	# sai olennon pyörimään paikallaan sekä jahdissa että vaelluksessa (yhteinen _move_to).
	for a in [0.0, 12.0]:
		var r: Array = await _chase(a, true, 6.0, 3.8)
		assert_true(r[0], "verkon reunalta lähtevä pääsee perille (%.0f°, suurin x %.1f)" % [a, r[1]])
		assert_lt(int(r[2]), 6, "ei pyöri paikallaan (%.0f°, katseen käännöksiä %d)" % [a, r[2]])


func test_navigation_holds_the_corner_until_it_is_reached() -> void:
	var e := Enemy.new()
	e.monster_id = "test_enemy"
	tw.add_child(e)
	e.global_position = ORIGIN
	var path := PackedVector3Array([ORIGIN, ORIGIN + Vector3(0.5, 0, 0), ORIGIN + Vector3(0.5, 0, 4)])
	assert_eq(e._follow_path(path), Vector3(0.5, 0, 0))


func test_death_investigator_can_flee_from_a_close_hit() -> void:
	var root := Node3D.new()
	root.position = ORIGIN
	tw.add_child(root)
	_static_box(root, Vector3(0, -0.5, 0), Vector3(32, 1, 32))
	_bake(root)
	for _i in 6:
		await get_tree().physics_frame
	var investigator := Enemy.new()
	investigator.monster_id = "marsh_rat"
	tw.add_child(investigator)
	investigator.global_position = ORIGIN + Vector3(0, 0.1, 0)
	var fallen := Enemy.new()
	fallen.monster_id = investigator.monster_id
	tw.add_child(fallen)
	fallen.global_position = ORIGIN + Vector3(0, 0.1, 4)
	assert_true(investigator.on_event("death", fallen.global_position, fallen, ""))
	assert_eq(investigator.state, Enemy.S.SEARCH)
	var player := tw.player
	player.global_position = investigator.global_position + Vector3.RIGHT
	investigator._player = player
	investigator.hp = investigator.max_hp * float(investigator.cfg["flee_hp_frac"]) + 0.5
	investigator.take_hit(1.0, player.global_position, 0.0, false, false, false, player)
	assert_eq(investigator.state, Enemy.S.FLEE)
	var map := investigator.nav.get_navigation_map()
	assert_gt(NavigationServer3D.map_get_iteration_id(map), 0)
	assert_false(NavigationServer3D.map_get_regions(map).is_empty())
	assert_ne(investigator._pick_flee_goal(), Vector3.INF)
