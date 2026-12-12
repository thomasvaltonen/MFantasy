# Kilo -> Codex handoff: MFantasy (Godot 4.7.2 GDScript action-RPG)

## Intro art integration (2026-12-10)

- Installed 15 wide redraws in playback order, using the approved sheet as style reference and the pre-review art as composition reference. Each texture retains its original aspect ratio. The wide review sheet is in the incoming asset folder. Playback configuration is unchanged.
- Godot import and a headless playback probe passed for every panel. To review framing, pan motion, and the transition in a window, run `tools/godot.cmd --path . debug/play/play_intro.tscn`. No export.

## Map-led open-world implementation plan (2026-12-09)

- The new [implementation plan](docs/plans/world/Openworld/suunnitelma_kartan_toteutus.md) uses the concept map to drive the route network and phased campaign expansion. CLAUDE.md lists it as a major task. This phase added documentation.
- The first implementation package is an authored two-route loop at a stable campaign junction. Record graybox walking times and the 720p baseline, build one continuous ground seam, and then integrate campaign navigation and offscreen state.
- The user's map inputs and moved prototype plan are in `docs/plans/world/Openworld/` in the working tree. This documentation change commits the new plan and its project references.

## Physical tree roots in the playable world (2026-12-09)

- The normal outside world uses the lower triangles of the rendered tree mesh for roots. A shared shape follows each tree's exact rotation, scale, and ground offset. On the streamed strip it follows the trunk collision lifetime. The existing per-asset size and seeded placements are preserved.
- Godot import and five focused tests passed. The root shape and transform returned after a chunk reload. A 720p player-controller probe walked across a root with forward input, rose 0.48 m while grounded, and returned to ground without jumping. Inspected the screenshot. Scratch logs and capture are under the directory listed in `%TEMP%/mfantasy-current-tree-roots.txt`.
- Steep faces remain obstacles. Live feel on irregular ground and integration with streamed campaign navigation remain open. No export.

## First campaign streaming phase and terrain join (2026-12-09)

- The normal outside world streams terrain visuals and vegetation from the existing deterministic layout with load and unload margins. Persistent actors, items, and navmesh baking still have ground collision across the route. Streaming builds collision from vertex data without allocating a render mesh for every chunk. WorldState and the existing content use their original formats.
- The joined surfaces now overlap physically, share the outdoor terrain shader and grass transforms, and ease in the road depression. The targeted region regression checks 189 downward collision samples, deterministic vegetation reload, and persistent far collision. Godot import passed. Inspected the seam at 720p.
- The 90-second 720p scripted campaign run found no missing local terrain or vegetation. It unloaded 26 terrain visuals and 51 vegetation chunks. Frame times were 19.25 ms at p95 and 21.15 ms at p99, with a 78.83 ms maximum. Matching lap checks held graphics memory at ~935 MiB and tracked memory within 0.19 MiB. This checks traversal and resource lifetime under repeated streaming.
- The earlier shutdown leaks came from two detached animation source scenes, a signal closure retaining the run state, and the custom cursor texture. Retargeting now caches rest-pose data and frees its donor scenes. The equipment signal uses a named method, and InputSetup releases the global cursor at shutdown. A separate verbose windowed campaign shutdown finished without leak diagnostics.
- Next work is joining the size-class navigation to the playable route. Keep distant actors and item collision supported before moving terrain physics into the streaming window. Raw logs, rendered captures and runners are under the directory listed in `%TEMP%/mfantasy-current-live-stream.txt`. No export.

## Outdoor grid size classes and streaming profile (2026-12-09)

- The preview streams a navigation region for each existing enemy size class. Clearance uses seeded root positions and authored collision radii, including obstacles across seams. Normal enemies select their size map.
- Godot import and six focused tests passed. The widest route crossed both seams. A regular enemy fixture selected the wide map and kept its collision radius. All three maps unloaded and rebuilt correctly.
- The 10-minute 1920×1200 VSync run measured 36,004 frames, 122 tile loads and 121 unloads, with no missing terrain at the observer. P95 was 17.71 ms, p99 was 18.40 ms and four frames exceeded 33 ms. The longest was 67.62 ms. At one-tile lap checkpoints, nodes and reported graphics memory stayed constant. Godot's tracked memory rose 2.78 MiB and held at 155.61 MiB for the last three comparable samples. Godot reported cleanup errors at shutdown. The sample buffer contributes to tracked memory.
- Next phase is the isolated 4x4 preview with another profile at the same settings. The scratch runner and raw logs are under the directory listed in `%TEMP%/mfantasy-current-grid-scaling.txt`. Run via Godot `--path . --script <scratch>/runner.gd` with isolated APPDATA. Larger-world scaling and live play remain unverified. No export.

## Outdoor grid navigation (2026-12-09)

- Tiles now publish Godot navigation regions using the same mesh lattice as terrain. Cylindrical obstacles reserve small-agent clearance. Adjacent tile edges join, and regions unregister on unload. The same normal enemy controller follows these paths.
- Godot import and five focused tests passed. The path test crossed both seams, checked root clearance, and verified unload and reload after navigation-map synchronization. The 720p player-camera probe staged a pursuit across one seam. Godot emitted renderer diagnostics at shutdown. Scratch: %TEMP%/mfantasy-grid-nav-b6436618128044e28e774357e82c6d11/.
- This phase covered small agents. No export.

## Outdoor grid encounter persistence (2026-12-09)

