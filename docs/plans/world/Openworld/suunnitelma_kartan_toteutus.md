# Open-world map implementation plan

**Status** · Planned on 9 December 2026

**First playable milestone** · One loop integrated into the campaign, with two distinct routes between the same junctions.

The map brief is `suunnitelma_kartta.txt` and the visual reference is `suunnitelm_kartta (kuva).jpeg` in this directory. The earlier prototype and its measurements are recorded in `suunnitelma_openworld.md`. This plan takes the map from concept to campaign and defines the order in which the outstanding systems are integrated.

## 1. Translate the map into playable geography

Author a metric layout from the drawing. Preserve the relative placement of the major landmarks, the branching route network, and the natural boundaries that make each crossing matter. Use the picture to decide where the player gains a view, loses it, and can recognize the next junction. Keep individual sight lines, slopes, and walking distances adjustable until the graybox plays well.

| Map feature | Implementation |
| --- | --- |
| Central route network | Use it as the first connected surface expansion. Author a primary route and a secondary route that rejoin, with a readable approach from the current campaign. |
| Water and enclosed terrain | Define where travel is possible through terrain, clear crossings, and elevation. Put crossings in the route graph so blocking one has an observable consequence for both players and agents. |
| Elevated landmarks and distant silhouettes | Reserve views at key junctions. Build distant terrain at coarse detail from the same world layout, with reduced collision and simulation work in the distance. |
| Entrances to separate interiors | Author a surface anchor and use the existing paired transition system for spaces with overhangs or multiple floors. Keep the outside approach and the return direction navigable. |
| Larger built-up spaces | Establish the street layout, outer silhouette, and approach first. Population, activity schedules, interiors, and quest content follow in separate playable increments. |

The first loop starts at a stable junction on the current playable route, branches into two recognizable paths, and returns at a second junction. Give the primary route clear orientation cues. Give the secondary route a different choice about exposure, effort, or time. Place one modest reason to explore on each route and reuse an existing interaction and encounter pattern. A route may be safer in some situations, depending on the encounter and approach.

Start with approximately **two to four minutes of ordinary movement** around the loop, excluding fights and stops. That is a graybox target. Record distances and walk times using the same baseline player state for both branches and adjust after live feedback. Set the full world footprint from those measurements. The drawing supplies relative geography and leaves its scale open.

## 2. Campaign baseline and integration boundaries

- [OutdoorChunkGrid](../../../../world/outdoor_chunk_grid.gd) proves ground and navigation streaming in a 2×2 preview using 64 m tiles and a 2 m terrain lattice. It loads terrain 24 m away and retains it within 36 m. It also owns preview navigation maps, discovery instances, and encounter instances. Those constants and ownership boundaries need review before campaign reuse.
- [ForestRoute](../../../../world/forest_route.gd) already streams visual terrain and vegetation on the playable route. The campaign keeps terrain collision for distant actors and persistent items. Its authored join, ground material, and physical tree roots belong to the existing campaign and are acceptance fixtures for the expansion.
- [Region](../../../../world/region.gd) owns the playable area, navigation maps, and authored content. [World](../../../../world/world.gd) owns entry, travel, the player, and the HUD. Attach the first loop to the outdoor Region and extend its existing ground queries. Introduce a separate region manager only if multiple independently managed surface regions become necessary.
- [WorldState](../../../../core/world_state.gd), `GameState`, `Ecosystem`, and the existing quest and condition systems remain authoritative for persistence, clock, and progression. The preview save is reserved for the preview. The current campaign checkpoint and continue rules apply to the expansion.

## 3. Layout data and authoring

Use one campaign world coordinate system in metres. Keep existing world positions, region IDs, and transitions compatible with current saves. Place the new layout relative to a stable, recorded campaign anchor. Use a single world origin for the tile lattice, so integer tile coordinates continue correctly at zero and in negative coordinates. Geography and routes come from authored data. A seed supplies repeatable local variation within the authored boundaries.

Extend the validated outdoor layout data once the graybox establishes the minimum fields. Keep these ownership rules:

| Data | Ownership and checks |
| --- | --- |
| Surface bounds, elevation controls, biome boundaries, and exclusions | One versioned campaign layout. Validate bounds, overlap, finite values, and the seam with existing terrain. |
| Route graph | Stable junction and edge IDs, path control points, and intentional access rules. Validate connectivity, direction, required crossings, and a return route for every open branch. |
| Landmarks, portals, and encounter anchors | Stable IDs, world positions, footprint, and existing condition references where applicable. Validate references, clearance, and tile ownership. Assign exactly one owner tile and allow adjacent tiles to read the footprint for seam checks. |
| Generated placement and mesh data | Derived from layout revision, seed, and tile coordinate. Digests or caches are regenerable. Persistent discoveries, inventory, actor outcomes, and quest changes live in `WorldState`. |

