extends GutTest
## Lepo näkyy ja kuuluu: ruutu pimenee levon aikana ja kirkastuu herätessä; levossa kuuluu ympäristön ääniä (askelia riskin mukaan).

var world: Node


func _enter_world() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	for _i in 4:
		await get_tree().physics_frame
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()


func test_screen_fades_during_rest_and_recovers() -> void:
	await _enter_world()
	var p: Player = world.player
	p.vitals.hp = p.vitals.max_hp * 0.4
	for _i in 30:
		await get_tree().physics_frame
	p._try_rest()
	assert_true(p.resting, "lepo alkoi")
	for _i in 200:
		await get_tree().physics_frame
		await get_tree().process_frame
	var peak := p._rest_fade_a
	assert_gt(peak, float(DataDB.survival["rest"]["fade_alpha"]) * 0.8, "ruutu on pimentynyt levossa")
	p._end_rest(0.7)
	for _i in 200:
		await get_tree().physics_frame
		await get_tree().process_frame
	assert_lt(p._rest_fade_a, 0.05, "ruutu kirkastui herätessä")


func test_ambient_sound_timer_runs_in_rest() -> void:
	await _enter_world()
	var p: Player = world.player
	p._rest_amb_t = 0.01
	p._rest_ambient(0.1, 0.5)
	var next := p._rest_amb_t
	assert_gt(next, 0.0, "seuraava ääni ajastettu")
	assert_lt(next, float(DataDB.survival["rest"]["ambient_max_s"]) + 0.01, "ajastin on rajattu")
