extends GutTest
## Pelaaja on saalis: nälkäiset lajit metsästävät häntä (haju, ääni, jäljet), kylläinen on passiivinen, reviiriä puolustava ei jahtaa reviirin ulkopuolelle,
## ja pimeys ei tee pelaajasta näkymätöntä (kuulo ja lähihavainto toimivat valosta riippumatta).

var tw: TestWorld
var p: Player


func _scene() -> void:
	GameState.world = null
	tw = load("res://testworld/test_world.tscn").instantiate()
	add_child_autofree(tw)
	for _i in 5:
		await get_tree().physics_frame
	p = tw.player
	p.global_position = Vector3(-25, 0.3, 20)
	GameState.trail = []


func _enemy(species: String, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = "testworld"
	e.roamer_id = "t"
	tw.add_child(e)
	e.global_position = pos
	e.set_presence("home", pos)
	return e


func test_hungry_predator_hunts_the_player_but_a_sated_one_does_not() -> void:
	await _scene()
	var hungry := _enemy("skirmisher", Vector3(-25, 0.1, 2))
	hungry.satiety = 0.1
	var sated := _enemy("skirmisher", Vector3(-40, 0.1, 2))
	sated.satiety = 1.0
	for _i in 90:
		await get_tree().physics_frame
		p.global_position = Vector3(-25, 0.3, 20)
	assert_true(hungry.state in [Enemy.S.HUNT, Enemy.S.CHASE], "nälkäinen saalistaja lähtee metsästämään pelaajaa (tila %d)" % hungry.state)
	assert_eq(hungry.presence_reason, "hunting", "metsästys on läsnäolon syy")
	assert_true(sated.state in [Enemy.S.IDLE, Enemy.S.WANDER], "kylläinen on passiivinen (tila %d)" % sated.state)


func test_only_starving_non_predators_hunt() -> void:
	await _scene()
	var peaceful := _enemy("test_enemy", Vector3(-25, 0.1, 5))
	peaceful.satiety = 0.4
	var starving := _enemy("test_enemy", Vector3(-35, 0.1, 5))
	starving.satiety = 0.05
	for _i in 90:
		await get_tree().physics_frame
		p.global_position = Vector3(-25, 0.3, 20)
		peaceful.satiety = 0.4
	assert_true(starving.state in [Enemy.S.HUNT, Enemy.S.CHASE], "nälkiintynyt ottaa riskin (tila %d)" % starving.state)


func test_fresh_trail_attracts_hunters_but_old_trail_does_not() -> void:
	await _scene()
	var e := _enemy("skirmisher", Vector3(-25, 0.1, 0))
	e._find_player()
	GameState.wind_override = Vector2(1, 0)   # sivutuuli: hajun kantama ei muutu
	p.global_position = Vector3(-25, 0.3, 28)   # kaukana: ei hajua eikä ääntä
	var now := Time.get_ticks_msec() / 1000.0
	GameState.trail = [[Vector3(-25, 0, 8), now - 5.0]]
	assert_not_null(e._scent_target(), "tuore jälki houkuttelee")
	GameState.trail = [[Vector3(-25, 0, 8), now - 500.0]]
	assert_null(e._scent_target(), "vanha jälki ei houkuttele")
	GameState.wind_override = Vector2.ZERO


func test_territorial_defender_does_not_follow_beyond_its_territory_but_a_hunter_does() -> void:
	await _scene()
	var defender := _enemy("test_enemy", Vector3(-25, 0.1, 14))
	defender.set_presence("guarding", Vector3(-25, 0, 40))   # reviirin keskus kaukana pelaajasta
	var hunter := _enemy("test_enemy", Vector3(-30, 0.1, 14))
	hunter.set_presence("hunting", Vector3(-30, 0, 40))
	defender.nest_id = "x"
	defender.nest_pos = Vector3(-25, 0, 40)
	defender._facing = PI
	hunter._facing = PI
	await get_tree().physics_frame
	assert_false(defender._can_notice_player(), "reviiriään puolustava ei huomaa pelaajaa reviirinsä ulkopuolella")
	assert_true(hunter._can_notice_player(), "metsästäjä huomaa")


func test_darkness_does_not_make_the_player_invisible() -> void:
	await _scene()
	var e := _enemy("test_enemy", Vector3(-25, 0.1, 18))
	e.set_presence("hunting", e.global_position)
	e.state = Enemy.S.IDLE
	p.light_level = 0.0
	p.sneaking = true
	var sight := float(e.cfg["sight_range"])
	var floor_frac := float(DataDB.balance["world"]["detection"]["min_sight_frac"])
	assert_gte(floor_frac, 0.3, "näkökantamalla on alaraja pimeässä")
	# vihollinen katsoo pelaajaa kohti, etäisyys alarajan sisällä
	p.global_position = Vector3(-25, 0.3, 18 - sight * floor_frac * 0.9)
	e._facing = 0.0   # katsoo kohti pelaajaa (-z)
	await get_tree().physics_frame
	assert_true(e._can_notice_player(), "hiipivä pelaaja pimeässä huomataan alarajan sisällä")
	# kuulo: juokseva pelaaja huomataan selän takaa pimeässäkin
	p.sneaking = false
	p._noise_override = float(DataDB.survival["hunt"]["eat_noise"])   # syöminen kuuluu
	p._noise_override_t = 5.0
	p.global_position = Vector3(-25, 0.3, 18 - 6.0)
	e._facing = PI   # katsoo poispäin
	await get_tree().physics_frame
	assert_true(e._can_notice_player(), "syömisen ja taistelun ääni kuuluu valosta riippumatta")