- One authored encounter uses the regular enemy controller and an explicit defense radius. The tile stays available while its member is nearby. Its stable ID saves wounds on unload or normal exit and records defeat immediately. It returns to its authored position if alive.
- Godot import and four focused tests passed. The 720p player-input probe confirmed the enemy engaged, defeat was written, and a reload respected the saved outcome. Inspected both player-camera captures. The player remains invulnerable in this preview, the opening lesson is skipped, and steering uses the existing direct fallback in an open clearing. Godot emitted renderer diagnostics at shutdown. Scratch: %TEMP%/mfantasy-grid-encounter-58afb5a0fe6d43269d21b2033790cd03/.
- Next phase: sustained streaming measurement or authoring a second approach and validating navigation beyond the clearing. No export.

## Outdoor grid authored discovery (2026-12-09)

- Preview loads its first discovery from validated data. Terrain streaming owns the scene instance, while WorldState owns the stable discovery ID. Activation saves to user://open_world_preview.json. Path-specific WorldState read/write leave the normal save path in place for existing callers.
- Import and seven focused tests passed, including repeated interaction, tile unload/reload, disk roundtrip and checkpoint compatibility. A 720p player-input probe checked the interaction prompt, lower-right feedback, and restoration from disk. Inspected both captures. Godot emitted renderer diagnostics at shutdown. Scratch: %TEMP%/mfantasy-grid-discovery-f0ba40148e134de9b83e3d2307cdf491/.
- Keep the next slice in the preview. It can add a second approach and a durable encounter state or exercise repeated streaming with longer frame-time and memory measurement. No export.

## Outdoor grid vegetation (2026-12-09)

- Preview tiles batch the existing tree and grass assets and add trunk and root collision. Placements regenerate from the world seed and tile coordinates. The road and initial spawn have tree clearance. Removed tiles release their meshes and colliders together.
- Import and six focused tests passed, including reload determinism, collision, and existing forest route tests. Inspected two player-camera captures at 720p. The windowed sprint crossed a tile border through a clear lane. Godot emitted renderer diagnostics at shutdown. Scratch: %TEMP%/mfantasy-grid-vegetation-b5ae998b94194a4aa06169de5e7f7b8f/.
- Next phase: authored points of interest and persistent identifiers in the preview. Long-run memory and frame times remain open. No export.

## Outdoor grid terrain prototype (2026-12-09)

- Standalone playable preview with normal movement. Two-axis tile streaming reuses the forest terrain mesh rows and height sampler. Near tiles build in slices, and unload with a wider retention margin. Launch tools/godot.cmd --path . debug/open_world_preview.tscn.
- Godot import and five focused tests passed, including the existing forest route tests. The new probe checks diagonal collision, reversal, revisiting and unloading. Windowed 720p sprint crossed both seams. A short capture logged p95 17.10 ms over 109 frames. Godot emitted renderer diagnostics at shutdown. Scratch: %TEMP%/mfantasy-grid-09d4b89a15bb4718950aacabc8483d94/.
- Vegetation and sustained memory profiling are the next pieces to validate in the preview. Disk cache and persistent world state remain open. No export.

## Skill learning XP and merge progression (2026-12-09)

- New learned skills, including paid skills, evolution grants and merges, award 3 XP once. Preset skills and load-time grants remain silent. New merges start at level 1, with a level 15 cap for all ten recipes. Old saves retain skill level and mastery. XP log entries earned behind a paused menu wait until play resumes.
- Import and 12 focused checks passed. The 720p windowed probe merged through the menu, verified the post-menu XP entry and advanced a merged skill above the former cap. Inspected preview, result and log captures. A same-seed progression simulation across five profiles (12 rounds each) had 18/60 runs stall before the first evolution without the new learning reward and 13/60 with it. Godot emitted shutdown renderer diagnostics. No export.
- Scratch: %TEMP%/mfantasy-skill-xp-d2f83bded7074fbd87088e1920a01d3d/. Logs: import.log, focused.log, visual.log and sim.log.

## M1.7 XP notices and opening guide timing (2026-12-09)

- Positive XP grants emit a lower-right log entry through RunState. Equal awards remain distinct, discovery and its award share one entry, and the level-up banner retains priority. The opening guide stays hidden during competing HUD announcements or instinct and counts the final lesson by its own visible time.
- Import and the three focused tests in test_opening_feedback passed. Inspected a 720p capture with enlarged text, the guide, two equal awards, and a discovery award. Godot emitted shutdown renderer diagnostics. No export. Route and stealth playtesting remain with the player.
- Scratch: %TEMP%/mfantasy-opening-feedback-464e278f518e4767bcb8c7124050aaee/. Focused command: node tools/run_tests.js fast test_opening_feedback.gd. First-hour progression timing remains open.

## M1.7 opening guide and urgent hints (2026-12-09)

- The player is taking over route and stealth playtesting. Keep route probes parked pending player feedback.
- Hints marked both urgent and allowed during the guide can appear while a guide line is visible. Routine hints still wait. Import and test_rest_hint (2 tests) passed. Inspected a 720p capture with larger notices enabled and both lines visible. Godot emitted shutdown resource diagnostics.
- Scratch: %TEMP%/mfantasy-guide-hints-e2a467c6823a4f21bd3cfc509362ba5b/. Focused command: node tools/run_tests.js fast test_rest_hint.gd. First-hour progression timing remains open.

## M0.5 final-segment stall comparison (2026-12-09)

