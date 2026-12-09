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

## Phase 1 checklist
- [ ] Implement outdoor_chunk.gd
- [ ] Implement region_manager.gd
- [ ] Add outdoor_chunks.json
- [ ] Add DataDB validation
- [ ] Implement streaming in player
- [ ] Vegetation per chunk
- [ ] POI spawning
- [ ] Test: test_outdoor_streaming.gd
