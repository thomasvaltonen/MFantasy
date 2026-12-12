# Forest route performance prototype (26.11.2026)

Tool: `debug/runs/forest_proto.tscn -- [length_m] [trees_per_100m_chunk] [vis_end_m] [chunk_m]` (windowed; writes `user://forest_proto.txt`).
Setup: 1 km x 120 m terrain strip (2 m grid, chunked), real tree assets (`assets/outdoor_meshy`, `Outdoor._ids("tree")`) as one MultiMesh per species per chunk,
no per-tree collision bodies, sun with shadows (80 m), fog, camera flies the whole route at 25 m/s. GPU: Intel Arc (integrated).

| Setup | Trees | Avg frame | fps | p95 |
|---|---|---|---|---|
| Terrain only | 0 | 1.6 ms | 626 | 1.9 ms |
| 100 m chunks, view 150 m | 3857 | 14.3 ms | 70 | 16.7 ms |
| 100 m chunks, view 90 m | 3857 | 13.6 ms | 74 | 18.1 ms |
| 100 m chunks, view 90 m, fewer trees | 2310 | 8.7 ms | 115 | 11.1 ms |
| 25 m chunks, view 110 m | 3863 | 9.1 ms | 110 | 10.0 ms |
| 20 m chunks, view 70 m | 3863 | 7.6 ms | 131 | 8.3 ms |

Findings:
- The cost is tree geometry (up to 1.3 M primitives per frame), not terrain or draw calls.
- Visibility range works per MultiMeshInstance, so **chunk size decides how well far trees are culled**: 20-25 m chunks gave 1.5-1.9x the fps of 100 m chunks at the same tree count.
- Per-tree StaticBody3D collisions (as in `Outdoor._forest`) must not be used for 1 km: stream trunk colliders only within ~40 m of the player.
- Next steps if the route is built: tree LOD (decimated mesh or billboard beyond ~50 m), 20-25 m chunks, collision streaming, and a cap of about 4000 trees per km.
- Target for integration: avg frame under 10 ms in the forest (cave fps is not affected because the forest is a separate area).

Not done: integration into a region (the outdoor ground is currently the cave SDF of r6, which does not scale to 1 km; a separate forest area with its own terrain strip and a transition is the planned shape).

## ForestRoute class (world/forest_route.gd, 26.11.)
The prototype became a reusable class: 25 m chunks, one MultiMesh per species per chunk, road tinted sand, trees kept off the road, and collision streamed around the player
(terrain trimesh within 70 m, trunk colliders within 35 m). `debug/runs/forest_route_fps.tscn` fly-through, 1 km: **3571 trees, build 526 ms, avg 9.4 ms (107 fps), p95 11.1 ms** (integrated GPU).
Test: `tests/slow/test_forest_route.gd`. Walkable sandbox with the real player (no HUD): `godot --path . debug/play/play_forest.tscn` (windowed). Not yet wired into a region (see docs/core/kysymykset.md 5).

### Integration plan (not done)
`Region.build` assumes a cave SDF everywhere (`cave.sdf` in nav baking, `RegionGen.populate` floor queries, arrivals, transitions, map art, `DataDB.region_def(...).cave` in ~10 tests that loop over all regions).
Plan: (1) a ground-provider interface (`ground_at`, `floor_y`) implemented by `CaveSdf` and `ForestRoute`; (2) `Region.build` branch `def.has("forest")` that builds a `ForestRoute` instead of a cave and bakes one navigation mesh per streamed chunk (or none: the forest has route followers and a few camps only); (3) a road-style transition (invisible trigger with the E prompt, no dark crack); (4) map art for a strip region; (5) tests that loop over regions skip `forest` regions or use the provider. Estimated 1-2 days; do it on a branch and run the full suite before merging.