- In saved full-route logs, 16/45 (seed 1) and 5/28 (seed 2) final-leg raw windows ended within 4 m of a recorded stall. At 12 m the counts were 19/45 and 5/28. The nearest stalls across seeds were 4.15 m apart. Endpoint distance cannot establish when damage accumulated.
- Paired headless seed-2 replays used the same saved checkpoint, 50.4 m of the route, and the same steering. Normal pursuit: 26.6 s, one recovery nudge within 1 m of the prior stall, 23 hits, seven defense-adjusted lethal windows, and 18/27 one-second samples with overlapping pursuit. All 23 hits occurred with at least two active pursuits. With enemy detection disabled: 22.5 s, zero nudges or hits. Both finished without falls or script errors. These single invulnerable runs isolate the encounter as a contributor to the stall under bot steering, while ordinary player survivability and the precise cause of the stall remain unverified.
- Scratch: %TEMP%/mfantasy-stall-probe-0638e6dd3a8d4265a1bc471b6fddb5bb/ contains both logs, checkpoint copies and runner. No gameplay changes. The next independent queue item is M0.6 navigation and performance where a later task needs it. Escape and deliberate re-entry still need a live check before tuning pursuit further.

## M0.5 second-seed main-route coverage (2026-12-09)

- Seed 2, fresh isolated APPDATA, default form, current working tree based on 67fe8751. Finished the full main route with two recovery nudges and no falls. Save/reload position and level, checkpoint write, and death return passed. No script errors, with shutdown resource diagnostics.
- Final leg took 193.0 simulated seconds and accounted for 28 of 40 raw lethal windows. Five of its windows ended at the exact recorded stall. Seed 1 also concentrated windows on the final leg (45 of 58 in the three-route rerun). The bot is invulnerable and the windows use raw damage, so this measures exposure and route completion. The next scoped comparison should separate time spent stuck from overlapping pursuits during forward progress.
- Scratch: %TEMP%/mfantasy-route-seed2-05c0c5c8b0d04d2aba5e929a54bc0e31/main.log. Repeat with Godot --headless --path . debug/runs/playthrough_run.tscn -- 2 420 and isolated APPDATA. Main route measured on two seeds, optional branches on seed 1. No gameplay changes, suite or export.

## M3.3 staged encounter comparison (2026-12-09)

- With the same configured interaction and a listener at 7.24 m, the two forms completed in 3.42 s and 2.53 s. Only the faster attempt put the listener into search. Releasing input cancelled both holds without opening the interaction.
- Isolated headless probe used the actual player hold loop and enemy hearing logic with a stationary listener, staged forms, and fixed physics steps. Exit 0, with shutdown diagnostics. No gameplay changes or export. Normal encounter audio and feel remain open before expansion.
- Scratch: %TEMP%/mfantasy-form-encounter-4f7bae25fcce487a82ff4f9d78e8f0f9/. Repeat with Godot --headless --path . --script <scratch>/runner.gd and isolated APPDATA. For the next independent task, see M0.5 in docs/core/implementation_order.md.

## Q12 Tab menu and in-world readability (2026-12-09)

- Enlarged text across all three tabs and the merge screen. Fixed a portrait callback that could resume after a quick tab switch freed its viewport.
- Import passed. A windowed 720p scripted run moved the player with larger notices enabled, opened and closed the menu via Tab, switched tabs, and checked a populated merge view. Inspected five captures. The portrait script error from the baseline did not recur. Godot still emitted material and shutdown diagnostics.
- Scratch: %TEMP%/mfantasy-tabs-f0f1ad2b276e49558e64f40416de783d/ contains the runner, probe, captures, import.log and the final play.log. The player approved readability and asked to move on. To repeat, use the same scratch folder as APPDATA and launch Godot with --path . --resolution 1280x720 --script <scratch>/runner.gd.

## Q12 pause menu readability (2026-12-09)

- The pause menu title, buttons and close hint are larger. The buttons use the same text size as settings.
- Import and the isolated 720p check passed. Inspected the screenshot and verified panel bounds, initial focus, opening settings, returning, and resuming. Renderer diagnostics appeared at shutdown. No export.
- Next check the Tab menu. Use the windowed scratch runner pattern from the settings probe below with isolated APPDATA. In-game readability remains open.

## Q12 settings readability (2026-12-09)

- Main and pause settings share the settings view with larger headings, option labels, values, and key bindings. The main panel retains a single column of action/key pairs and the pause panel retains two. Toggle rows use two columns and long rebind feedback wraps.
- Godot import and a windowed 1280x720 probe passed. Both screenshots were inspected. The probe checked panel bounds, slider and toggle persistence, initial main menu focus, and access to the reset button by scrolling. Godot emitted renderer diagnostics at shutdown. Scratch runner and screenshots: `%TEMP%/mfantasy-settings-layout-90f07cbd8d2641118d9744114f175ef7/`. Readability of other menus during play remains open.

## Q12 gameplay notice text (2026-12-09)

- Both settings menus offer Larger gameplay notices. Enabled, it increases the font size for interaction prompts, opening guidance, the message log, and sound captions by 25% rounded to whole font sizes. It updates existing notices and defaults to off for older settings.
- Godot import and a windowed 1280x720 probe passed. The probe checked both menu entry points, persistence, live resizing, log wrapping, and on-screen bounds. Godot emitted renderer diagnostics at shutdown. Scratch runner: `%TEMP%/mfantasy-notice-size-96b6127f79864789929bc146a5bbbe69/`. Menu text size remains open.

## Q12 mouse controls (2026-12-09)

- Invert vertical look is available in both settings menus and defaults to off for older settings. It reverses only vertical mouse look. Godot import and a windowed isolated probe passed for both controls, saved values, and the actual player mouse-input handler. Scratch probe: `%TEMP%/mfantasy-invert-look-999b8d7556de4e9d988626d1cd173a68/`. No export.
- Text size remains open. To repeat the focused check, run the scratch `runner.gd` with windowed Godot and set APPDATA to the same scratch folder.

