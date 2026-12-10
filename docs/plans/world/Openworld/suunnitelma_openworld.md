# Open-world outdoor plan (Skyrim-like)

## Goal
Expand the outdoor area (r6) into a streamed open world while reusing existing SDF terrain, ecology, and territory systems.

## High-level
- World scale: multi-km terrain via chunked SDF.
- Streaming: load/unload by distance, cached geometry.
- POIs: caves, villages, camps, ruins from data.
- Factions/ecology: territory per biome, dynamic spawns.
- Fast travel: discovered landmarks only.
- Quests: outdoor objectives via existing quest system.
- Performance: <11s cold per chunk.

## Lower-level implementation
1. Chunk system: `world/outdoor_chunk.gd` + `core/region_manager.gd`.
2. Terrain: reuse CaveSDF with outdoor params, cache per chunk.
3. Streaming: player distance checks, priority queue.
4. Data: `data/outdoor_chunks.json`, validated in DataDB.
5. Vegetation: per-chunk MultiMesh, LOD by distance.
6. POIs: spawn from outdoor_life.json per chunk.
7. Encounters: territory per chunk, ecology spawns.
8. Fast travel: discovered landmarks, map UI.
9. Quests: outdoor quest types, existing conditions.
10. Save/load: chunk state in WorldState.flags.
11. Performance: profile with region_build_profile.
12. Tests: test_outdoor_streaming.gd, room_reach per chunk.
13. Rollout: Phase 1 2x2 grid, Phase 2 4x4, Phase 3 fast travel + quests.

## Acceptance criteria
- Player can walk continuously across 4 chunks without loading screens.
- No memory leaks after 10 min of wandering.
- Encounter census passes for each biome.
- Room reachability 100% for POI interiors.
- Cold load per chunk < 11s.

## Risks
- SDF terrain at scale may exceed memory; mitigate with chunk size limits and caching.
- Streaming hitches; mitigate with background loading thread.
- Ecology spawn density; reuse existing population caps.

## Dependencies
- M0.6 cached build profiler (done).
- Existing Region/WorldState/Quests systems.
- outdoor_life.json schema.

## Phase 1 terrain prototype

A standalone playable 2x2 preview uses 64 m tiles and the current outdoor height sampler. Tiles share the same sampling lattice and stream their visual mesh and collision together. The near tile builds before the player spawns. Neighboring tiles are built in short main-thread slices, starting with the nearest tile. A wider unload distance avoids repeated unloads at the preload boundary.

The prototype regenerates unloaded terrain, trees, and grass deterministically. Tree trunks and roots are installed with the tile. Tree and grass batches reuse the existing outdoor meshes. The preview spawns its first authored discovery from `data/outdoor_chunks.json`. Its stable ID is recorded in a preview-only WorldState file, so rebuilding a tile or relaunching the scene keeps the discovery. The first authored encounter uses the current enemy controller in a clearing with a bounded defense radius. A nearby encounter stays loaded even when its home tile would normally unload. The preview save remembers remaining health on unload or exit and records defeat immediately. Terrain tiles now share a navigation lattice, with clearance around cylindrical obstacles such as tree roots and site collision. Navigation regions join across seams and leave the map when their tiles unload. Each tile publishes a separate navigation region for each of the three existing enemy size classes. Clearance comes from the same deterministic tree placements and authored collision radii, including obstacles across a seam. The regular enemy controller selects its size map. Ecology and a disk geometry cache are future work.

The ten-minute scripted run used the 2x2 preview at 1920×1200 with VSync. It recorded 122 tile loads and 121 unloads with terrain ready at the player position on every frame. Frame times were 17.71 ms at p95 and 18.40 ms at p99. Four frames exceeded 33 ms and the slowest was 67.62 ms. With one tile loaded at the same lap checkpoint, the node count stayed at 239 and reported video memory stayed at 256.79 MiB. Godot's tracked memory rose from 152.83 to 155.61 MiB and held at that level for the last three comparable samples. The probe retained its frame samples in memory. Godot reported resource leaks on shutdown. Repeat the measurement for 4x4 before closing the memory and scaling acceptance criteria.

Launch the standalone preview from the project root with `tools/godot.cmd --path . debug/open_world_preview.tscn`.

## Phase 1 checklist
- [x] Stream terrain mesh and collision in the preview (`world/outdoor_chunk_grid.gd`)
- [ ] Implement region_manager.gd
- [x] Add an authored-site schema and first definition in outdoor_chunks.json
- [x] Validate authored site fields, positions and model roles in DataDB
- [x] Stream around the normal player controller in the preview
- [x] Deterministic vegetation and tree collision per preview tile
- [x] Stream the first authored discovery with its tile and persist its stable ID
- [x] Verify wider-agent routing across seams, obstacle clearance, and navigation unload/reload for all three maps
- [x] Verify diagonal collision, reversal, and unload/reload (`tests/fast/test_outdoor_chunk_grid.gd`)
- [x] Measure frame time and memory for ten minutes in the 2x2 preview

## First playable-world phase

The normal campaign streams the existing strip's terrain visuals and vegetation batches at separate ranges. The unload margin sits one chunk beyond the load margin. Each vegetation layout is generated once from the existing seed sequence and each batch is recreated from those positions. Terrain collision stays resident for simulated actors, persistent items, and region navigation baking. The strip builds that collision from vertex data without allocating a render mesh for every chunk. Streaming preserves the existing strip dimensions, campaign data, and save format.

The route through the join has shared terrain and path shading, matching grass placement rules, and a short terrain overlap built into the collision and visual geometry. The road depression eases in across the join. The campaign regression checks collision across the join, shared material, visual unload and reload, deterministic vegetation, and ground held for distant actors.

A 90-second 1280×720 scripted campaign run, after one warm-up lap, measured p95 at 19.25 ms, p99 at 21.15 ms, and a 78.83 ms maximum over 5,399 frames. No frame lacked ground or vegetation for the observer's current chunk. Terrain and vegetation both unloaded and reloaded. Reported graphics memory was constant at matching lap checkpoints. The contiguous view distance can legitimately keep all 20 terrain visuals resident at the strip's midpoint. Longer routes still need profiling.

- [x] Stream the playable strip's terrain visuals and vegetation.
- [x] Join the existing terrain and use continuous route shading.
- [x] Fix shutdown leaks from animation donors, run-state signal ownership, and the cursor texture. Verify with a verbose windowed campaign shutdown.
- [ ] Integrate streamed clearance maps with the existing campaign navigation at both ends of the strip.
- [ ] Define offscreen actor and item grounding before streaming campaign collision.
- [ ] Profile longer routes and track retained resources separately from the heightfield and placement data.
