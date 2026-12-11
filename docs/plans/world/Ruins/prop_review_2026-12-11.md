# Dwarf city (r4): prop and layout review, 11.12.2026

Status: **steps 1 to 3 implemented 11.12.2026 (not play-tested); steps 4 to 6 wait for approval.** Section 1 describes the city as it was before the changes.

Basis: the placement code (`world/city/dwarf_city.gd`, `dwarf_masonry.gd`, `world/ruin_vault.gd`), room data (`data/spaces.json`), screenshots from all 18 room entrances, a top-down cutaway and close-ups. Screenshots used extra light and no enemies, so the real game is darker. I did not walk the city in play.

## Summary

The five big buildings read as architecture. The space between and inside them does not read as a city:

1. Two focal points are broken: the sanctuary's front door is blocked, and the throne is hidden.
2. One statue model appears 24 times.
3. Several decorations are placed by random numbers or arithmetic, not by hand.
4. Most ordinary rooms are nearly empty, even where their description names specific things.
5. There is almost nothing for daily life: no seats, no trade, no records, no storage.

There are no noticeboards or signboards in r4. The nearest equivalents are the seven history carvings and six decorative friezes, reviewed below.

## 1. Issues

### A. Broken (fix first)

| # | What | Why it is wrong |
|---|---|---|
| A1 | **A decorative frieze stands in the sanctuary's front door** (at 9.5, -57.8). Collision rays across the door are blocked for most of its width. | The city's most sacred entrance, at the end of the Procession Way and framed by two guardians, is walled off by an automatically placed panel. Side doors still give access. |
| A2 | **The throne stands behind a pillar**, off to one side of the throne hall. | The hall's long axis ends in a plain back door. A ruler's seat is the one thing every visitor was meant to see on entering. |
| A3 | **"Scratches by the way out"** is about 70 m from the way out, near the North Walk. | The carving shows people leaving. It only makes sense on the route they left by. |

### B. The statue (`guardian_statue`): 24 appearances

| Place | Now | Verdict |
|---|---|---|
| Gate | 3: standing, fallen, bust over the arch | Standing and fallen are good defence storytelling. The bust is a third copy in the same view. |
| Courtyard | 4: two standing, one fallen, one giant head | The three figures matter. The giant head belongs to a statue far larger than any that exists here. All three figures are identical, although the carving says the third has no face. |
| Throne hall | 5: two inside, two busts on the front towers, one head | Heaviest misuse. Nothing here is specific to a ruler. |
| Workshop | 7: gallery statue, one on a stand, two partial, two heads on tables, one head on the floor | Unfinished figures are the best storytelling in the city. The gallery statue and extra heads dilute it. |
| Sanctuary | 2 at the door | Same pair again, where religion should look different from defence. |
| Vault | 3: two turning statues, one behind the chest | The turning pair is the puzzle. The third competes with it. |

Two further problems:
- **Giant heads** (courtyard, throne hall, workshop) read as one effect repeated three times.
- **Puzzle clue:** the vault puzzle relies on "guardians face whoever comes". The throne hall pair faces each other, which teaches the opposite.

### C. Placed by rule rather than by use