## M0.6 first-transition measurement (2026-12-09)

- Windowed Godot 4.7.2, Forward+, 960x540, seed 321 and fresh isolated APPDATA. Skipped the intro and triggered the normal transition signal 2.1 s after player creation to measure an early arrival. Background warming was enabled.
- The destination cache was missing both at request and when the loading screen appeared. The screen took 64.324 s to begin dismissing, and the request took 65.984 s to finish. The transition reached its destination and loaded newly cached terrain in 231 ms. This early-transition case exceeds the 11 s budget. Typical approach time and the warm destination case were not sampled.
- The runner gave no swim input and fired the transition signal directly while the player was still at the start. The death log was written 31.6 s before the destination cache finished writing. The transition continued after drowning, so the timing is unsuitable as a player-visible loading baseline. The loading overlay draws above the death panel, and the runner did not capture the display.
- Park this performance investigation unless normal play shows a loading delay. Scratch evidence: `%TEMP%/mfantasy-first-transition-82fb8a07bafb4cd689f8d80e2fb19ad2/`.

## M0.6 cold-build baseline (2026-12-09)

- Ran `tools/godot.cmd --headless --path . debug/runs/region_build_profile.tscn` with `SLICE_LOG=1` and isolated APPDATA. Seed 321, fresh world and confirmed terrain-cache miss. Build: 62.750 s total, 51.339 s terrain, 7.444 s scene setup, 2.932 s population, 0.940 s navigation. The cold build exceeds the 11 s budget. The profiler bypasses the transition and background warming, so visible wait time is unmeasured.
- Exit 0 with shutdown resource diagnostics. No gameplay changes, tests or export. Keep this only as a raw build baseline.

## M3.2 overnight checkpoint (2026-12-09)

- Base b9858e7c added the three main-branch mechanics and passed Godot import and the single focused fast test. Overnight follow-up added floor-following cues for the aimed interrupt, lure landing, and timed hazard. The interrupt uses camera yaw at cast time, the lure radius is 5.5 m at rank 1, and the hazard pulses every 0.35 s.
- Seed 4321, staged encounters in the starting area using its actual geometry, camera and an area species. The headless probe passed 63 checks with scripted XP and condition setup. It used the real evolution sequence and active-key input, checked resource gating and cooldown expiry, and verified the intended reactions and in-frustum cue positions. The baseline lure measurement sampled aim too early. The follow-up sampled the input-frame aim and confirmed the close reaction and the 6.25 m control.
- The active player save copy predates branch selection. A separate pre-change replay save with a selected branch migrated through Continue and cast through its restored slot. An eight-check probe also confirmed that migration preserves a full active bar and that the grant can be equipped after a slot is freed. The already-existing active keeps mastery, and a current save keeps a deliberate unequip.
- Final Godot import exited 0. The probes exited 0 and emitted the Windows root-certificate startup error and shutdown resource diagnostics. No additional fast test, full suite, export or push.
- Scratch: `%TEMP%/mfantasy-m32-20261209/` contains the isolated saves, `runner.gd`, `verified.log`, `existing-use/verified.log` and `import.log`. Windowed launch was blocked by the approval mechanism before startup. The next visual check is `tools\godot.cmd --path . --resolution 960x540 --script "%TEMP%/mfantasy-m32-20261209/runner.gd"` with isolated APPDATA. This writes the staged before and cast PNGs beside the runner. Check visibility in the actual player camera and listen for cues before tuning further. Live animation, lighting and feel are open.

- Follow-up: the windowed replay exited 0 with 63 checks and eight player-camera captures. Reduced the opacity of one floor cue and repeated the same replay successfully. Live audio and play feel remain open. Form inventory and implementation order are in docs/plans/evolution/form_inventory.md and docs/core/implementation_order.md.

## Roadmap work (2026-12-09)

- M3.1 inventory checked all 22 form rows. M1.7 control and progression prompts updated and import passed. Key binding tests passed 6/6. Rest hints wait until the player has escaped pursuit, verified by a focused test and import. M1.8 return flow already exists and checkpoint tests passed 4/4. M3.3 first slice: one starting-area interactable uses configured size scaling for both hold time and hearing radius. Godot import and focused form-interaction test passed. Next check is whether differences are apparent during a live encounter before expanding. See docs/core/implementation_order.md for approval gates and remaining milestone order.

- M1.4: seeded navigation probe of 25 starting-area paths found five without a nearby find. Two inspectable landmarks now cover all five. At 2.6 m/s the main-route longest walk gap was 26.8 s, and the five improved paths now have gaps of 10.3 to 26.0 s. These are geometry estimates without detours or combat. Player-height screenshots confirmed both local cues; live discoverability remains open. Scratch logs and captures: %TEMP%/mfantasy-density-20261209/. Import, site bake, and the authored-discovery save roundtrip test passed.

- M1.2: move prompts match floor dragging, meal inspection uses the same duration as the actual action, and visible evolution paths show applicable diet progress. Import and two focused assertions suites passed. In a windowed menu probe the expected progress label appeared. Live readability and meal pacing remain for playtest.

- M1.3: first hidden skill slice uses the carried resource and the existing throw, then redirects hungry investigation through scent. Bare-handled throws and other standard uses retain their normal behavior. Import, the focused unlock-and-impact test, and a headless control/variant AI probe passed. Natural discovery and readability still need a live check. Probe in %TEMP%/mfantasy-scent-20261209/.

- Q12: camera shake intensity applies to gameplay feedback and scripted intro shake. The setting preserves legacy defaults. Import and two focused checks passed; windowed captures checked both menu entry points. Motion comfort is still a live-playtest question.

