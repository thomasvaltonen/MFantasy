# Implementation order

[The 20-hour development plan](kehityssuunnitelma_20h.md#10-seuranta) and its tracking table determine scope and status. [TEHTAVAT.md](../../TEHTAVAT.md) supplies user priority overrides. CLAUDE.md, docs/plans/kilo/HANDOFF.md, decisions.md, and the linked component plans supply current implementation evidence and constraints. Archived plans, experiments, TODO comments, and idea notes are inputs for the corresponding work package.

| Order | Remaining packages | Dependencies and gates |
|---|---|---|
| 1 | M3.2 finish verification, M3.1 inventory, then M3.3 first encounter | Preserve the verified branch baseline. Compare forms in one existing encounter before widening the work. Live feedback is still due for M3.2. |
| 2 | M0.5 open route coverage and M0.6 open navigation and performance checks | Previously deferred standalone bot and warning work stays deferred. Resume those checks where they unblock a later package. Measure against the revised 11-second budget. M0.1 to M0.4 and M0.7 are recorded complete. |
| 3 | M1.1, M1.3 to M1.5, and M1.7, then M1b.1 to M1b.5 | Establish remaining first-act mechanics before the first-hour quality pass. Reconcile existing implementations before opening new work. M1.6 waits for first-area approval. |
| 4 | M2.1, then M2.2 to M2.9 | Finish M1b, stage the first area, and obtain approval before rolling out expansion. Keep the user task-list expansion ahead of F8 work. |
| 5 | Remaining M3.2 and M3.3, then M3.4, M3.6 and M3.7 | Verify a first-area implementation before rollout. Resolve item tier placement through the plan. Validate progression routes against mechanics already in place. M3.5 waits for the user's playtest. This track can advance independently of the M2 approval. |
| 6 | M4.1, then M4.2 to M4.8 | M4.1 awaits the player's existing build feedback. Progress depends on M3.2 and applicable M2 work. Verify M4.4 after the M3.3 access check. |
| 7 | M5.1 to M5.5, then M6.1 to M6.6, M7.1 to M7.3, M8.1 to M8.5 | Complete preceding milestone exits and acquire missing assets from section 7. M6 also depends on M3. Apply the decision gates in section 8. |
| 8 | M9.1 to M9.12 | Run end-to-end checks after M8. Run the full suite from a committed snapshot at the authorized release stage. The naming decision and the player's full playthrough remain external gates. |

Q1 to Q14 are ongoing acceptance criteria alongside each milestone. Thread their work into the relevant playable slice, then reassess the quality card. Carry independent implementation forward while a player check, approval, or asset is pending.
