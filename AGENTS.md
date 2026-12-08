# AGENTS.md – instructions for Kilo Code (and other coding agents)

Godot 4.7.2 (standard, not .NET), GDScript, 3D action-RPG about a weak goblin that evolves. Single-player, not in production, non-commercial.
The full project rules are in Finnish in `CLAUDE.md` (architecture, current state, open tasks), `data/CLAUDE.md` (content rules), `docs/core/systems.md` (systems), `docs/core/decisions.md` (decision log). **Read `CLAUDE.md` first**, and `data/CLAUDE.md` before touching `data/`. This file is the short version of the rules that matter most.

## 1. The user and the spoiler rule (most important)
- The user is the player and live tester, not the content designer. They do **not** want to know the game's content in advance.
- **Never write any creature, skill, item, faction, area, character, plot or secret name, description or location in chat replies, reports, commit messages, README or `TEHTAVAT.md`.** Use system-level wording and counts ("6 areas", "3 spawn points moved", "one small creature is larger").
- All content goes into data files in `data/`. The `.md` docs for agents (`CLAUDE.md`, `docs/`) may contain content names; the user does not read them.
- Ask content questions without revealing anything ("did the start feel too slow?").
- The user's task list is `TEHTAVAT.md` (read at session start and after each work phase; do not rewrite the user's text; completed items go under "Tehty" with a one-line system-level summary).

## 2. How to work
- One thing at a time. Do what was asked; do not propose side paths instead of doing the request.
- The game must stay playable after each step. You cannot see the game window: only debug screenshot tools. Say plainly what you could not verify (feel, animation, lighting, fun).
- **Run tests as rarely as possible.** Use a compile check (`--import`) and at most one fast test; the full suite only before an export and only if asked. When the user says "export", it means `--import` + `--export-release` immediately, no tests, and say in the report that nothing was tested. If you run the full suite, run it from a committed snapshot, not a dirty working tree (see `CLAUDE.md`).
- Commit small and often, **only your own files** (never `git add -A`; Godot generates `.uid` and `.import` files, commit those only for files that belong to your change). Do not push unless asked. Commit messages must be spoiler-free.
- Never kill processes broadly (`taskkill /IM`, `pkill`). Record the PID and kill only that one. Never kill a running `build/Gorbave.exe` (the user may be playing); the export fails while it runs, so ask them to close it.
- System changes also update `CLAUDE.md` sections "Nykytila" and "Avoimet tehtävät" in the same commit, and `docs/core/decisions.md` when a plan changes. Read the decision log before reviving a removed feature.
- The user's feel feedback beats the plan; architecture beats feedback.
- Scratch files go to the temp/scratchpad folder, not the repo. Do not leave debug output in `debug/` unless it is a reusable tool.

## 3. Commands (Windows)
Run from the project root. In Git Bash use absolute paths, e.g. `cmd //c "C:\Users\thoma\Projects\MFantasy\tools\godot.cmd --headless --path C:\Users\thoma\Projects\MFantasy --import"`.
```
tools\godot.cmd --headless --path . --import                       # import + compile check
node tools/run_tests.js fast [file.gd]                             # fast tests (rarely)
node tools/gen_regions.js                                          # areas -> data/regions.json
tools\godot.cmd --headless --path . -s tools/bake_sites.gd         # always after gen_regions.js
node tools/encounter_census.js r1 1 4 [open|sneak]                 # encounter census (slow)
tools\godot.cmd --path . --export-release "Windows" build/gorbave.exe   # export (also updates the desktop shortcut target; Windows is case-insensitive)
```
Debug tools live in `debug/*.tscn` (windowed run for screenshots), e.g. `debug/enemy_map.tscn -- r2 res://debug/maps/r2_game_map.png` draws an area map with its creatures.

## 4. Data and content rules (details in `data/CLAUDE.md`)
- Everything content-related is data (`data/*.json`); no species/skill/item/area names in code.
- Area shapes and placement: edit `data/spaces.json`, then run `gen_regions.js` and `bake_sites.gd`. **Never hand-edit `data/regions.json`** (it is overwritten).
- Working-copy JSON/GDScript files use CRLF; when patching with scripts, preserve line endings (read/write with `newline=''`) and verify with `json.loads` afterwards.
- Creature territories: every wanderer lives near its faction's home; lone creatures living between territories use `"between": true` (see `data/CLAUDE.md`).
- New things are made in the starting area first; other areas only after the user approves.
- New assets: log in `assets/CREDITS.md`; unused assets move to `assets/_unused/` with a note in `KARTOITUS.md`. Models from AI tools are rigged with the scripts in `tools/` (`rig_beast.py`, `rig_lizard.py`, `autorig.json` + `bake_autorig.gd`); procedural gaits live in `actors/enemies/*_gait.gd` and are switched on per model in `data/models.json`.
- Model texture variants: an existing `.glb` scene can be reused with a different albedo texture by adding a new `data/models.json` entry that references the same `scene` but a custom `texture` path; the model's `scale` multiplies both visual size and the enemy collision capsule in `data/monsters.json`.
- The `spider_proc` flag in `data/models.json` enables procedural gait animation via `actors/enemies/spider_gait.gd`; such models require a `Skeleton3D` node.