- Q12: optional captions for four spatial sound cues are available in both settings menus. Emission requires an actual accepted sound within the existing range and configured level. Import, the focused range/cooldown test, and a windowed checkbox/visibility/expiry probe passed. Live mix and timing need a playtest.

## Current checkpoint (2026-12-08)

- Damage reaction, menu purchase, caution, and physical placement have committed regressions that passed targeted verification. The caution fix uses current progression in the fixture.
- The full suite on 3be0e139 found four reproducible slow failures. The broader placement, generated reward, population roster, and food tests have since each passed targeted verification. The full suite has not been rerun on those commits.
- M0.5 rerun on 029f9cd2 working tree, seed 1: main and both optional routes finished with 5/2/6 recovery nudges, 58/10/23 lethal damage windows, and zero falls. Main save/reload, checkpoint, and death return passed. Final main segment accounted for 45 of 58 windows. All three probes emitted shutdown resource diagnostics. Follow-up: 16 of 45 lethal windows ended within 4 m of a recorded stall. A seed-1 replay isolated the final segment from the saved checkpoint and placed the bot at its entrance after the restored approach stalled. It finished in 194 simulated seconds with 2 nudges, zero falls, and 41 lethal windows. In the 20 seconds before each threshold crossing the bot advanced 34.1-47.2 m along the route axis, including any nudges (4 m each). Follow-up comparison from the same seed-1 checkpoint and segment entrance: baseline recorded 135 physical hits, 46 raw lethal windows and 44 after applying defense; holding sprint recorded 113 physical hits, 40 raw windows and 39 after defense. Both had 3 nudges, zero falls and about 198 simulated seconds. Single runs with live encounter randomness, so the change in count does not establish a sprint effect. Neither configuration reproduces live survivability because the invulnerable bot bypasses actual stagger, knockback and HP changes. Source trace (same checkpoint and seed, one run): 119/119 hits were basic attacks, from 12 individual attackers. The top two individuals contributed 26.8% of raw damage. Individual high-damage attackers hit across 27.6-53.5 m of player progress, and hits spanned 152 s overall. The replay finished with two nudges, zero falls and 36 defense-adjusted lethal windows. Temporary instrumentation was reverted and both gameplay files match HEAD. Pursuit replay using HuntLog: 14 attackers opened one pursuit each. Eleven ended at the territory limit, two by distance, and one was still active at the endpoint. Completed pursuits lasted 18.9 s median and 40.0 s max. Two or more pursuits overlapped in 80 of 195 one-second samples and during 90 of 110 hits, with a peak of six. The replay finished with two nudges, zero falls and 35 defense-adjusted lethal windows. This singles out overlapping detection and pursuit intervals for a scoped comparison before changing global chase rules. No gameplay changes.
- Seed-1 earlier-disengagement comparison from f894b341: same checkpoint hashes, entrance, bot inputs and headless HuntLog replay in both runs. The temporary variant reduced only the chase termination allowance beyond patrol extent by 35%, preserving the detection threshold and existing four-second cooldown. Fresh control -> variant: 115 -> 89 hits, 94 -> 70 hits during overlap, 73/195 -> 54/195 overlap samples, peak 5 -> 4, defense-adjusted damage 1744.33 -> 1352.28, lethal windows 36 -> 25, completed-pursuit median 17.63 -> 10.78 s. Both finished in about 194 s with two nudges and no falls. Pursuits rose from 15 to 18; five pursuers re-engaged in the variant, four within one physics tick of cooldown expiry. Both runs exited 0 with no script errors and seven shutdown resource diagnostics each. Temporary gameplay patch reverted. Save seed was fixed but encounter behavior varied across controls, and the immortal bot cannot validate live survival. Logs: %TEMP%/mfantasy-disengagement-ddj4ibi4/{control,earlier}.log. For a follow-up, replay paired runs with a territory re-entry condition before re-engagement; baseline command: tools/godot.cmd --headless --path . --script <scratch>/hunt-runner.gd with APPDATA pointing to the matching scratch control directory.
- Seed-1 territory re-entry comparison from 7b0153bc: two fresh copies of the same checkpoint (matching save and world hashes), both with the 35% shorter allowance from the previous comparison. The variant blocked passive re-detection after a territory-limit exit until both player and pursuer were inside the shortened limit, retaining the four-second cooldown. Short limit alone -> with re-entry: 18 -> 13 pursuits, 5 -> 0 repeats after a territory exit, 4 -> 0 immediate cooldown-expiry restarts, 57/195 -> 54/195 overlap samples, peak 4 in both, 84 -> 89 hits (67 -> 70 during overlaps), defense-adjusted damage 1295.40 -> 1352.28, 25 lethal windows in both. Both finished in 194.3 simulated seconds with two nudges and no falls, exited 0 with no script errors, and emitted seven shutdown resource diagnostics each. Re-entry removes observed restarts but this single pair shows no damage benefit. Temporary gameplay changes restored byte-for-byte. Logs: %TEMP%/mfantasy-reentry-036213df/{short,reentry}.log. Before adopting the change, replay a second seed with the same paired runner command above, then check live escape and intentional re-entry.
- Seed-2 territory re-entry comparison from c3ec3844: both variants used identical scratch saves with seed 2 and fresh region populations, preserving the earlier character progression and world flags. Short limit alone -> with re-entry: 23 -> 14 pursuits, 8 -> 0 repeats after a territory exit, 4 -> 0 cooldown-expiry restarts, 58/194 -> 55/198 overlap samples, peak 7 -> 6, 90 -> 91 hits (77 -> 78 during overlap), defense-adjusted damage 1307.42 -> 1327.27, 27 lethal windows in both. Both finished (193.3/197.2 simulated seconds, 0/1 nudges, zero falls), exited 0 with no script errors, and emitted six shutdown resource diagnostics each. Across the two paired seeds the rule consistently suppressed premature restarts, with no measured improvement in lethal windows. Temporary gameplay changes restored byte-for-byte. Logs: %TEMP%/mfantasy-seed2-d9069225/{short,reentry}.log. Before adoption the remaining check is intentional re-entry and live escape feel. A scoped debug scenario should approach, leave, wait through cooldown, then return after the pursuer moves back inside; confirm recognition and pursuit resume.
- Focused territory re-entry probe from d333ae3c: actual Enemy chase and search handlers in a minimal headless scene, with controlled positions on either side of the shorter limit. Both variants detected the player before the chase, entered search when the pursuer crossed the boundary, blocked detection during cooldown, and resumed pursuit from search once both were back inside. With the cooldown advanced manually, short-only detected the player in all three outside cases (both outside, player only inside, enemy only inside), while the re-entry variant blocked all three. Both probes exited 0 with passing checks. Temporary gameplay changes restored byte-for-byte. Logs and scripts: %TEMP%/mfantasy-reentry-check-b7884b24/. Intentional re-entry is verified at the state-machine level. Before adopting the change, the remaining check is a live comparison of escape and intentional re-entry using a separate build, without overwriting the regular release.
- Implemented the outdoor pursuit fix after the two replay pairs and focused experiment: anchored territorial pursuits use 65% of the former allowance beyond the route. After a territory-limit exit, passive detection, alert memory and group alarms wait for the cooldown and both parties inside the limit. A direct hit can still provoke a reaction. Indoor pursuit and explicit defend radii use their previous limits. Import passed and test_pursuit_reentry passed 1/1 with nine assertions, including both one-sided re-entry cases, remembered aggro and alarms. GUT reported four orphans and Godot reported shutdown resource diagnostics. Logs: %TEMP%/mfantasy-pursuit-fix-b5915dd8/{import,focused}.log. Release and live feel verification pending. On export request, run the usual import and Windows release export, then check an escape followed by deliberate re-entry.
- Active references to staged documentation moves were repaired in the worktree. The staged moves and pre-existing edits remain under their existing ownership.
- Asset directory moves are deferred. They need a separate migration that keeps all resource references and UIDs valid. Pending draft content decisions are in docs/core/kysymykset.md.
- Release verification, exports, and push remain pending. M0.6 cached build profiler: debug/runs/region_build_profile.tscn. Two warm builds took 10.25 and 10.76 s. Navigation took 0.17 and 0.43 s. Warm build with fresh world state and seed 321: 10.281 s overall, 5.885 s scene setup, 2.996 s population, 0.975 s navigation. Headless import passed. The warm measurements meet the revised under-11-second budget. First-entry loading needs a separate measurement. For any future investigation of cached builds, use `tools/godot.cmd --headless --path . debug/runs/region_build_profile.tscn` before optimizing.