Build an overhead debug view and a route validation report from the same data used by the game. Print edge length, walk time, steep sections, collision breaks, and reference errors. Use a graybox pass to choose control points. If a location needs a later move, create an explicit migration or keep the stable anchor. Follow the existing authoring and regeneration tools for any affected generated area data.

## 4. Terrain and map boundaries

1. **Generate a heightfield for the surface.** Share the terrain sampling and mesh construction work that is already proved in the prototype. Combine low-frequency authored elevation and route profiles with deterministic local variation. Reuse SDF generation for existing underground spaces and localized features that require genuinely layered geometry.
2. **Generate visual and physical surfaces from the same samples.** Adjacent tiles share exact border vertices and enough neighbour samples for consistent normals, materials, route widths, and obstacle clearance. Handle the campaign join with the shared ground sampler and existing material and overlap approach. Retain one owner for each overlap surface and verify there is solid ground without duplicate collision faces.
3. **Keep the playable route readable.** Stamp the route and crossing approaches before placing foliage and props. Use the existing shared tree-root shapes at their rendered transforms. Include steep root faces, cliffs, and structural obstacles in navigation checks. Allow walkable root slopes where the actual movement rules allow them.
4. **Control what is visible at distance.** Use the terrain profile to build coarse distant silhouettes and use the existing vegetation batching and visibility rules close up. Profile terrain, vegetation, lights, and shadows separately. Use the terrain itself and the authored limits to signal inaccessible edges.
5. **Validate crossings and portals as connections.** Align landings, joins, and the return side. Test hillsides, water edges, and stacked surfaces with actual collision probes. Use the existing water and transition rules before introducing any new traversal mechanic.

## 5. Streaming, navigation, and state lifecycle

Use one streaming owner per surface tile. Reuse the preview’s tile logic through the campaign entry point. Keep test-only setup and preview maps out of that entry point.

| Phase | Behaviour |
| --- | --- |
| Request | Rank current ground, expected movement, crossings, and spawn or arrival tiles ahead of distant presentation. Size the preload margin from tested movement and worst observed ready time. Add a wider retention margin to avoid rebuilding during reversals. |
| Build | Prepare deterministic data in slices. Build collision and visual geometry from one payload. Move measured CPU bottlenecks to workers only when useful, with scene, physics, and navigation changes on the main thread. |
| Publish | Require solid terrain and authored blockers before giving the player control at entry or arrival. Publish navigation to the Region’s existing size-class maps. Wait for navigation synchronization before those routes are used. Foliage and other presentation can arrive after ground readiness. |
| Retain | Retain collision under the player, along probable landings, and while active interactions, supported items, or nearby encounters depend on it. Let a nearby pursuing actor cross a tile boundary without losing the floor or getting duplicated. |
| Retire | Write durable changes to the owning state, withdraw routes, and remove materialized nodes. Release navigation and physics resources as well as render nodes. Discard stale build results after reversal, region exit, or a revision change. |

### Navigation at campaign seams

Use `Region.NAV_CLASSES` for all three existing clearance sizes and avoid allocating a separate set of maps for the attached campaign tiles. Define one owner for mesh coverage at each legacy-to-streamed boundary. Keep the legacy navigation and its existing fallback in service until a replacement route is ready. Derive build borders and obstacle treatment from actual collision, with neighbours contributing their clearance even while unloaded.

The seam fixture must check start and destination, the final path point, and physical traversal. Cover both directions of the join, curves, a diagonal tile seam, a clearance-limited passage, and ordinary ledges. Verify two differently sized agents reach the proper end of a shared route and that the larger agent chooses its viable path at a narrow passage. An unloaded or unsynchronized tile is a temporary route constraint. Agents can hold, repath, or finish a local movement while it becomes available, according to existing behaviour.

### Offscreen actors, items, and saves

Introduce distance-based simulation only where it is necessary to retire campaign collision safely. Keep live physics for visible or engaged actors and maintain coarse state for distant actors through the existing ecosystem. Going out of range saves the live outcome before a record becomes abstract. Returning materializes the same record only once, at a valid position when its terrain and collision are ready. Advance offscreen ecology from the last simulated time. Avoid running abstract and live updates for the same actor or time span.

Persist a materialized actor under its existing owner ID and retain legitimate changes such as injury, defeat, or a moved item. Keep the current active population limits and encounter behaviour. Retain nearby encounter tiles while a fight or return to an anchor requires them. Put the final positions of settled dropped items into the current item state. For airborne or actively moved items, retain support until they settle or transfer them with an explicit suspended state. Test an item dropped at a seam, return after unload, death and checkpoint restore, and a simultaneous state change during retirement.

