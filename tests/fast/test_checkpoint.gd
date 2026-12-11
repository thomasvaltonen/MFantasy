extends GutTest
## Kuolema palauttaa viimeisimpään puolenpäivän tallenteeseen (7.12.2026, käyttäjä); ennen ensimmäistä puoltapäivää kuolema aloittaa alusta.
## Lepo (autosave) ei muuta checkpointia. Ensimmäinen paluu tallenteeseen selitetään kerran.


func after_each() -> void:
	GameState.saving_enabled = true
	GameState._delete_checkpoint()


func test_before_the_checkpoint_death_starts_over() -> void:
	GameState.new_world(11)
	assert_false(GameState.has_checkpoint())
	var old_seed := GameState.world.world_seed
	GameState.run.add_xp(500.0)
	GameState._on_player_died("test")
	GameState.restart_after_death()
	assert_ne(GameState.world.world_seed, old_seed, "uusi maailma")
	assert_eq(GameState.run.progression.level, 1)


func test_death_after_the_checkpoint_returns_to_it() -> void:
	GameState.new_world(12)
	GameState.run.add_xp(300.0)
	GameState.world.current_region = "r6"
	var level := GameState.run.progression.level
	assert_true(GameState.write_checkpoint())
	assert_true(GameState.has_checkpoint())
	var seed_before := GameState.world.world_seed
	# eteneminen checkpointin jälkeen, myös lepo (autosave) ei siirrä checkpointia
	GameState.run.add_xp(5000.0)
	GameState.run.add_counter("kills", 9.0)
	GameState.world.current_region = "r1"
	assert_true(GameState.autosave())
	GameState._on_player_died("test")
	assert_true(GameState.has_checkpoint(), "checkpoint säilyy kuolemassa")
	GameState.restart_after_death()
	assert_eq(GameState.world.world_seed, seed_before, "sama maailma")
	assert_eq(GameState.world.current_region, "r6", "palaa ulos")
	assert_eq(GameState.run.progression.level, level, "hahmo checkpointin tilaan")
	assert_eq(float(GameState.run.counters.get("kills", 0.0)), 0.0, "checkpointin jälkeinen eteneminen menetetään")


func test_the_first_return_to_noon_is_explained_once() -> void:
	GameState.new_world(15)
	assert_true(GameState.write_checkpoint())
	GameState._on_player_died("test")
	GameState.restart_after_death()
	assert_true(GameState.return_notice, "ensimmäinen paluu: ilmoitus")
	GameState._on_player_died("test")
	GameState.restart_after_death()
	assert_false(GameState.return_notice, "seuraava paluu samasta tallenteesta: ei toistoa")


func test_a_new_world_clears_the_checkpoint() -> void:
	GameState.new_world(13)
	assert_true(GameState.write_checkpoint())
	GameState.new_world(14)
	assert_false(GameState.has_checkpoint())


func test_finishing_an_evolution_sets_the_checkpoint() -> void:
	GameState.new_world(16)
	assert_false(GameState.has_checkpoint())
	var pl := Player.new()
	add_child_autofree(pl)
	pl.set_physics_process(false)
	GameState.run.add_xp(400.0)
	var level := GameState.run.progression.level
	pl._end_reveal()
	assert_true(GameState.has_checkpoint(), "the new form is the way back")
	GameState.run.add_xp(5000.0)
	GameState._on_player_died("test")
	GameState.restart_after_death()
	assert_eq(GameState.run.progression.level, level, "death returns to the evolved character")
