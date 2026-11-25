# Open questions and assumptions (night work 26.11.)

Format: question, chosen default, how to change it.

1. **Saving.** The user said in the day session that the game "saves progress all the time" and that only resting should not save separately, but the night brief says "no saving, death starts over (decisions.md 25.11.)". Default chosen: follow the night brief and decisions.md (`GameState.saving_enabled = false`, no saving at all). An implementation of continuous saving (30 s timer, area change, main menu, quit, death deletes the save) was written and reverted; see git history of this session if wanted. Change: set `saving_enabled = true`, remove the two `lepo on tallennus` autosave calls in `Player`, add autosave to `Hud._to_main_menu/_quit_game`, `World._process` (30 s) and after area travel.

2. **Stone Bearer (golem_large) run-past.** Measured headless: guards react to a runner at 2.5 m lateral offset in most runs, but the Stone Bearer's result varies run to run (line of sight flickers on the uneven random flat spots), so it is not in `tests/slow/test_run_past.gd`. Default: same fix applies to the whole Stone Kin family (territory trigger grows with runner speed, instant reaction inside the zone, long lunge with prediction). Playtest: run past a guard at a few metres; adjust `survival.json` `territory.runner_mult` and `lunge.species.*`.
