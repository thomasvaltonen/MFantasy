extends GutTest
## Keskeytysväli (7.12.2026): osuma keskeyttää pelaajan (tyrmäys), mutta seuraava keskeytys tulee aikaisintaan `interrupt_gap_s` vapaan ajan jälkeen;
## väliin osuvat iskut tekevät silti vahinkoa, mutta eivät keskeytä eivätkä työnnä.

var tw: TestWorld
var p: Player


func _scene() -> void:
	GameState.world = null
	tw = load("res://testworld/test_world.tscn").instantiate()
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
