# Can the player keep growing through the whole cave? (12.12.2026)

Status: **for Thomas's review. The game is unchanged.** This replaces the area-by-area view in
`encounters_dark_passages_proposal_2026-12-12.md`, which should not be applied on its own.

## Answer

**Not by fighting in the open, until the third evolution.** The first area does not give enough, and the next areas do not make up for it.

| Stage | Experience the form needs | Beatable on a first visit, whole cave | Of that: Dark Passages / Glowing Shafts / Crystal Deep / Silent Cleft / Mad Tower |
|---|---|---|---|
| Starting goblin | 2000 | about 200 to 560 | 70–100 / 115–144 / 0 / 0 / 0–350 |
| First evolution (Brute) | 4000 | 900 to 2300 | 195–310 / 400–1360 / 0–230 / 80–410 / 0–350 |
| Second evolution (Crusher) | 8000 | 1300 to 2500 | 290–580 / 270–450 / 175–540 / 520–650 / 0–285 |
| Third evolution (Warlord) | 13000 | 18000 to 20000 | plenty |

The ranges cover different levels within the form, and whether a creature that runs away gets caught.
The shadow route is similar, except that its third evolution finds only about 7000 to 9000.

- Played as one campaign, the starting goblin **runs out of new beatable fights at level 10 to 14 of 20**.
- It can still farm: about 450 to 560 experience each time the beatable creatures return (30 game hours, about 25 minutes).
  Reaching level 20 that way takes roughly two to four rounds of waiting.
- **The way forward is closed to an open fighter.** At the moment of arrival, the fights lying on the walk are not beatable:
  Dark Passages 9–10 of 10, Glowing Shafts 5 of 6, Crystal Deep 8 of 8.
- Crystal Deep is almost entirely overwhelming until the third evolution.

## Sneaking does not close the gap

Measured afterwards in the first three areas: the simulated goblin picks creatures off from behind until a fight starts.

| Area | Silent kills before a fight | Creatures killed this way |
|---|---|---|
| Dark Passages | at 16 of 28 spots, 18 in all | Rattling Skeletons, Scratchers, Magma Geckos |
| Glowing Shafts | at 2 of 31 spots | Magma Geckos |
| Crystal Deep | at 2 of 27 spots | Scratchers |

Sneaking is a real help to the starting goblin in the first area (at most several hundred to about 1400 experience),
and almost none after it. The later shortfalls stay as they are.

## How much to trust this

- Simulated fights, one seed. The simulated goblin stands still, never dodges and never uses skills, so real play will do better.
  The table above is for open fights; the sneak results are in their own section.
- Counted: kill experience with its threat bonus, and the first sight of each species.
  Not counted: observations, finds, quests, skills, rare creatures.
- Giants are left out, as they are meant to stay unbeatable until the end. The outer world is not measured.
- Tool: `debug/runs/progression_run.tscn` on the files of `tools/reports/encounter_census.js`.

## Proposed rule

Every stage should find **one and a half times the experience it needs** in beatable fights, in the areas reachable at that stage,
without waiting for creatures to return.

## How to close the gap (in this order)

1. **More fights of one.** Break up groups and pairs and thin the crowded rooms, in all areas at once, so that
   creatures the player can already beat are met alone. Most of the missing experience is standing in groups.
2. **Softer creatures where a stage lands.** Around each area's entrance, keep species the arriving form can beat.
3. **Only then numbers:** experience needed per evolution (`balance.json` `xp_tiers`) or experience per kill.

## Needed from you

1. Is that the right rule (1.5 times, no farming), or should returning creatures be part of the plan?
2. May Crystal Deep and Glowing Shafts lose creatures and group sizes to reach it?
3. Should the starting goblin be expected to sneak, so that open fights need not carry the whole stage?
