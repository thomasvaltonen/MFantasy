extends GutTest
## The high seat of the dwarf city (world/city/throne_seat.gd): it answers only someone who has read the long relief, the countermand is
## kept with the world and pays once, and the city's guardians stop treating the player as a stranger.


func test_the_seat_countermands_the_order_once() -> void:
	GameState.new_world(5)
	var run := GameState.run
	var world := GameState.world
	var guard := Enemy.new()
	guard.guard_mode = true
	assert_eq(guard.attitude(), "hostile", "the order stands: let nothing through")
	assert_false(ThroneSeat.knows_the_seat(run), "the relief has not been read")
	var seat := ThroneSeat.new()
	assert_eq(seat.prompt(), "[E] Take the high seat")
	run.discovered["obj_carving_throne"] = true
	assert_true(ThroneSeat.knows_the_seat(run))
	var before := [run.progression.level, run.progression.xp]
	assert_true(ThroneSeat.command(run, world), "the first time it is given")
	assert_true(ThroneSeat.commanded())
	var after := [run.progression.level, run.progression.xp]
	assert_ne(after, before, "taking the seat pays")
	assert_false(ThroneSeat.command(run, world), "a second time it is not given again")
	assert_eq([run.progression.level, run.progression.xp], after, "and pays only once")
	assert_eq(guard.attitude(), "allied", "the guardians let the player pass")
	assert_true(guard.is_friendly_to_player())
	assert_eq(seat.prompt(), "", "nothing more to do at the seat")
	seat.free()
	guard.free()
