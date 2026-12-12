# Plan: winnable encounters at every stage (12.12.2026)

Status: **waiting for Thomas's review.** Nothing in the game has been changed for this plan.

## The problem

A creature the player can beat alone (a Slag Spider, an Armoured Skeleton) is no use if it is only ever met in a bunch.
So the unit we judge is the **whole fight that starts at a spot**: who really joins, when, and how many attack at once.

## What the first area shows today

One measurement run in the game (Dark Passages, one seed, open fight, starting goblin at level 15):

- 28 spots measured. 20 are overwhelming, 1 challenging, 7 favorable.
- A lone Slag Spider is challenging, but the two other Slag Spider spots are pairs and both are overwhelming.
- No Armoured Skeleton spot is a solo fight: it arrives with two Rattling Skeletons or a group, and is overwhelming.
- Magma Geckos: every spot pulls four of them plus the Elder, sometimes a skeleton too.
- The existing target check passes 8/8 anyway, because it only asks for 8 beatable wanderers. It does not catch this problem.

These are rough numbers: the simulated goblin stands still and trades blows (see "Making the measurement honest").

## Stages (please correct these)

| Stage | Player | Where | Should be beatable |
|---|---|---|---|
| S1 first steps | starting goblin L1–5 | Dark Passages near the start | the weakest creatures, one at a time |
| S2 growing | starting goblin L6–14 | Dark Passages | any normal creature alone |
| S3 before evolving | starting goblin L15–20 | Dark Passages, near end of Glowing Shafts | a pair of weak creatures; with sneaking, a patrol |
| S4 first evolution | Brute / Shadow / Spore | Glowing Shafts | patrols and pairs; a small nest from its edge |
| S5 second evolution | tier 2 forms | Crystal Deep, Silent Cleft, forest road | a whole small nest; the edge of a stronghold |
| S6 third evolution | tier 3 forms | The Mad Tower, strongholds, deep outer world | stronghold cores and leaders |

S3–S6 follow the ladder you set on 6.12. S1, S2 and where each later stage takes place are my proposal.
Giants stay unbeatable until the end.

## Pass rules per stage

"Beatable" = the existing classes *favorable* (wins at least 85% and keeps 40% health) or *challenging* (wins at least half).

1. **Solo first.** Every species a stage is meant to fight can be met alone at least twice in that stage's area.
2. **No chain pull.** A spot that is meant to be a solo fight stays one creature, including neighbors drawn by noise and alarms.
3. **Group size.** At most 1 attacker at once in S1–S2, 2 in S3, then it grows with the forms. Sneaking may buy one step up.
4. **The way forward.** On the route from an area's entrance to its exit, no fight that is *dangerous* or *overwhelming* is forced on you.
   There is a way around it, or you can sneak past.
5. **Enough to grow on.** The beatable fights give enough experience to reach the next stage without clearing any nest.
6. **A way out.** From every dangerous spot you can run and lose your chasers.
7. **Allowed to be too strong:** nest cores, strongholds, tribe halls, giants. They need a visible warning before the alarm.

## Making the measurement honest (first work, tool only)

The tools exist (`tools/reports/encounter_census.js`, open and sneak modes; `core/encounter.gd`). They have gaps:

- There are no profiles for levels 1, 5 and 10. S1 and S2 are not measured at all today.
- The simulation knows health, damage and attack rhythm only. It ignores the Armoured Skeleton's shield, charges,
  calls for help, Rattling Skeletons getting back up, webs, burning ground, dodging and the player's skills.
  I would add the ones that change the result: shield, reassemble, ground effects and dodge.
- Forced or optional is not recorded. I would mark each spot by its distance from the walked route (`route_census`).
- Escape is not measured. I would add a run: the simulated player flees and we record whether the chase ends.
- The outer world has no spots in the census yet (its encounters are in `openworld.json`).
- Three seeds per area instead of one, and the worst seed counts.

**Calibration (needs you, about 15 minutes).** I give you five named spots rated favorable to overwhelming. You fight them
and tell me which felt winnable. I then tune the simulation's hit and dodge chances to match you, before any game data changes.

## How failures get fixed

Data only, no creature names in code (`data/CLAUDE.md`). In this order, cheapest and least visible first:

1. Spread out: move wanderer homes and routes so their circles stop overlapping (`tools/gen_regions.js`, `spaces.json`).
2. Split or shrink groups (`data/organization.json` groups).
3. Calm the chain: how many a nest sends out, when the whole nest wakes, how far kin hear.
4. Change which species lives where (the strong ones move deeper).
5. Only if a species fails even alone: its health or damage (`monsters.json`). This affects every area, so I ask first.

Each fix is re-measured, and the pass rules become an automatic check so later content cannot quietly break them.

## Order of work and your checkpoints

1. Tool fixes and the calibration fights. **You:** play five spots.
2. Dark Passages: report of every spot (before), proposed changes by name. **You:** approve.
3. Apply, measure again, add the check, export. **You:** play it.
4. Same loop for Glowing Shafts, then Crystal Deep and Silent Cleft, The Mad Tower, the outer world.

One full measurement of the first area takes about 6 minutes of computer time per mode.

## Decisions for you (my recommendation first)

1. Should a new goblin ever be forced into a two-creature fight? **No**, pairs start at S3.
2. May *overwhelming* spots sit on the way forward if you can sneak past? **Yes, after S3**; not in S1–S2.
3. Are the stages in the table right, especially which area each evolution is meant for?
