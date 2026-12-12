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

## Direction after your answer

The simulation plays worse than you, so it **should** show levelling as hard. The earlier "1.5 times the need, without farming" rule is dropped.
What is wanted is a better way to level up, not easier fights.

**Not counted above: the dens' rounds.** A den sends one creature at a time to walk its rooms (every 35 s, 14 s when wary).
Those are chances to sneak on a lone target. After two losses while it is roused it sends squads of three instead, until it forgets
(6 game hours, about 5 minutes).

Candidate ways to level up, for you to choose:

1. **Kills you set up count.** Today a creature killed by another creature gives nothing. Give experience when you lured or wounded it.
2. **A bonus for silent kills.** Today an unaware kill is worth the same as any other.
3. **Pull one out.** A thrown stone draws only the nearest creature from a group.
4. **A large one-time bonus for the first kill of each species.**

Recommended: 1, 2 and 3. They reward playing well and leave open fights as hard as they are.