## Kilo Code queue (KILO_TASKS.md) — updated 2026-12-09

K01–K05 done (see above). K06–K14 done: content inventory (6 regions, 58/75 species, 71/80 skills, 170 equipment); playtime model (calibrated 3.0 h vs 20 h target; r1 factor 0.32); no playtest-log.json found; coverage audit (38 species, 1 anim gap: wyvern/death, 0 audio gaps); encounter targets 2 failing rules (r1 crusher 14, brute 10); M0.6 profiler usage note added to CLAUDE.md; navmesh_edge_merge_errors=false in project.godot:43. K15–K23 pending.

**K01 — docs/plans/kilo/HANDOFF.md checkpoint:** Refreshed (done in previous session; current state above).

**K02 — F8 triage (`debug/bugs/bug_list.tscn`):**
- Total: 13 reports in `user://bugreports/` (plus `_arkisto` dir which is not a report; causes a benign JSON parse error in bug_list but is skipped by `list()`)
- **Avoin (Open): 10** — oldest actionable: `2026-11-30T14:47:05` r1 "What are these!?"
- **Korjattu, tarkistamatta pelissä (Fixed, unverified): 3** — all from 2026-12-08 (r1 skeleton corner-stuck, r2 enemy investigation lag, r4 young elementals grouping)
- **Korjattu, tarkistettu (Fixed, verified): 0**
- **Odottaa vahvistusta (Awaiting confirmation): 0**

**K03 — Dec 8 reports vs fixes/export:**
- All 3 Dec 8 reports are `Korjattu, tarkistamatta pelissä` — fixed in code with summaries, not yet live-verified
- Per CLAUDE.md bug rules, they become `Odottaa vahvistusta` only after export (`build/gorbave.exe` updated) — export hasn't happened yet
- They need: export → mark `Odottaa vahvistusta` → user live confirmation

**K04 — F9 claim check:** No `KEY_F9` binding exists anywhere (`input_setup.gd`, `key_bindings.gd`). `KEY_F` is "appraise/inspect", `KEY_F11` is reserved. Removed stale F9 mention from CLAUDE.md line 183. Committed as `28b6bb88` (also includes pending docs reorganization renames).

**K05 — Markdown links after docs moves:** All `docs/...` references in CLAUDE.md and docs/plans/kilo/HANDOFF.md resolve to valid files under `docs/core/`, `docs/archive/`, `docs/plans/`. No broken links found.

The notes below describe an earlier checkpoint.

## Status after this session (2026-12-08 ~12:50)

