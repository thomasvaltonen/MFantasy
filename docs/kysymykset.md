# Open questions and assumptions (night work 26.11.)

Format: question, chosen default, how to change it.

1. **Saving.** The user said in the day session that the game "saves progress all the time" and that only resting should not save separately, but the night brief says "no saving, death starts over (decisions.md 25.11.)". Default chosen: follow the night brief and decisions.md (`GameState.saving_enabled = false`, no saving at all). An implementation of continuous saving (30 s timer, area change, main menu, quit, death deletes the save) was written and reverted; see git history of this session if wanted. Change: set `saving_enabled = true`, remove the two `lepo on tallennus` autosave calls in `Player`, add autosave to `Hud._to_main_menu/_quit_game`, `World._process` (30 s) and after area travel.
