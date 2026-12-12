"""Wyrm rig (12.12.2026): one spine chain through a coiled, legless (or nearly legless) Meshy serpent, for the procedural wyrm body
(actors/enemies/wyrm_body.gd). The body is posed at run time from a path (follow the leader), so the rig is only a chain of bones from the
tail tip to the snout and the weights.
Use: blender -b --python tools/assets/rig_wyrm.py -- <in.glb> <out.glb> [bones=20] [texture px=1024]
Method (like tools/assets/rig_lizard.py): the snout is the vertex furthest toward the head among the top third of the mesh (the head is the
highest part of a rearing wyrm; its facing is from the body's middle toward the top); the tail tip is the vertex furthest from the snout
along the surface (Dijkstra over mesh edges, nearby pieces linked). The centre line is the mean of the vertices in bands of surface
distance from the snout, so a coil is followed and two coils that touch are not mixed up. Weights: each vertex is placed on the centre
line by its surface distance first, then projected onto the nearest chain segment among those near that place (so a vertex goes to its
own coil, never the one lying against it), and blended between the two bones around that point.
Bones, head first along the body: Snout (a short leaf at the snout tip), Head (skull to snout), then B01..Bn toward the tail tip; each
bone points toward the head, its parent is the next bone toward the tail, and the root is the last tail bone."""
import sys, math, heapq
import bpy, bmesh
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
NB_BONES = int(argv[2]) if len(argv) > 2 else 20
TEX = int(argv[3]) if len(argv) > 3 else 1024

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
if len(meshes) > 1:
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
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
L = max(mx.x - mn.x, mx.y - mn.y)
print("RIG mesh", n, "min", tuple(round(c, 3) for c in mn), "max", tuple(round(c, 3) for c in mx))

# --- head facing: from the middle of everything toward the middle of the top part
cen = sum(V, Vector()) / n
top = [v for v in V if v.z > mn.z + 0.75 * H]
tc = sum(top, Vector()) / len(top)
face = Vector((tc.x - cen.x, tc.y - cen.y, 0.0))
if face.length < 1e-4:
    face = Vector((-1, 0, 0))
face.normalize()
upper = [i for i in range(n) if V[i].z > mn.z + 0.55 * H]
snout = max(upper, key=lambda i: V[i].dot(face) - 0.15 * abs(V[i].z - tc.z))
print("RIG face", tuple(round(c, 3) for c in face), "snout", tuple(round(c, 3) for c in V[snout]))

# --- surface distance from the snout
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
adj = [[] for _ in range(n)]
for e in bm.edges:
    a, b = e.verts[0].index, e.verts[1].index
    d = (V[a] - V[b]).length
    adj[a].append((b, d))
    adj[b].append((a, d))
