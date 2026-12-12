# creatures/

Models and textures grouped per creature.

- `spider/base/`  – original low-poly spider (`spider.glb`, `spider.png`)
- `spider/queen/` – spider queen (`spider_queen.glb` + texture)
- `spider/meshy/` – 6 Meshy spiders (`spider_basic_0..3`, `spider_magic_1..2`), each `.scn` with `_a` (albedo), `_n` (normal), `_e` (emission) textures

Paths are referenced from `data/models.json`; Meshy bake output goes here via `tools/assets/bake_meshy.gd`.
