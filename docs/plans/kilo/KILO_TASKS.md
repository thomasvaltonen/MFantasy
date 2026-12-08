# Kilo Code task queue

This queue breaks current project work into jobs a light model can finish independently. Start with the first open job that fits the session. Each job has one deliverable and a stopping point.

Read [AGENTS.md](../../../AGENTS.md), then its required project notes. Use the existing tools, keep raw logs and screenshots in scratch, and report findings without spoilers. Take one job at a time. Mark a job done with its evidence and commit when it produces a repository change. If a job needs a player decision or you cannot reproduce a problem, record the specific blocker here and continue with another job. Follow the project test and export rules.

Sources: [current priorities](../../../CLAUDE.md), [development milestones](../../core/kehityssuunnitelma_20h.md), [handoff](../../../HANDOFF.md), and [player task list](../../../TEHTAVAT.md). Check the current source for each job before editing. Some entries are measurements or audits whose result will determine later work.

## Start here

| ID | Task | Done when |
| --- | --- | --- |
| [ ] K01 | Refresh the checkpoint at the top of `HANDOFF.md` from the last relevant commits, the verified export record, and current open items. | The active checkpoint gives the latest verified state and one next action. Historical notes stay intact. |
| [ ] K02 | Triage the latest F8 reports using `debug/bug_list.tscn`. | Record open, fixed, and awaiting live verification counts. Identify the oldest actionable report by timestamp. Preserve reports and their status unless there is evidence to change it under the project rules. |
| [ ] K03 | Compare the three December 8 F8 statuses with the fixes and export record. | Record which reports still need live confirmation and a short reproduction checklist. Preserve unrelated report entries. |
| [ ] K04 | Check the scoped F9 claim in `CLAUDE.md` against `project.godot` and the input handlers. | Correct the stale documentation if there is no normal F9 entry point. Leave a finding if the evidence is ambiguous. |
| [ ] K05 | Check active Markdown links in `CLAUDE.md` and `HANDOFF.md` after the documentation moves. | Fix only broken links with an unambiguous current target. Report unresolved paths separately and keep the staged moves intact. |

## Existing measurements

| ID | Task | Done when |
| --- | --- | --- |
| [ ] K06 | Run `python tools/content_inventory.py --md` and compare the totals with M0.3 in the development plan. | Record the current counts and any discrepancy. Update measured figures only. |
| [ ] K07 | Run `python tools/playtime_model.py --md` and compare its output with M0.1. | Record the current estimate and its largest assumption. Keep calibration coefficients unchanged during this check. |
| [ ] K08 | Compare one recent usable playtest session in the local `playtest-log.json` with M0.2. | Report duration and milestone timing as a small comparison. If the file or a usable session is missing, record that and stop. |
| [ ] K09 | Run `python tools/coverage_audit.py` and extract the animation gaps for Q7. | Record counts and the three most frequent missing states in the development plan. Group procedural fallbacks separately if the script distinguishes them. |
| [ ] K10 | Use the same coverage tool for Q9 audio. Reuse an up-to-date result from K09 if available. | Record how many families lack a dedicated voice and which already have a usable fallback. No asset or mixing changes. |
| [ ] K11 | Run `python tools/encounter_targets.py r1 r2` against the existing census files. | Record failed target rules and the census age or commit if known. Identify a stale or missing input without launching a new census. |
| [ ] K12 | Check the cached build profiler help and stage names in `debug/region_build_profile.gd`. | Add a short usage note to M0.6 with its region and seed arguments, what it times, and how to identify a warm run. Reuse the measurements already in the handoff. |
| [ ] K13 | Take one warm sample with `tools\godot.cmd --headless --path . debug/region_build_profile.tscn -- r1 321`. | Record total time and the two slowest stages. A cold sample is flagged as such. Avoid repeated profiling unless the first run fails. |
| [ ] K14 | Trace the disabled navigation edge warnings from M0.6 to their setting or code. | Record the exact file and switch, and where a known exception would be recorded. Leave warning behavior changes for a separate task once exceptions are identified. |
| [ ] K15 | Try the room reachability probe for one area with an unverified baseline, starting with `debug/room_reach.tscn -- r5`. | Record the reachable count and whether any miss is a room-floor sample, a disconnected route, or unconfirmed. Stop after one area. |
| [ ] K16 | Find the smallest safe change that would isolate one existing test run's `user://` directory. Read `tools/run_tests.js` and the test bootstrap. | Record how the path is selected, what already uses overrides, and one proposed invocation. Do not parallelize or run the suite during this investigation. |

## Assets and presentation

| ID | Task | Done when |
| --- | --- | --- |
| [ ] K17 | Inventory one local owner-supplied audio package mentioned in `CLAUDE.md`. | Record the archive name, available license evidence, and credit requirements in `assets/CREDITS.md`. Mark uncertain licenses explicitly and leave the assets unused until clarified. |
| [ ] K18 | Repeat K17 for one local model or prop package. | Record one package and its provenance. Avoid bulk extraction, imports, or moving existing assets. |
| [ ] K19 | Compare `assets/CREDITS.md` and `assets/CREDITS_GAME.md` for one package with documented in-game attribution requirements. | Add a verified missing attribution if necessary. Record uncertainty when the local license does not establish the needed wording. |
| [ ] K20 | Inspect the existing 720p title and settings screenshots under `debug/ui_shots/`. | Record at most three concrete clipping, legibility, or text-backing findings. Keep layout changes for separate tickets. |
| [ ] K21 | Inspect the existing 720p in-game overlays under `debug/ui_shots/` for the text-backing rule. | Record affected screen and control for each finding. Distinguish an old screenshot from a confirmed current issue. |
| [ ] K22 | Check the remaining old UI-theme or UI-asset references named in `CLAUDE.md` with a scoped reference search. | List still-used files and files that need runtime verification before removal. Keep this pass read-only. |
| [ ] K23 | Locate the current evolution effect sound hooks and compare them with the relevant credits entries. | Report the event, existing cue, and any uncredited or missing source. Keep sound replacement for a separate task. |

## Leave for player input or a separate larger task

- Live judgments about warning audibility, effect readability, and the feel of retreat routes require playtesting. A headless probe can establish timing, contact, and damage only.
- New content, difficulty changes, and broad refactors need their own scope. If a measurement above reveals one, write a concrete follow-up with evidence.
