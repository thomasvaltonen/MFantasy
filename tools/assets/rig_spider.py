"""Spider rig (11.12.2026): an own skeleton with eight leg chains for a spider mesh that came without one (the Glowing Widow, a TRELLIS model that only had a
spine), so that it gets the same procedural gait, attack, hit and death as the other spiders (actors/enemies/spider_gait.gd finds the legs from the skeleton).
Use: blender -b --python tools/assets/rig_spider.py -- <in.glb> <out.glb> [flip]
flip turns the mesh half a turn around the vertical axis first (the front has to point to glTF +Z, like the Meshy spiders; models.json yaw 180 then faces it forward).
Method: the body is a sphere around the centre of the mesh (radius from the argument list below); the eight ground tips are the farthest-apart clusters of the lowest
vertices; each leg's centre line is the mean of the leg's vertices in four bins along the line from the hip to the tip (vertices within 0.3 m of that line, outside the body),
so the arch of the leg is followed. Bones: Root, Body, and per leg Leg<n>_0..4 (the last one is a stub at the tip). Weights: the three nearest bone segments, inverse distance
to the 4th power, with the body favoured near the sphere (fangs and head parts that belong to no leg stay with the body)."""
import sys, math
import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
flip = len(argv) > 2 and argv[2] == "flip"
BODY_R = 1.0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.name.startswith("Icosphere"):
        bpy.data.objects.remove(o, do_unlink=True)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
obj = meshes[0]
mw = obj.matrix_world.copy()
obj.parent = None
obj.matrix_world = mw
for m in list(obj.modifiers):
    obj.modifiers.remove(m)
obj.vertex_groups.clear()
for o in [o for o in bpy.data.objects if o.type in ("ARMATURE", "EMPTY")]:
    bpy.data.objects.remove(o, do_unlink=True)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = obj.data
if flip:
    for v in me.vertices:
        v.co.x, v.co.y = -v.co.x, -v.co.y
V = [v.co.copy() for v in me.vertices]
n = len(V)
mn = Vector((min(v.x for v in V), min(v.y for v in V), min(v.z for v in V)))
mx = Vector((max(v.x for v in V), max(v.y for v in V), max(v.z for v in V)))
cx, cy = (mn.x + mx.x) / 2, (mn.y + mx.y) / 2
core = [v for v in V if math.hypot(v.x - cx, v.y - cy) < 0.6]
C = Vector((cx, cy, (min(v.z for v in core) + max(v.z for v in core)) / 2))
H = mx.z - mn.z
print("RIG body centre", tuple(round(x, 2) for x in C), "height", round(H, 2))

# --- eight ground tips: farthest-point sampling among the lowest vertices
low = [v for v in V if v.z < mn.z + 0.2 * H and math.hypot(v.x - cx, v.y - cy) > BODY_R * 1.3]
seeds = [max(low, key=lambda v: math.hypot(v.x - cx, v.y - cy))]
while len(seeds) < 8:
    seeds.append(max(low, key=lambda v: min((v - s).length for s in seeds)))
tips = []
for s in seeds:
    near = [v for v in low if (v - s).length < 0.35]
    t = sum(near, Vector()) / len(near)
    t.z = mn.z + 0.02
    tips.append(t)
print("RIG tips", [tuple(round(c, 2) for c in t) for t in tips])

# --- leg centre lines
legs = []
for t in tips:
    d = Vector((t.x - C.x, t.y - C.y, 0.0))
    L = d.length
    d.normalize()
    pts = []
    sel = []
    for v in V:
        rel = Vector((v.x - C.x, v.y - C.y, 0.0))
        along = rel.dot(d)
        if along < BODY_R * 0.8 or along > L + 0.2 or (v - C).length < BODY_R:
            continue
        if (rel - d * along).length < 0.3:
            sel.append((along, v))
    bins = 4
    seg_start = BODY_R * 0.8
    cents = []
    for b in range(bins):
        a0 = seg_start + (L - seg_start) * b / bins
        a1 = seg_start + (L - seg_start) * (b + 1) / bins
        vs = [v for a, v in sel if a0 <= a < a1 + (0.3 if b == bins - 1 else 0.0)]
        if vs:
            cents.append(sum(vs, Vector()) / len(vs))
        else:
            cents.append(None)
    # fill gaps by interpolation between neighbours / the straight line
    for b in range(bins):
        if cents[b] is None:
            a = seg_start + (L - seg_start) * (b + 0.5) / bins
            cents[b] = Vector((C.x + d.x * a, C.y + d.y * a, C.z * (1 - (b + 0.5) / bins) + t.z * ((b + 0.5) / bins)))
    hip = Vector((C.x + d.x * 0.45, C.y + d.y * 0.45, C.z))
    chain = [hip] + cents[:3] + [t]   # hip, three inner joints, tip; bone k runs from chain[k] to chain[k+1]
    legs.append(chain)
# front to back, left to right (side by sign of x)
legs.sort(key=lambda c: (-c[-1].y))

# --- armature
arm_data = bpy.data.armatures.new("Rig")
arm = bpy.data.objects.new("Rig", arm_data)
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones
root = eb.new("Root")
root.head = Vector((C.x, C.y, 0.0))
root.tail = Vector((C.x, C.y, 0.3))
body = eb.new("Body")
body.head = C
body.tail = C + Vector((0, 0, 0.5))
body.parent = root
segs = []   # [(name, a, b)]
segs.append(("Body", C - Vector((0, 0, 0.0)), C + Vector((0, 0, 0.4))))
for li, chain in enumerate(legs):
    prev = body
    for k in range(5):
        name = "Leg%d_%d" % (li, k)
        bn = eb.new(name)
        bn.head = chain[k] if k < 5 else chain[-1]
        if k < 4:
            bn.tail = chain[k + 1]
        else:
            dd = (chain[4] - chain[3]).normalized()
            bn.head = chain[4]
            bn.tail = chain[4] + dd * 0.12
        if (bn.tail - bn.head).length < 0.02:
            bn.tail = bn.head + Vector((0, 0, -0.05))
        bn.parent = prev
        bn.use_connect = k > 0 and k < 5 and False
        prev = bn
        if k < 4:
            segs.append((name, chain[k], chain[k + 1]))
bpy.ops.object.mode_set(mode="OBJECT")


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


for name, _, _ in segs:
    obj.vertex_groups.new(name=name)
for name in ("Root",) + tuple("Leg%d_4" % i for i in range(len(legs))):
    obj.vertex_groups.new(name=name)
groups = {g.name: g for g in obj.vertex_groups}
for i, v in enumerate(V):
    r = (v - C).length
    if r < BODY_R:
        groups["Body"].add([i], 1.0, "REPLACE")
        continue
    ds = []
    for name, a, b in segs:
        d = seg_dist(v, a, b)
        if name == "Body":
            d = max(r - BODY_R, 0.0) * 0.5 + 0.04
        ds.append((d, name))
    ds.sort()
    top = ds[:3]
    ws = [1.0 / max(d, 0.01) ** 4 for d, _ in top]
    tot = sum(ws)
    for (d, name), w in zip(top, ws):
        groups[name].add([i], w / tot, "REPLACE")

obj.parent = arm
mod = obj.modifiers.new("Armature", "ARMATURE")
mod.object = arm
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=True, export_apply=False, export_skins=True, export_animations=False, export_image_format="JPEG")
print("RIG done", len(legs), "legs,", len(segs), "segments")
