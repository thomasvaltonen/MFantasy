extends GutTest
## Keskeytysväli (7.12.2026): osuma keskeyttää pelaajan (tyrmäys), mutta seuraava keskeytys tulee aikaisintaan `interrupt_gap_s` vapaan ajan jälkeen;
## väliin osuvat iskut tekevät silti vahinkoa, mutta eivät keskeytä eivätkä työnnä.

var tw: TestWorld
var p: Player


func _scene() -> void:
	GameState.world = null
	tw = load("res://world/test_world/test_world.tscn").instantiate()
	add_child_autofree(tw)
	for _i in 5:
		await get_tree().physics_frame
	p = tw.player


func test_hits_inside_the_gap_hurt_but_do_not_interrupt_again() -> void:
	await _scene()
	var gap := float(p.cfg["interrupt_gap_s"])
	assert_gte(gap, 1.0, "väli on vähintään sekunti")
	var hp0 := p.vitals.hp
	p.take_hit(5.0, p.global_position + Vector3(0, 0, 2), 6.0, "test")
	assert_eq(p.state, Player.State.STAGGER, "ensimmäinen osuma keskeyttää")
	for _i in 40:
		await get_tree().physics_frame
	assert_ne(p.state, Player.State.STAGGER, "tyrmäys päättyy")
	var hp1 := p.vitals.hp
	p.velocity = Vector3.ZERO
	p.take_hit(5.0, p.global_position + Vector3(0, 0, 2), 6.0, "test")
	assert_lt(p.vitals.hp, hp1, "väliin osuva isku tekee vahinkoa")
	assert_ne(p.state, Player.State.STAGGER, "mutta ei keskeytä")
	assert_eq(p.velocity.length(), 0.0, "eikä työnnä")
	assert_lt(hp1, hp0, "ensimmäinen osuma teki vahinkoa")


func test_the_next_interruption_comes_after_the_gap() -> void:
	await _scene()
	p.take_hit(5.0, p.global_position + Vector3(0, 0, 2), 6.0, "test")
	var wait := (float(p.cfg["stagger_time"]) + float(p.cfg["interrupt_gap_s"]) + 0.15)
	await get_tree().create_timer(wait).timeout
	p.take_hit(5.0, p.global_position + Vector3(0, 0, 2), 6.0, "test")
	assert_eq(p.state, Player.State.STAGGER, "välin jälkeen osuma keskeyttää taas")


func test_a_hit_that_cannot_interrupt_still_hurts() -> void:
	await _scene()
	var hp0 := p.vitals.hp
	p.velocity = Vector3.ZERO
	p.take_hit(5.0, p.global_position + Vector3(0, 0, 2), 6.0, "test", "physical", false)
	assert_lt(p.vitals.hp, hp0, "vahinko menee läpi")
	assert_ne(p.state, Player.State.STAGGER, "heikomman peruslyönti ei keskeytä")
	assert_eq(p.velocity.length(), 0.0, "eikä työnnä")
	p.take_hit(5.0, p.global_position + Vector3(0, 0, 2), 6.0, "test")
	assert_eq(p.state, Player.State.STAGGER, "ja se ei kuluta keskeytysväliä: seuraava tavallinen osuma keskeyttää")


func test_the_threat_rating_is_fixed_for_the_whole_fight() -> void:
	await _scene()
	var e := Enemy.new()
	e.monster_id = "test_enemy"
	e.region_id = "testworld"
	e.roamer_id = "t"
	tw.add_child(e)
	e.global_position = Vector3(-25, 0.1, 5)
	await get_tree().physics_frame
	var before := e.threat_text()
	var xp_before := e.xp_value()
	e.hp = 1.0   # the enemy worn almost to nothing
	p.vitals.hp = 1.0   # and the player nearly dead
	assert_eq(e.threat_text(), before, "etiketti ei muutu vihollisen eikä pelaajan HP:n mukana")
	assert_eq(e.xp_value(), xp_before, "eikä kokemus")