| # | What | Why it is wrong |
|---|---|---|
| C1 | Six friezes: one per chosen cave, at a fixed angle, wherever that hits rock. | No relation to doors, roads or rooms. This causes A1. |
| C2 | Lone pillars: a 7 % chance per step along every passage. | A pillar that holds nothing and marks nothing is noise. One by the First Square pool fills the view on entry. |
| C3 | Broken paving scattered along all 30 passages and around every building. | Paving is the best navigation cue available, but side ways get it too. The courtyard looks like confetti, and elsewhere flags look like stepping stones going nowhere. |
| C4 | Kerb blocks with a 50 % chance beside roads. | Half a kerb at random does not read as a road edge. |
| C5 | Three identical round pools (First Square, Carvers' Yard, Still Pool). | Only Still Pool has a reason ("water was drawn here"). The other two read as copies, and one sits on the main crossroads. |

### D. Rooms that do not show what they describe

| Room | Description promises | What is there |
|---|---|---|
| Gate Quarter | footings of the first houses, tool marks | a few small rubble piles |
| Road Fork | a standing carving, rubbed bare | no carving |
| Carvers' Yard | a half-dressed wall face, guide lines | a pool |
| North Walk | a watch post, a kerb line | a few flags |
| Outer Steps | blocks the size of a cart, a drain | pebble-sized rubble, no steps |
| Far Store | shelf holes, a dry store | empty floor, one cache |
| Procession Way | two rows of kerbs to the highest roof | broken scatter |
| Throne Hall | banners in rags | none (added in step 3) |
| Workshop | chisels in a row | none |

### E. Inside the buildings

- **Treasure house:** a pedestal, a jar and an urn, alone in three corners. This is the clearest case of corner filling.
- **Workshop:** the two anvils are at opposite ends, one by the front door and away from the forge. Barrels stand by the front wall with no job. A bare strip without flagstones runs in front of the figure stands and looks unfinished.
- **Sanctuary:** six sarcophagi in mirrored pairs, with jar and urn alternating. It reads as copy and paste and as a crypt, with no place for the living.
- **Courtyard:** pillar ring, four tall pillars, three broken ones, a toppled column, a giant head, a fallen statue and wall remains, with no sign of what people did there.

### F. Navigation

- Two bridges near the North Walk lie side by side, one running along the water for 23 m. It is unclear which to take or why both exist.
- The main road, side roads and untravelled ways look alike (C3).

## 2. Reorganization plan

Rules: stone furniture, tattered banners allowed (user, 11.12.), no fires or light, no built rock formations. Each group tells one activity and sits where that activity would happen. Kit pieces are used in groups, never singly. Stone bench, open chest and stone staircase are already in the kit and unused.

| Activity | Place | Content |
|---|---|---|
| Defence | **Gate** | Keep the standing and fallen guardians. Inside the arch, an arms check: stone table, bench, two open chests, next to the gate carving ("no stranger passes armed"). |
| Defence | **North Walk** | Watch post: bench and cold brazier at a low continuous parapet facing the water. |
| Travel | **First Square** | Remove the pool. A stone water trough, two benches and a waymarker pillar where the roads split. |
| Travel | **Road Fork** | Move the way-out carving here, facing the road, with a bench. Matches "travellers touched the stone on their way out". |
| Everyday life | **Gate Quarter** | Three low house outlines. Each has its own table, bench, jar and hearth, with one house collapsed over its contents. |
| Everyday life | **Still Pool** | Jars and urns grouped at one point of the rim, one tipped over, a bench. |
| Commerce | **Courtyard** | A market row along one side of the road: stone counters with jars and barrels behind, one counter with a weighing bowl. Fountain stays, centre stays clear. |
| Crafting | **Carvers' Yard** | Remove the pool. One dressed wall face with a frieze, rough blocks, a half-carved column, a work table. |
| Crafting | **Workshop** | One line of work along the wall: blank block, rough figure, head on a table, finished figure by the door. Both anvils and the barrels (quenching) around the forge. Complete the floor. |
| Storage | **Far Store** | Rows of barrels and jars with clear gaps where more once stood, an empty open chest. |
| Travel | **Outer Steps** | Broken stone staircase with large fallen blocks across its foot. |
| Administration | **Throne Hall** | Seat on the main axis, move the back door aside. Clerk's table, bench and record chest along one wall. Empty guardian plinths: the guardians left to do their duty. |
| Administration | **Treasure house** | Counting room: table and bench facing the door, chests in a row behind, pedestal with bowl as scales. |
| Religion | **Procession Way** | Two unbroken kerb rows with paired short pillars leading to the front door. |
| Religion | **Sanctuary** | Clear the door. Benches in rows facing the altar. Keep two sarcophagi beside the altar; move the other four into one burial row near the list of names, with the urns as offerings. |
| Wild edge | **West Hollow, South Reach** | No dwarf props. The absence shows where the city ends. |
| Wild edge | **North Reach** | One frieze only, as the builders' boundary mark. |

### Statue budget: 24 down to 11

| Place | Keep | Replace the rest with |
|---|---|---|
| Gate | 2 | round window over the arch |
| Courtyard | 3 (standing, **faceless**, fallen) | fallen arch stones where the giant head lay |
| Throne hall | 0 | seat on axis, empty plinths, taller pillars on the front towers |
| Workshop | 4 (finished, two partial, one head) | blank blocks and tools on tables |
| Sanctuary | 0 | two empty plinths or tall pillars |
| Vault | 2 (the puzzle) | open chest or pedestal behind the treasure |

The faceless third ruler connects the courtyard to its carving at no asset cost. Every standing guardian left should face the way in.

## 3. Action plan, in priority order

| Step | Work | Effect | Size |
|---|---|---|---|
| 1 | Clear the sanctuary door; put the throne on axis; move the way-out carving (A1 to A3). Add a test that no doorway is blocked. | Fixes broken focal points | small |
| 2 | Replace the random friezes, pillars, kerbs and paving with hand-placed lists; paving on the three main roads only, side ways thin out (C1 to C4, F). | Readable routes | medium |
| 3 | Statue budget and faceless ruler. | Removes the repetition | medium |
| 4 | Fill the empty rooms: Gate Quarter, Far Store, Carvers' Yard, North Walk, Outer Steps (D). | The city gains daily life | large |
| 5 | Regroup the building interiors and add the market (E). | Buildings show their function | medium |
| 6 | Pools, the double bridge, and room texts that still do not match. | Polish | small, bridge medium |

After each step: screenshots from the same views, `tests/slow/test_city.gd` and the walk check. Moving the throne hall door and changing bridges affect walking routes and need the most care. City build time is already over budget (11 to 14 s against 11 s), so it should be measured after steps 4 and 5.
