# Chasing and smarter enemies (11.12.2026)

Status: analysis and proposals. Nothing here is built yet.

Your rule for every idea: **the player can see or hear why the enemy does what it does.** No hidden causes such as wind or smell you can't know about. Each idea below names its tell.

## 1. What is wrong with the chase now

Measured headless in the starting area: a bot player, 27 enemies, three seeds of 300 s per run. Runs vary, so ranges are given. Limits: the bot can't die and walks a fixed tour, other areas were not measured, and I have not watched it on screen.

| Symptom | Measured |
|---|---|
| Sharp heading changes (over about 35°) | 1.6–2.1 per second of chasing; over half reverse the previous one within 0.6 s |
| Enemies bumping into each other | 13–20 % of chase time |
| Chasing without seeing you | 34–54 % of chase time |
| Hanging around the last-seen spot, doing nothing useful | 3–40 % of chase time, up to 20 s at a stretch |
| Not "seeing" you despite a clear line | 8–15 % of chase time |
| Searching by standing and turning on the spot | about 70 % of search time |
| Chases ended by the territory limit | 33 of 55 |

The old benchmark (`debug/runs/hunt_run.tscn`) reports only 1.5–2.5 % "stuck", because it counts neither jitter nor waiting at the last-seen spot.

### Causes

1. **Dodging each other flips sides (about 55 % of the jerks).** `actors/separation.gd` picks left or right from scratch every frame, with a hard threshold and no memory. A neighbour drifting a few centimetres reverses the push.
2. **Corners (probably most of another 35–40 %, not isolated).** `Enemy._follow_path` makes a small body touch each path corner within 18 cm. A body pushed off line by cause 1 turns back to touch it.
3. **No "I lost you" moment.** In `_tick_chase` a blind chaser walks to the last-seen spot and stays in chase mode. Giving up needs 25 m or more, 8 s unseen and a quiet player. Everyone heads for the exact same point.
4. **One rule for two questions.** "Can I still see you?" during a chase uses the "should I start a fight?" check, with its narrow view cone, temper and territory conditions.
5. **Deaths are ignored mid-fight.** `on_event` returns early for a chasing enemy, except when its leader dies.

Repathing and sight flicker, my first suspects, turned out minor (about 5 % and 1 %). Jerks happen at every distance, not only far away.

## 2. Fixing the chase

| Fix | What changes | What you see |
|---|---|---|
| Pick a side and keep it | The passing side is chosen once and held about 1 s; a follower behind a faster one slows instead of swerving | No more left-right shaking; they queue in narrow places |
| Let corners go | A corner counts as passed once the body is beyond it | Smooth turns |
| Own approach point | Each chaser aims at its own spot around you (straight, left, right, behind the others). Everyone still attacks whenever it can, so this is not attack turn-taking | A group spreads out instead of piling up |
| "Lost you" is an act | On reaching the spot: stop, raise head, call, then each takes a different exit | You see the moment you escaped, and which way not to go |
| Follow your direction | After the last-seen spot, continue the way you were running to the next fork | Doubling back becomes a real trick |
| Chasing eyes | Once chasing, the view is wide and the head turns separately from the body | Only walls, dark and distance break sight |
| Territory edge | At the limit: stop, threaten, back away facing you | It is clear they chose to stop |

## 3. Smarter in general

### Noticing you
- **Glance, check, confirm.** A weak clue turns the head; a stronger one makes it walk over to look; only seeing you starts the fight. Tell: posture and sound at each step.
- **Noticing absence.** A partner that doesn't come back gets looked for. Tell: it calls, waits, then walks the partner's route.
- **Not fooled forever.** The third thrown stone from the same side makes them walk toward the thrower. Tell: it looks along the stone's path before moving.
- **Noticing your work.** An opened chest or a missing carcass puts the owner on guard. Tell: it examines the thing, then patrols around it.

### Reacting to death
- **How they learned of it matters.** Saw it: turns on you. Heard it: comes to the body. Found it later: raises the alarm and moves in pairs for a while.
- **Second death changes the plan.** Survivors stop coming one at a time: they back off, gather, advance together.
- **Fear has a shape.** A shaken enemy steps back and looks for its leader or den before it either runs or returns with others. You can cut off the runner.
- **A silent, unseen kill stays unnoticed** until someone finds the body, so hiding bodies (dragging exists) starts to matter.

### Fighting and memory
- **Hurt ones fall behind the healthy ones.**
- **One lesson per fight.** Roll the same way twice and it aims there the third time. Tell: a short head-tilt and growl when it learns.
- **They hold the exit.** With three or more, one goes to the passage you came from instead of at you.
- **Species dislike each other usefully.** Run through another creature's ground and some chasers stop at the border and face it.

## 4. By species

| Who | Smart thing | Tell and counter |
|---|---|---|
| Rattling Skeleton | Mindless: walks to the last noise, never fears | Easy to lead; its simplicity is the tell |
| Armoured Skeleton | Steps between you and a weaker or casting ally | Shield turns to you; go around |
| Grave Warden | Does not search; goes to the nearest exit and calls | Light column; reach it first or silence it |
| Horned Boneguard | Saves its charge for when you run in a straight line | Lowers its horns; turn a corner |
| Grave Lich | Keeps others between you and itself | Backs away when you close in |
| Scratcher and other spiders | Lost you: freezes with front legs raised, feeling for movement | Stand still while the legs are up |
| Cave Spider, Brood Warden | Webs the passage you are fleeing toward | Spit arcs ahead of you, not at you |
| Golems | Do not give long chase; go back and stand across the doorway | Slow turn: slip past behind |
| Goblins and orcs | A coward runs for help | One visibly breaks away; stop it |
| Imps | Climb to ledges and burn your escape route | Chittering from above before the embers |
| Lizards | Hold still while you face them, close in when you turn | Look back at them |
| Magma Gecko | Burrows toward where you were last seen | The moving mound |
| Frost Wolf, Emerald Bonefang | One holds your attention while another circles | The circling one is visible; keep a wall at your back |
| Ember Bear | Bluff charge before the real one | Stops short and roars; holding your ground is rewarded |
| Fire Stag | Flees through other creatures and stirs them up | A hunting tool for you too |
| The Howler, cursed goblins | Howls at the spot where it lost you; others gather there | Leave before they arrive |
| Village guards | Search behind cover and speak what they are doing | Their lines tell you where they will look |

## 5. Suggested order

All new behaviour goes to the starting area first.

1. **Jitter:** side commitment and the corner rule. Measurable with the figures in section 1.
2. **Losing you:** the "lost you" act, split search, chasing eyes, territory edge.
3. **Death reactions:** during fights, by how they learned of it.
4. **Species tactics for the starting area:** Armoured Skeleton, Grave Warden, Horned Boneguard, Scratcher, Stone Bearer.
