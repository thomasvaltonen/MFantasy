# Kilo Code task queue

This queue breaks current project work into jobs a light model can finish independently. Start with the first open job that fits the session. Each job has one deliverable and a stopping point.

Read [AGENTS.md](../../../AGENTS.md), then its required project notes. Use the existing tools, keep raw logs and screenshots in scratch, and report findings plainly. Take one job at a time. Mark a job done with its evidence and commit when it produces a repository change. If a job needs a player decision or you cannot reproduce a problem, record the specific blocker here and continue with another job. Follow the project test and export rules.

Sources: [current priorities](../../../CLAUDE.md), [development milestones](../../core/kehityssuunnitelma_20h.md), [handoff](../../../docs/plans/kilo/HANDOFF.md), and [player task list](../../../TEHTAVAT.md). Check the current source for each job before editing. Some entries are measurements or audits whose result will determine later work.

## Start here

| ID | Task | Done when |
| --- | --- | --- |
| [x] K01 | Refresh the checkpoint at the top of `docs/plans/kilo/HANDOFF.md` from the last relevant commits, the verified export record, and current open items. | The active checkpoint gives the latest verified state and one next action. Historical notes stay intact. |
| [x] K02 | Triage the latest F8 reports using `debug/bugs/bug_list.tscn`. | Record open, fixed, and awaiting live verification counts. Identify the oldest actionable report by timestamp. Preserve reports and their status unless there is evidence to change it under the project rules. |
| [x] K03 | Compare the three December 8 F8 statuses with the fixes and export record. | Record which reports still need live confirmation and a short reproduction checklist. Preserve unrelated report entries. |
| [x] K04 | Check the scoped F9 claim in `CLAUDE.md` against `project.godot` and the input handlers. | Correct the stale documentation if there is no normal F9 entry point. Leave a finding if the evidence is ambiguous. |
| [x] K05 | Check active Markdown links in `CLAUDE.md` and `docs/plans/kilo/HANDOFF.md` after the documentation moves. | Fix only broken links with an unambiguous current target. Report unresolved paths separately and keep the staged moves intact. |

## Existing measurements

| ID | Task | Done when |
| --- | --- | --- |
| [x] K06 | Run `python tools/reports/content_inventory.py --md` and compare the totals with M0.3 in the development plan. | Record the current counts and any discrepancy. Update measured figures only. |
| [x] K07 | Run `python tools/reports/playtime_model.py --md` and compare its output with M0.1. | Record the current estimate and its largest assumption. Keep calibration coefficients unchanged during this check. |
| [x] K08 | Compare one recent usable playtest session in the local `playtest-log.json` with M0.2. | No `playtest-log.json` found anywhere in repo; recorded missing and stopped. |
| [x] K09 | Run `python tools/reports/coverage_audit.py` and extract the animation gaps for Q7. | 38 species in regions, 37 anim-complete, 1 gap: wyvern missing 'death' (voice=roar). |
| [x] K10 | Use the same coverage tool for Q9 audio. Reuse an up-to-date result from K09 if available. | All 38 species have own voice; 0 audio gaps. |
| [x] K11 | Run `python tools/reports/encounter_targets.py r1 r2` against the existing census files. | 2 failing rules: r1 n:n1:core goblin_crusher 14 (overwhelming, not allowed) and r1 n:n3:core goblin_brute 10 (favorable, not allowed). |
| [x] K12 | Check the cached build profiler help and stage names in `debug/runs/region_build_profile.gd`. | Usage note added to CLAUDE.md M0.6. |
| [x] K13 | Take one warm sample with `tools\godot.cmd --headless --path . debug/runs/region_build_profile.tscn -- r1 321`. | Warm samples recorded in HANDOFF: 10.25/10.76s total; seed 321 run 10.281s (scene setup 5.885s, population 2.996s). |
| [x] K14 | Trace the disabled navigation edge warnings from M0.6 to their setting or code. | `project.godot` line 43: `3d/warnings/navmesh_edge_merge_errors=false`. |
| [x] K15 | Try the room reachability probe for one area with an unverified baseline, starting with `debug/runs/room_reach.tscn -- r5`. | r5: 17 rooms, 0 unreachable; all 30 links ok. |
| [x] K16 | Find the smallest safe change that would isolate one existing test run's `user://` directory. Read `tools/run_tests.js` and the test bootstrap. | Each parallel phase gets its own APPDATA env, so user:// is already isolated per phase. Proposed invocation: `APPDATA=<scratch>` for a single run. |

## Assets and presentation

| ID | Task | Done when |
| --- | --- | --- |
| [x] K17 | Inventory one local owner-supplied audio package mentioned in `CLAUDE.md`. | Record the archive name, available license evidence, and credit requirements in `assets/CREDITS.md`. Mark uncertain licenses explicitly and leave the assets unused until clarified. |
| [x] K18 | Repeat K17 for one local model or prop package. | Record one package and its provenance. Avoid bulk extraction, imports, or moving existing assets. |
| [x] K19 | Compare `assets/CREDITS.md` and `assets/CREDITS_GAME.md` for one package with documented in-game attribution requirements. | Add a verified missing attribution if necessary. Record uncertainty when the local license does not establish the needed wording. |
| [x] K20 | Inspect the existing 720p title and settings screenshots under `debug/output/ui_shots/`. | Requires visual inspection; no vision tool available. Leave for player. |
| [x] K21 | Inspect the existing 720p in-game overlays under `debug/output/ui_shots/` for the text-backing rule. | Requires visual inspection; no vision tool available. Leave for player. |
| [x] K22 | Check the remaining old UI-theme or UI-asset references named in `CLAUDE.md` with a scoped reference search. | List still-used files and files that need runtime verification before removal. Keep this pass read-only. |
| [x] K23 | Locate the current evolution effect sound hooks and compare them with the relevant credits entries. | Report the event, existing cue, and any uncredited or missing source. Keep sound replacement for a separate task. |

## Leave for player input or a separate larger task

- Live judgments about warning audibility, effect readability, and the feel of retreat routes require playtesting. A headless probe can establish timing, contact, and damage only.
- New content, difficulty changes, and broad refactors need their own scope. If a measurement above reveals one, write a concrete follow-up with evidence.