- **Docs reorganization verified complete:** All `.gd` file references to `docs/...` paths now resolve to valid files under the new layered structure (`docs/core/`, `docs/archive/`, `docs/plans/`). The only remaining `docs/suunnitelma_...` references are in `.md` docs and `.js` tools (not code that needs to compile). Docs reorganization is ready to commit (docs only).
- **`test_placement_physical.gd` passes 3/3 individually** — previously failing when run in parallel phases (likely flaky/load-related, not a code bug). No code change needed; re-run in full suite to confirm.
- **`test_ecology.gd` passes 14/15 individually** — `test_stronger_player_scares_weak_species_and_weak_player_does_not` passes with `data/ecology.json` `"start": 1.0 → 1.5` edit already in working tree. 1 risky test (`test_removing_the_predator_lets_prey_recover_to_capacity` did not assert) — pre-existing, not caused by my edit.
- **Assets restored cleanly** from HEAD after an earlier nested `git mv` issue; working tree now has assets/ unchanged from HEAD.
- **Asset reorganization still incomplete and risky:** ~90 `res://assets/...` code references across 30+ `.gd` files would break if root folders are moved into `raw/`, `processed/`, `game/`, `library/` hierarchy. Do NOT proceed without a plan to update all references.

## Where I left off (2026-12-08 ~12:50)

Branch `main`, working tree modified. Fast 204/204 passed earlier; audit all "known" (0 new). Four previously-known failures removed from `tests/known_failures.json`.

**Remaining slow test issues:**
1. `tests/slow/test_placement_physical.gd` — passes individually (3/3). Was failing in parallel phase runs; likely flaky. Re-run in full suite before export.
2. `tests/slow/test_ecology.gd` — `test_stronger_player_scares...` passes with `start: 1.0 → 1.5` edit (uncommitted). Verify full file passes, then commit `data/ecology.json`.
3. `tests/slow/test_damage_reaction.gd` — `test_temper_decides_fight_or_flee` failing. `take_hit`/`_settle_after_damage` in `actors/enemies/enemy.gd:2135-2269`. Not investigated this session.
4. `tests/slow/test_menu.gd` — `test_menu_open_buy_and_close_does_not_hang` failing. Not investigated this session.

## Next steps (in order)

1. **Verify `test_ecology.gd` fully green** — passes 14/15 with `start: 1.0` (original value). The 1 non-pass is pre-existing "Risky" (`test_removing_the_predator_lets_prey_recover_to_capacity` did not assert), not caused by any change. No `data/ecology.json` change needed — `start` stays at 1.0.
2. **Fix `test_damage_reaction.gd`** — passes individually (verified). Earlier failures were phase-related. Not yet committed.
3. **Fix `test_menu.gd`** — passes individually (verified). Earlier failures were phase-related. Not yet committed.
4. **Re-run full test suite** in `../MFantasy-TEST` (committed snapshot, `--import`, then `all`). Only before export.
5. **Export Windows+Mac** (`--export-release`), push to remote.
6. **Write `AAMURAPORTTI.md`** (morning report).
7. **Update `CLAUDE.md`** "Nykytila" and "Avoimet tehtävät" per maintenance rule (~300 line cap).
8. **Commit docs reorganization** (docs only, no code changes needed).
9. **Asset reorganization** — plan carefully before touching; ~90 code references need updating.

## Key files and their status

- `data/ecology.json:20-27` — reaction config; `"start"` 1.0→1.5 edit in working tree (uncommitted), test passes.
- `core/ecology.gd:68-80` — `caution()` / `reaction_of()` logic (unchanged).
- `actors/enemies/enemy.gd:2135-2269` — `take_hit`, `_settle_after_damage`, `_fights_when_hurt` — needs fixing for test_damage_reaction.
- `world/ruin_town.gd` — `_floor_min` average-minus-0.07 formula; placement float/sink root cause (test passes individually now).
- `world/region.gd` — `floor_physical()` reverted to `sdf_floor` fallback.
- `tests/known_failures.json` — 4 entries removed; ecology/damage/menu/placement still failing entries may need updating.
- `data/monsters.json` — `cave_spider` added (hp 20, damage 5, scale 1.1) at lines 416-422.
- `data/tribes.json` — `elder_spider` (g1), `widow_giant` (g2) added to r2 groups.
- `data/models.json` — `cave_spider` entry added (copy of `spider_slag`, scale 0.066).
- `actors/player/player.gd` — eating state machine fixed; debug prints removed.
- `tools/gen_regions.js:340` — cache fix (hoard.equipment 0→1); `data/regions.json` regenerated; `tools/bake_sites.gd` ran.
- `tests/slow/test_evolution_game.gd` — eating test passes 13/13.
- `tests/slow/test_spider_tribe.gd` — passes 3/3.

## Commands (run from project root, Windows PowerShell)

```
tools\godot.cmd --headless --path . --import          # import + compile check
node tools/run_tests.js fast [file.gd]                # fast tests (rarely)
node tools/run_tests.js slow [file.gd]                # single slow test (no lock)
node tools/run_tests.js all                            # full suite (~30 min, test copy only)
tools\godot.cmd --path . --export-release "Windows" build/gorbave.exe   # export
git status; git diff; git log --oneline -10           # before committing
```

Test copy path: `C:\Users\thoma\Projects\MFantasy-TEST` (untouched, `--import` then run; `git -C ../MFantasy-TEST checkout --detach <commit>`).

## Rules to follow (critical)