Keep map discoveries attached to authored IDs. Extend the existing exploration map from the authored layout and actual revealed data. Keep unexplored connections hidden, and preserve the map’s readability at 720p. Fast travel can be evaluated after the loop is live-tested and road travel and discovery rules are stable.

## 6. Milestones and exit checks

| Milestone | Work | Evidence to advance |
| --- | --- | --- |
| A · Layout and baseline | Place the loop, junctions, sight lines, and the campaign anchor. Capture the current campaign route and frame-time baseline with fixed settings. | Both paths are continuous in the debug view. Measured distances, grade, and route anchors are recorded. The layout can be regenerated from its data. |
| B · Campaign graybox | Attach the minimum two-dimensional set of tiles to the existing Region. Stream visuals and use stable collision wherever the current campaign still requires it. Walk both paths and their return. | No missing ground, collision snags, or loading screens at surface seams. The usual campaign entry, exit, and continue positions still work. |
| C · Navigation and lifecycle | Join the existing maps to the new tile maps, then stream collision where the actor and item lifecycle is covered. Enable one existing encounter pattern and one discoverable interaction for the loop. | Repeat traversal and fixture pursuit in both directions. IDs and outcomes survive eviction, return, and reload. The same saved position resolves to a supported surface. |
| D · First live play review | Add enough materials, sight cues, and interactions for meaningful route choice. Run the sustained benchmark and gather feedback on travel and orientation. | The player can find the loop by sight and distinguish the branches. Record walk times, backtracking, and live movement feedback before changing the scale. |
| E · Cohesive expansion | Add one adjacent part of the map at a time. Establish connections and silhouette before detailed spaces. Build dense hubs by district, starting with the existing campaign connections. | Each addition has a meaningful route or gameplay reason, a verified return path, and a comparable performance and persistence run. |

### Performance and verification

The existing 720p scripted campaign traversal recorded **19.25 ms p95, 21.15 ms p99, and a 78.83 ms worst frame** over 90 seconds. That is a strip baseline. The ten-minute preview recorded **17.71 ms p95 and 18.40 ms p99 at 1920×1200** under a different workload. Reproduce the baseline and record hardware, resolution, VSync, seed, route, actor counts, and cache state before comparing. Record startup time separately from the time an asynchronously requested tile takes to become safe to enter.

- Use a 90-second comparison and a ten-minute repeat for the first campaign loop. Include a cold entry, warmed laps, fast traversal, a reversal at the preload boundary, and return after a far tile retires. Use matching lap positions for memory and resource comparisons.
- As initial 720p working budgets, aim for **p95 at or below 20 ms** and **p99 at or below 25 ms** on the reference run. Count frames above 33 ms and tie recurring stalls to the build or publish stage that caused them. Stable frame times at a single observation point are insufficient for a streaming check.
- Require zero missing ground under the player, zero lost or duplicated durable records, and successful shutdown without leaked resources. Track active chunks, pinned chunks, actor and item counts, navigation regions, tracked memory, and video memory after comparable warmed laps. Establish a high-water mark with a larger route before promising the final map scale.
- Profile main-thread geometry publication and navigation synchronization before adding workers or a disk cache. If generating terrain repeatedly is the measured bottleneck, use an evictable cache keyed by layout revision, seed, tile coordinate, and generator version. Cache writes should be atomic and incomplete caches should regenerate. Keep saves independent of the cache.
- Keep a focused seam and persistence regression. Run Godot import and the smallest relevant test during implementation. Run scripted campaign probes for traversal and performance, and keep the user’s live review for movement feel, pacing, and orientation. The full suite and export follow the project’s existing rules.

### First implementation package

1. Author the campaign anchor and the two-path graybox in outdoor layout data. Add route validation and record distances before building art or gameplay content.
2. Adapt `OutdoorChunkGrid` to an authored campaign footprint attached to the existing Region. Reuse the current heightfield code and finish one legacy-to-chunk ground seam while keeping the current route playable.
3. Verify both directions at that seam, then bring the two branches to a common junction. Instrument tile build, commit, navigation readiness, and retirement.
4. Implement the navigation seam and offscreen handoff in separate changes, each with a documented readiness condition and rollback boundary. Use the campaign’s original route at the authored connection until the new branch is verified.

Final distances, the total surface size, the order of later additions, and dense hub interiors remain design decisions after the first loop. The working targets in this plan can be adjusted when measurements or the user’s playtest support it.