grid = {}
cell = 0.012 * L   # only pieces that really sit against each other are linked (two coils lying together must stay apart)
for i, v in enumerate(V):
    grid.setdefault((int(v.x // cell), int(v.y // cell), int(v.z // cell)), []).append(i)
for i, v in enumerate(V):
    if len(adj[i]) > 0 and len(adj[i]) < 3:
        pass
    k = (int(v.x // cell), int(v.y // cell), int(v.z // cell))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                for j in grid.get((k[0] + dx, k[1] + dy, k[2] + dz), []):
                    if j != i:
                        d = (V[i] - V[j]).length
                        if d < cell:
                            adj[i].append((j, d * 3.0))


def dijkstra(start):
    dist = [math.inf] * n
    dist[start] = 0.0
    pq = [(0.0, start)]
    while pq:
        d, i = heapq.heappop(pq)
        if d > dist[i]:
            continue
        for j, w in adj[i]:
            nd = d + w
            if nd < dist[j]:
                dist[j] = nd
                heapq.heappush(pq, (nd, j))
    return dist


dist = dijkstra(snout)
reach = [i for i in range(n) if dist[i] < math.inf]
print("RIG reachable", len(reach), "of", n)
# the tail tip: furthest along the surface, among the low vertices (a horn tip can be far too, but it is high)
low = [i for i in reach if V[i].z < mn.z + 0.35 * H] or reach
tail = max(low, key=lambda i: dist[i])
dmax = dist[tail]
print("RIG tail tip", tuple(round(c, 3) for c in V[tail]), "surface length", round(dmax, 3))
# vertices not linked to the main body (loose crystals): the surface distance of the nearest linked vertex
grid2 = {}
cell2 = 0.03 * L
for i in reach:
    v = V[i]
    grid2.setdefault((int(v.x // cell2), int(v.y // cell2), int(v.z // cell2)), []).append(i)
for i in range(n):
    if dist[i] < math.inf:
        continue
    v = V[i]
    k = (int(v.x // cell2), int(v.y // cell2), int(v.z // cell2))
    best, bd = None, math.inf
    for r in range(1, 8):
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                for dz in range(-r, r + 1):
                    for j in grid2.get((k[0] + dx, k[1] + dy, k[2] + dz), []):
                        d = (V[j] - v).length
                        if d < bd:
                            bd, best = d, j
        if best is not None:
            break
    dist[i] = dist[best] if best is not None else dmax

# --- centre line: band means of surface distance (only the body: the far ends of side spikes pull a band sideways, so trim by distance)
NBAND = 48
bands = [[] for _ in range(NBAND)]
for i in reach:
    bands[min(NBAND - 1, int(dist[i] / dmax * NBAND))].append(i)
P = []
G = []   # the surface distance at each centre point
for k, b in enumerate(bands):
    if not b:
        continue
    c = sum((V[i] for i in b), Vector()) / len(b)
    # drop the furthest quarter from the mean (spikes, whiskers) and average again
    ds = sorted(b, key=lambda i: (V[i] - c).length)
    keep = ds[:max(3, int(len(ds) * 0.75))]
    c = sum((V[i] for i in keep), Vector()) / len(keep)
    P.append(c)
    G.append((k + 0.5) / NBAND * dmax)
P[0] = V[snout].copy()
G[0] = 0.0
P.append(V[tail].copy())
G.append(dmax)
for _ in range(3):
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


def s_of_g(g):   # surface distance -> place on the centre line
    for k in range(1, len(G)):
        if G[k] >= g:
            t = (g - G[k - 1]) / max(G[k] - G[k - 1], 1e-6)
            return S[k - 1] + (S[k] - S[k - 1]) * t
    return S[-1]


# --- joints: the head bone takes the first 11 % of the length, the rest of the chain is even
total = S[-1]
head_len = 0.11 * total
J = [0.0, head_len]
rest_n = NB_BONES - 1
for k in range(1, rest_n + 1):
    J.append(head_len + (total - head_len) * k / rest_n)
JP = [at(s) for s in J]
for k, p in enumerate(JP):
    print("RIG joint", k, round(J[k], 3), tuple(round(c, 3) for c in p))

names = ["Head"] + ["B%02d" % k for k in range(1, NB_BONES)]
arm_data = bpy.data.armatures.new("WyrmArmature")
arm = bpy.data.objects.new("WyrmArmature", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = {}
for k in range(NB_BONES - 1, -1, -1):   # root (tail tip) first
    b = arm_data.edit_bones.new(names[k])
    b.head = JP[k + 1]
    b.tail = JP[k]
    if k + 1 < NB_BONES:
        b.parent = eb[names[k + 1]]
    eb[names[k]] = b
sn = arm_data.edit_bones.new("Snout")
sn.head = JP[0]
sn.tail = JP[0] + (JP[0] - JP[1]).normalized() * 0.02 * total
sn.parent = eb["Head"]
bpy.ops.object.mode_set(mode="OBJECT")

# --- weights
groups = {nm: obj.vertex_groups.new(name=nm) for nm in names}
seg_len = (total - head_len) / rest_n
for i in range(n):
    p = V[i]
    s_guess = s_of_g(dist[i])
    # nearest chain segment among those around the guessed place
    best_s, best_d = s_guess, math.inf
    for k in range(NB_BONES):
        a, b = J[k], J[k + 1]
        if b < s_guess - 2.2 * seg_len or a > s_guess + 2.2 * seg_len:
            continue
        pa, pb = JP[k], JP[k + 1]
        ab = pb - pa
        t = max(0.0, min(1.0, (p - pa).dot(ab) / max(ab.length_squared, 1e-9)))
        d = (p - (pa + ab * t)).length
        if d < best_d:
            best_d, best_s = d, a + (b - a) * t
    s = best_s
    if s <= head_len * 0.85:
        groups["Head"].add([i], 1.0, "REPLACE")
        continue
    # which bone, and the blend toward the neighbour across the nearer joint
    k = 0
    while k < NB_BONES - 1 and J[k + 1] < s:
        k += 1
    a, b = J[k], J[k + 1]
    u = (s - a) / max(b - a, 1e-6)   # 0 at the head-side joint, 1 at the tail-side joint
    if u < 0.5 and k > 0:
        w_other = 0.5 * (1.0 - u / 0.5) ** 1.5
        other = k - 1
    elif u >= 0.5 and k < NB_BONES - 1:
        w_other = 0.5 * ((u - 0.5) / 0.5) ** 1.5
        other = k + 1
    else:
        w_other, other = 0.0, k
    groups[names[k]].add([i], 1.0 - w_other, "REPLACE")
    if w_other > 0.0:
        groups[names[other]].add([i], w_other, "ADD")

for img in bpy.data.images:
    if img.size[0] > TEX:
        img.scale(TEX, TEX)
        img.pack()
obj.parent = arm
mod = obj.modifiers.new("Armature", "ARMATURE")
mod.object = arm
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
obj.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=True, export_animations=False, export_skins=True)
print("RIG saved", dst, "bones", NB_BONES + 1)
