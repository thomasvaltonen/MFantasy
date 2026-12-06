"""Lizard rig (6.12.2026): an own skeleton for a sprawling four-legged Meshy creature, made from the mesh itself, for the procedural
lizard gait (actors/enemies/lizard_gait.gd), like the spiders. The old approach (tools/rig_beast.py: an animal's skeleton and animations)
does not fit a low, sprawling body and a curled tail.
Use: blender -b --python tools/rig_lizard.py -- <in.glb> <out.glb>
The input may already carry an armature (it is removed); the mesh keeps its place, orientation and texture.
Method: the snout is the vertex furthest along the long axis on the head side (argument 3: -x / +x, default -x); the centre line runs by
surface distance from the snout (Dijkstra over mesh edges) through the body to the tail tip, so a curled tail is followed; the four feet are
the lowest vertex clusters (front/back x side). Bones: Hips (root), Spine1, Spine2, Neck, Head, Tail1..Tail6, and per leg <L|R><F|B>_Upper,
_Lower, _Foot (sprawled: out from the body side, down to the foot). Weights: the 3 nearest bone segments, inverse distance to the 4th power."""
import sys, math, heapq
import bpy, bmesh
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
head_side = argv[2] if len(argv) > 2 else "-x"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.parent is None and o.name.startswith("Icosphere"):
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
V = [v.co.copy() for v in me.vertices]
n = len(V)
mn = Vector((min(v.x for v in V), min(v.y for v in V), min(v.z for v in V)))
mx = Vector((max(v.x for v in V), max(v.y for v in V), max(v.z for v in V)))
H = mx.z - mn.z
L = mx.x - mn.x
sgn = -1.0 if head_side == "-x" else 1.0
print("RIG mesh", n, "min", tuple(mn), "max", tuple(mx))

# --- feet: lowest vertices, four quadrants split at the mean x of the low vertices and y = centre
low = [v for v in V if v.z < mn.z + 0.06 * H]
cy = (mn.y + mx.y) * 0.5
lx = sum(v.x for v in low) / len(low)
feet = {}
for key, fx_front, ys in [("LF", True, 1), ("RF", True, -1), ("LB", False, 1), ("RB", False, -1)]:
    pts = [v for v in low if ((v.x - lx) * sgn > 0) == fx_front and ((v.y - cy) * ys > 0)]
    c = sum(pts, Vector()) / len(pts)
    feet[key] = c
    print("RIG foot", key, len(pts), tuple(round(x, 3) for x in c))
front_x = (feet["LF"].x + feet["RF"].x) * 0.5
back_x = (feet["LB"].x + feet["RB"].x) * 0.5

# --- centre line by surface distance from the snout
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
adj = [[] for _ in range(n)]
for e in bm.edges:
    a, b = e.verts[0].index, e.verts[1].index
    d = (V[a] - V[b]).length
    adj[a].append((b, d))
    adj[b].append((a, d))