## 5. UI rules
Every text the player reads needs its own backing: windows use the theme panel (`ui/theme_noir.tres`), short notices use the translucent `BandLabel`. No UI text without a backing.

## 6. Gameplay principles to keep
- Encounters are judged as a whole (group, nest, alarms), not by one-on-one stats. A level 15 weak goblin should handle lone creatures and weak pairs in the open; sneaking (pick-off one at a time) makes one step bigger things possible. Tier 1 beating a whole nest in the open is too early.
- No attack-slot / turn system for groups for now.
- No followers (members following the player) unless the user asks.
- Sneak ambush deals only the sneak multiplier (no guaranteed crit).
- Dead bodies lie on the floor, are dragged (not carried) and are set down on the floor.

## 7. Reporting format
First line: agent name, commits made, whether the full suite was run, whether `build/Gorbave.exe` was exported and when. Then a short system-level summary, what was tested and why, what could not be verified, and what is waiting for the user's confirmation.

## Handoff document

`HANDOFF.md` in the project root contains the current work state, remaining test failures, next steps, key files, commands, and rules for the next agent to continue where this session left off. Read it first at session start.

## 8. Kilo execution rules
- Prioritize execution over deliberation: implement the requested change rather than endlessly discussing approaches. Once enough information exists to choose a reasonable implementation, commit to it and proceed. Prefer a simple, working solution over a sophisticated one.
- Do not repeat observations, concerns, or proposed solutions in different wording. Avoid "Actually, let me reconsider" or similar unless genuinely new information justifies reconsideration. Do not narrate every intermediate thought; communicate only important findings, decisions, blockers, and results.
- Investigate through tools, not speculation. Inspect relevant files when uncertain; do not claim something is difficult or impossible before investigating practical alternatives.
- Follow through on the requested task: break it into concrete steps, complete all feasible parts, and try a reasonable alternative before giving up. Stop only when blocked by a genuine technical limitation or missing essential information.
- Make reasonable autonomous decisions within the existing project architecture. Do not ask for confirmation for minor implementation details. Preserve existing systems and conventions unless changing them is necessary.
- Verify your work: after implementation, inspect changes and run relevant tests when possible. Do not claim something works unless verified; clearly distinguish completed changes from incomplete or unverified ones.
- Final response: concise summary containing (1) what changed, (2) which files modified, (3) what was tested, (4) any remaining limitations. Do not provide a long explanation of approaches considered but not implemented.

## 9. Codex workflow and usage

- Take ownership of one requested outcome at a time. Read CLAUDE.md, HANDOFF.md, and TEHTAVAT.md at session start. Use the linked sections relevant to the task and reuse what you already learned in the thread. Read TEHTAVAT.md again after each work phase.
- Start with the smallest check that can change your decision. Reproduce a reported bug on its recorded seed when practical. For encounter changes, check the specific approach, escape, or edge fight first. Broaden to a census only when the question requires it and the layout is stable. Follow the project test limits above. An export request means import and release export immediately, with no tests.
- Batch independent reads and checks. Filter search results, diffs, and logs locally before returning them. Keep full logs and temporary probes in scratch and bring back only the relevant measurements, exit status, or error lines. Avoid rereading evidence that is already in context.
- Let long local commands finish and return a compact summary. Capture the exit code and diagnostic tail in the same command. If the command yields a session ID, wait at meaningful intervals and check again when the result can change the next decision. Keep unrelated work moving where useful. Avoid duplicate runs and frequent polling.
- Preserve existing worktree and index changes. Inspect the target paths before editing, commit only your own changes, and use an isolated index when files contain inherited edits. Pause only for a real blocker or a decision requiring user input. Record unresolved items in the project notes and continue independent work.
- At a completed work phase or before moving to a fresh thread, leave a compact handoff with the current commit, remaining issue, verification, and next command. Keep routine progress messages short and report only material changes. Prefer a fresh thread for an independent phase when a compact handoff can carry the needed context.