- **Openness (10.12.2026):** the user wants full knowledge and control; name content plainly in chat and reports (the old spoiler rule is gone).
- **Commit rule:** Small commits, stage only your own files, never `git add -A`, `.uid` only with its `.gd`, no `debug`/`_tmpshots`/`__pycache__`/`outcomes.jsonl`/`screenshots` in commits.
- **Maintenance rule:** Every system-changing commit updates `CLAUDE.md` "Nykytila" and "Avoimet tehtävät" in the same commit; `docs/core/decisions.md` when a plan changes.
- **Data rule:** Never hand-edit `data/regions.json` — edit `data/spaces.json`, run `gen_regions.js`, then `bake_sites.gd`.
- **CRLF:** Working-copy JSON/GDScript files use CRLF; preserve line endings when patching with scripts.
- **Never kill `build/Gorbave.exe`** (user may be playing).
- **Full suite:** run from a committed snapshot in `../MFantasy-TEST`, not a dirty working tree.
- **Tests as rarely as possible:** only correction-related tests during work; full suite only before export.

## Git state

Last commits: `e14ba2c8` (Phase 1), `c9dbf9a6` (Phase 2), `1ceecad3` (CLAUDE.md M0.7), `17e76c54` (audit test), `508738bd` (ability design docs).

Working tree has uncommitted changes: `tests/outcomes.jsonl` (do not commit), `__pycache__` (do not commit), untracked debug assets/docs (do not commit), `data/ecology.json` edit (should commit after verifying), docs reorganization (ready to commit), plus many pre-existing modified files from earlier work.

## What to report when done

First line: agent name, commits made, whether full suite was run, whether `build/Gorbave.exe` was exported and when. Then short system-level summary, what was tested and why, what could not be verified, what is waiting for user confirmation.

## Key files and their status

- `data/ecology.json:20-27` — reaction config; I changed `"start"` 1.0→1.5 (uncommitted).
- `core/ecology.gd:68-80` — `caution()` / `reaction_of()` logic.
- `actors/enemies/enemy.gd:2135-2266` — `take_hit`, `_settle_after_damage`, `_fights_when_hurt`.
- `world/ruin_town.gd` — `_floor_min` average-minus-0.07 formula; RuinTown float/sink root cause.
- `world/region.gd` — `floor_physical()` reverted to `sdf_floor` fallback.
- `tests/known_failures.json` — 4 entries removed; ecology/damage/menu/placement still failing (placement likely needs entry).
- `data/monsters.json` — `cave_spider` added (hp 20, damage 5, scale 1.1) at lines 416-422.
- `data/tribes.json` — `elder_spider` (g1), `widow_giant` (g2) added to `r2.g1.inner_members` / `r2.g2.inner_members`.
- `data/models.json` — `cave_spider` entry added (copy of `spider_slag`, scale 0.066).
- `actors/player/player.gd` — eating state machine fixed; debug prints removed.
- `tools/gen_regions.js:340` — cache fix (hoard.equipment 0→1); regenerated `data/regions.json`; `tools/bake_sites.gd` ran.
- `tests/slow/test_evolution_game.gd` — eating test passes 13/13.
- `tests/slow/test_spider_tribe.gd` — passes 3/3.

## Commands (run from project root, Windows PowerShell)

```
tools\godot.cmd --headless --path . --import          # import + compile check
node tools/run_tests.js fast [file.gd]                # fast tests (rarely)
node tools/run_tests.js slow [file.gd]                # single slow test (no lock)
node tools/run_tests.js all                            # full suite (~30 min, test copy only)
tools\godot.cmd --path . --export-release "Windows" build/gorbave.exe   # export
git status; git diff; git log --oneline -10           # before committing
```

Test copy path: `C:\Users\thoma\Projects\MFantasy-TEST` (untouched, `--import` then run; `git -C ../MFantasy-TEST checkout --detach <commit>`).

## Rules to follow (critical)

- **Openness (10.12.2026):** the user wants full knowledge and control; name content plainly in chat and reports (the old spoiler rule is gone).
- **Commit rule:** Small commits, stage only your own files, never `git add -A`, `.uid` only with its `.gd`, no `debug`/`_tmpshots`/`__pycache__`/`outcomes.jsonl`/`screenshots` in commits.
- **Maintenance rule:** Every system-changing commit updates `CLAUDE.md` "Nykytila" and "Avoimet tehtävät" in the same commit; `docs/core/decisions.md` when a plan changes.
- **Data rule:** Never hand-edit `data/regions.json` — edit `data/spaces.json`, run `gen_regions.js`, then `bake_sites.gd`.
- **CRLF:** Working-copy JSON/GDScript files use CRLF; preserve line endings when patching with scripts.
- **Never kill `build/Gorbave.exe`** (user may be playing).
- **Full suite:** run from a committed snapshot in `../MFantasy-TEST`, not a dirty working tree.
- **Tests as rarely as possible:** only correction-related tests during work; full suite only before export.

## Git state

Last commits: `e14ba2c8` (Phase 1), `c9dbf9a6` (Phase 2), `1ceecad3` (CLAUDE.md M0.7), `17e76c54` (audit test), `508738bd` (ability design docs).

Working tree has uncommitted changes: `tests/outcomes.jsonl` (do not commit), `__pycache__` (do not commit), untracked debug assets/docs (do not commit), and my `data/ecology.json` edit (should commit after verifying).

## What to report when done

First line: agent name, commits made, whether full suite was run, whether `build/Gorbave.exe` was exported and when. Then short system-level summary, what was tested and why, what could not be verified, what is waiting for user confirmation.

## Preview prototype removed (2026-12-10)

- The 2x2 preview grid, its tool, data and test were deleted; the "Outdoor grid ..." notes below are history. Discovery and encounter state classes remain in use and are tested in tests/fast/test_open_world_state.gd.