# join nearby but unconnected pieces (AI meshes are not watertight): link each vertex to its nearest few within 4 % of the length
grid = {}
cell = 0.04 * L
for i, v in enumerate(V):
    grid.setdefault((int(v.x // cell), int(v.y // cell), int(v.z // cell)), []).append(i)
for i, v in enumerate(V):
    k = (int(v.x // cell), int(v.y // cell), int(v.z // cell))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                for j in grid.get((k[0] + dx, k[1] + dy, k[2] + dz), []):
                    if j != i:
                        d = (V[i] - V[j]).length
                        if d < cell:
                            adj[i].append((j, d * 1.5))
snout = min(range(n), key=lambda i: -V[i].x * sgn)   # furthest toward the head side
dist = [math.inf] * n
dist[snout] = 0.0
pq = [(0.0, snout)]
while pq:
    d, i = heapq.heappop(pq)
    if d > dist[i]:
        continue
    for j, w in adj[i]:
        nd = d + w
        if nd < dist[j]:
            dist[j] = nd
            heapq.heappush(pq, (nd, j))
# central strip only (legs and side spikes left out of the centre line)
half_w = 0.22 * (mx.y - mn.y)
central = [i for i in range(n) if dist[i] < math.inf and abs(V[i].y - cy) < half_w and V[i].z > mn.z + 0.08 * H]
dmax = max(dist[i] for i in central)
NB = 28
bins = [[] for _ in range(NB)]
for i in central:
    bins[min(NB - 1, int(dist[i] / dmax * NB))].append(V[i])
P = []
for b in bins:
    if b:
        c = sum(b, Vector()) / len(b)
        P.append(c)
# smooth the line a little
for _ in range(2):
    P = [P[0]] + [(P[k - 1] + 2 * P[k] + P[k + 1]) / 4 for k in range(1, len(P) - 1)] + [P[-1]]
S = [0.0]
for k in range(1, len(P)):
    S.append(S[-1] + (P[k] - P[k - 1]).length)
print("RIG centre line", len(P), "points, length", round(S[-1], 3))


def at(s):
    s = max(0.0, min(S[-1], s))
    for k in range(1, len(P)):
        if S[k] >= s:
            t = (s - S[k - 1]) / max(S[k] - S[k - 1], 1e-6)
            return P[k - 1].lerp(P[k], t)
    return P[-1].copy()


def s_near_x(x):
    best = 0
    for k in range(len(P)):
        if abs(P[k].x - x) < abs(P[best].x - x):
            best = k
    return S[best]


s_sh = s_near_x(front_x)
s_hip = s_near_x(back_x)
if s_hip < s_sh:
    s_sh, s_hip = s_hip, s_sh
print("RIG shoulders s", round(s_sh, 3), "hips s", round(s_hip, 3), "end", round(S[-1], 3))

BONES = []   # (name, parent, head, tail)
BONES.append(("Hips", None, at(s_hip), at(s_hip - 0.04 * S[-1])))
mid = (s_sh + s_hip) * 0.5
BONES.append(("Spine1", "Hips", at(s_hip), at(mid)))
BONES.append(("Spine2", "Spine1", at(mid), at(s_sh)))
s_neck = s_sh * 0.55
BONES.append(("Neck", "Spine2", at(s_sh), at(s_neck)))
BONES.append(("Head", "Neck", at(s_neck), at(0.0)))
NT = 6
prev = "Hips"
for k in range(NT):
    a = s_hip + (S[-1] - s_hip) * k / NT
    b = s_hip + (S[-1] - s_hip) * (k + 1) / NT
    nm = "Tail%d" % (k + 1)
    BONES.append((nm, prev, at(a), at(b)))
    prev = nm
for key, f in feet.items():
    front = key[1] == "F"
    body = at(s_sh if front else s_hip)
    side = 1.0 if key[0] == "L" else -1.0
    w_body = 0.35 * abs(f.y - body.y)
    sh = Vector((f.x * 0.3 + body.x * 0.7, body.y + side * w_body, body.z - 0.15 * (body.z - mn.z)))
    elbow = Vector((f.x * 0.7 + sh.x * 0.3, f.y - side * 0.15 * abs(f.y - body.y), mn.z + 0.55 * (body.z - mn.z)))
    wrist = Vector((f.x, f.y, mn.z + 0.12 * (body.z - mn.z)))
    out = (f - body)
    out.z = 0.0
    out.normalize()
    toe = Vector((f.x, f.y, mn.z)) + out * 0.12 * abs(f.y - body.y) + Vector((sgn * 0.08 * abs(f.y - body.y), 0, 0))
    parent = "Spine2" if front else "Hips"
    BONES.append((key + "_Upper", parent, sh, elbow))
    BONES.append((key + "_Lower", key + "_Upper", elbow, wrist))
    BONES.append((key + "_Foot", key + "_Lower", wrist, toe))

arm_data = bpy.data.armatures.new("LizardArmature")
arm = bpy.data.objects.new("LizardArmature", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = {}
for nm, par, h, t in BONES:
    b = arm_data.edit_bones.new(nm)
    b.head = h
    b.tail = t if (t - h).length > 1e-4 else h + Vector((0, 0, 0.02))
    if par:
        b.parent = eb[par]
    eb[nm] = b
bpy.ops.object.mode_set(mode="OBJECT")


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


segs = [(nm, h, t) for nm, par, h, t in BONES if nm != "Hips"]
groups = {nm: obj.vertex_groups.new(name=nm) for nm, _, _, _ in BONES}
eps = 0.01 * L
for i, p in enumerate(V):
    ds = sorted(((seg_dist(p, h, t), nm) for nm, h, t in segs))[:3]
    ws = [(1.0 / (d + eps) ** 4, nm) for d, nm in ds]
    tot = sum(w for w, _ in ws)
    for w, nm in ws:
        groups[nm].add([i], w / tot, "REPLACE")
obj.parent = arm
mod = obj.modifiers.new("Armature", "ARMATURE")
mod.object = arm
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
obj.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=True, export_animations=False, export_skins=True)
print("RIG saved", dst, "bones", len(BONES))
