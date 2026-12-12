"""Cuts the root fans off the outdoor trees and centres each trunk over the model's origin.

Blender: blender -b --python tools/assets/trim_tree_roots.py
Reads the untouched originals in assets/_source/used/outdoor_trees_rooted/ and writes assets/outdoor_meshy/.
Vertices below the cut height are pulled in toward the trunk, so the topology and the textures stay as they were.
"""
import bpy, os, math, mathutils

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets", "_source", "used", "outdoor_trees_rooted")
OUT = os.path.join(ROOT, "assets", "outdoor_meshy")

# id -> (cut height, trunk radius at the ground), both as fractions of the tree's height. None: only centre it.
TREES = {
    "ancient_broad_oak": (0.26, 0.105),
    "spreading_oak": (0.24, 0.085),
    "gnarled_windbent_tree": (0.24, 0.095),
    "upright_oak": (0.14, 0.060),
    "dead_leafless_tree": (0.13, 0.055),
    "curved_birch": (0.08, 0.040),
    "twin_trunk_birch": None,
    "tall_birch": None,
    "tall_slender_pine": None,
    "bushy_layered_pine": None,
    "compact_pine_sapling": None,
}

for name, cut in TREES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb"))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    world = {o: [o.matrix_world @ v.co for v in o.data.vertices] for o in meshes}
    every = [p for o in meshes for p in world[o]]
    low = min(p.z for p in every)
    height = max(p.z for p in every) - low

    def slab(a, b):
        return [p for p in every if low + a * height <= p.z <= low + b * height]

    def middle(points):
        return mathutils.Vector(((min(p.x for p in points) + max(p.x for p in points)) / 2,
                                 (min(p.y for p in points) + max(p.y for p in points)) / 2, 0))

    # the trunk's axis: where the stem is just above the roots
    h0, r0 = cut if cut else (0.05, 0.0)
    axis = middle(slab(h0 * 0.85, h0 * 1.15) or slab(0.0, 0.12))
    if cut:
        ring = sorted(math.hypot(p.x - axis.x, p.y - axis.y) for p in slab(h0 * 0.9, h0 * 1.1))
        top = max(ring[int(len(ring) * 0.95)] if ring else r0 * height, r0 * height)
        for o in meshes:
            for p in world[o]:
                t = (p.z - low) / (h0 * height)
                if t >= 1.0:
                    continue
                dx, dy = p.x - axis.x, p.y - axis.y
                r = math.hypot(dx, dy)
                allowed = r0 * height + (top - r0 * height) * max(t, 0.0) ** 3
                if r > allowed:
                    k = (allowed + (r - allowed) * 0.04) / r
                    p.x, p.y = axis.x + dx * k, axis.y + dy * k
    foot = middle([p for o in meshes for p in world[o] if p.z <= low + 0.04 * height])
    for o in meshes:
        inverse = o.matrix_world.inverted()
        for v, p in zip(o.data.vertices, world[o]):
            v.co = inverse @ mathutils.Vector((p.x - foot.x, p.y - foot.y, p.z))
        o.data.update()
    base = [math.hypot(p.x - foot.x, p.y - foot.y) for o in meshes for p in world[o] if p.z <= low + 0.04 * height]
    print("TRIM %-22s base radius %.3f of height, moved %.3f" % (name, sorted(base)[int(len(base) * 0.9)] / height, math.hypot(foot.x, foot.y) / height))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format='GLB', export_image_format='AUTO', export_yup=True)
