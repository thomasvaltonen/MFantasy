"""Fantasiapedon riggaus olemassa olevan eläimen luurangolla (5.12.2026).
Käyttö: blender -b --python tools/assets/rig_beast.py -- <luuranko.fbx> <uusi.glb> <ulos.glb> [tekstuuri_px] [-y|+y (uuden mallin pään suunta)] [+x|-y (luurangon pään suunta)]
Vaiheet: lähde-eläimen verkko poistetaan, uusi malli käännetään luurangon suuntaan (pää +X), skaalataan saman pituiseksi,
luut siirretään paloittain lineaarisesti uuden mallin maamerkkeihin (hännänpää, takajalat, etujalat, kuono; sivusuunnassa
jalkojen leveys), verkko sidotaan automaattisilla painoilla ja animaatiot säilyvät. Uuden mallin oletettu etusuunta: -Y (Meshy)."""
import sys, bpy
from mathutils import Vector, Matrix
argv = sys.argv[sys.argv.index("--") + 1:]
rig_src, new_src, dst = argv[0], argv[1], argv[2]
tex_px = int(argv[3]) if len(argv) > 3 else 1024
head_dir = argv[4] if len(argv) > 4 else "-y"
rig_head = argv[5] if len(argv) > 5 else "+x"

bpy.ops.wm.read_factory_settings(use_empty=True)
if rig_src.lower().endswith((".glb", ".gltf")):
    bpy.ops.import_scene.gltf(filepath=rig_src)
else:
    bpy.ops.import_scene.fbx(filepath=rig_src)
budget = int(argv[6]) if len(argv) > 6 else 20000
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
if arm.parent is not None:   # glTF: luuranko tyhjän solmun alla; irrotetaan maailmasijainti säilyttäen
    mw = arm.matrix_world.copy(); arm.parent = None; arm.matrix_world = mw
    bpy.context.view_layer.update()
# työskentelykehys: luurangon pää +X; käännetään lopuksi takaisin, jotta pelin yaw pysyy vanhan eläimen arvossa
if rig_head == "-y":
    arm.matrix_world = Matrix.Rotation(1.5707963, 4, "Z") @ arm.matrix_world
    bpy.context.view_layer.update()
old = [o for o in bpy.data.objects if o.type == "MESH" and o.parent is not None]   # glTF-tuonnin luunäyttöpallo (ei vanhempaa) pois mitoista
for o in [o for o in bpy.data.objects if o.type == "MESH" and o.parent is None]:
    bpy.data.objects.remove(o, do_unlink=True)
pts = [o.matrix_world @ Vector(c) for o in old for v in [None] for c in o.bound_box]
o_min = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
o_max = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
W = arm.matrix_world
bones = {b.name: (W @ b.head_local) for b in arm.data.bones}
# vanhan rungon maamerkit (maailmassa): jalkojen x (alimmat luut), keskilinja y
feet = [p for n, p in bones.items() if p.z < o_min.z + 0.08 * (o_max.z - o_min.z) and not n.startswith("IK") and not n.endswith("_end")]
o_front = sum(p.x for p in feet if p.x > (o_min.x + o_max.x) / 2) / max(1, len([p for p in feet if p.x > (o_min.x + o_max.x) / 2]))
o_hind = sum(p.x for p in feet if p.x <= (o_min.x + o_max.x) / 2) / max(1, len([p for p in feet if p.x <= (o_min.x + o_max.x) / 2]))
o_cy = sum(p.y for p in feet) / len(feet)
o_half = sum(abs(p.y - o_cy) for p in feet) / len(feet)
for o in old:
    bpy.data.objects.remove(o, do_unlink=True)

before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=new_src)
new_objs = [o for o in bpy.data.objects if o not in before]
ms = [o for o in new_objs if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in ms:
    o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
for o in ms:
    o.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(ms) > 1:
    bpy.ops.object.join()
mesh = bpy.context.view_layer.objects.active
for o in new_objs:
    if o.type == "EMPTY" and o.name in bpy.data.objects:
        bpy.data.objects.remove(o, do_unlink=True)
tris = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
if tris > budget:
    dm = mesh.modifiers.new("dec", "DECIMATE"); dm.ratio = budget / tris
    bpy.ops.object.modifier_apply(modifier="dec")
    print("DECIMATED", tris, "->", sum(len(p.vertices) - 2 for p in mesh.data.polygons))
if head_dir == "+y":
    mesh.data.transform(Matrix.Rotation(3.14159265, 4, "Z"))
    mesh.data.update()
vs = [v.co.copy() for v in mesh.data.vertices]
ymin, ymax = min(v.y for v in vs), max(v.y for v in vs)
zmin, zmax = min(v.z for v in vs), max(v.z for v in vs)
s = (o_max.x - o_min.x) / (ymax - ymin)
# -Y (pää) -> +X; pohja z=o_min.z; keskilinja o_cy
xc = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
# kuono (y=ymin) -> x=o_max.x, häntä -> pienempi x; kierto (x, y, z) -> (-y, x, z)
M = Matrix.Translation(Vector((o_max.x, o_cy, o_min.z))) @ Matrix.Diagonal((s, s, s, 1)) @ Matrix(((0, -1, 0, 0), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))) @ Matrix.Translation(Vector((-xc, -ymin, -zmin)))
mesh.data.transform(M)
mesh.data.update()
vs = [v.co for v in mesh.data.vertices]
n_min = min(v.x for v in vs); n_max = max(v.x for v in vs)
low = [v for v in vs if v.z < o_min.z + 0.08 * (max(w.z for w in vs) - o_min.z)]
mid = (n_min + n_max) / 2
# etu- ja takajalat: kahden ryhmän k-keskiarvo x-suunnassa (pitkä häntä siirtää keskikohtaa)
ca, cb = min(v.x for v in low), max(v.x for v in low)
for _ in range(20):
    hd = [v for v in low if abs(v.x - ca) <= abs(v.x - cb)]; fr = [v for v in low if abs(v.x - ca) > abs(v.x - cb)]
    if not hd or not fr:
        break
    ca = sum(v.x for v in hd) / len(hd); cb = sum(v.x for v in fr) / len(fr)
n_front = sum(v.x for v in fr) / len(fr); n_hind = sum(v.x for v in hd) / len(hd)
n_half = sum(abs(v.y - o_cy) for v in low) / len(low)
print("LANDMARKS old", round(o_min.x, 2), round(o_hind, 2), round(o_front, 2), round(o_max.x, 2), "half", round(o_half, 2),
      "new", round(n_min, 2), round(n_hind, 2), round(n_front, 2), round(n_max, 2), "half", round(n_half, 2))
xs_old = [o_min.x, o_hind, o_front, o_max.x]; xs_new = [n_min, n_hind, n_front, n_max]
def fx(x):
    for i in range(3):
        a, b = xs_old[i], xs_old[i + 1]
        if x <= b or i == 2:
            t = (x - a) / (b - a)
            return xs_new[i] + t * (xs_new[i + 1] - xs_new[i])
ky = n_half / o_half if o_half > 1e-4 else 1.0
kz = (max(v.z for v in vs) - o_min.z) / (o_max.z - o_min.z)
print("KZ", round(kz, 2), "KY", round(ky, 2))
Wi = W.inverted()
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for eb in arm.data.edit_bones:
    for attr in ("head", "tail"):
        p = W @ getattr(eb, attr)
        q = Vector((fx(p.x), o_cy + (p.y - o_cy) * ky, o_min.z + (p.z - o_min.z) * kz))
        setattr(eb, attr, Wi @ q)
bpy.ops.object.mode_set(mode="OBJECT")
# sidonta: Blenderin lämpöpainotus ei toimi tekoälyverkoilla (ei umpinainen), joten painot lasketaan suoraan:
# jokainen kärkipiste seuraa lähimpiä luita (janan etäisyys), paino 1/d^4, kolme lähintä normalisoituna
from mathutils.geometry import intersect_point_line
def seg_dist(p, a, b):
    q, t = intersect_point_line(p, a, b)
    t = min(1.0, max(0.0, t))
    return (p - (a + (b - a) * t)).length
segs = [(bn.name, W @ bn.head_local, W @ bn.tail_local) for bn in arm.data.bones
        if not bn.name.startswith("IK") and not bn.name.endswith("_end")]
groups = {n: mesh.vertex_groups.new(name=n) for n, _, _ in segs}
L = n_max - n_min
for v in mesh.data.vertices:
    ds = sorted((seg_dist(v.co, a, b), n) for n, a, b in segs)[:3]
    ws = [(1.0 / (d / L + 0.01) ** 4, n) for d, n in ds]
    tot = sum(w for w, _ in ws)
    for w, n in ws:
        groups[n].add([v.index], w / tot, "REPLACE")
mesh.parent = arm
am = mesh.modifiers.new("Armature", "ARMATURE"); am.object = arm
print("WEIGHTS bones", len(segs), "unweighted verts", sum(1 for v in mesh.data.vertices if not v.groups), "of", len(mesh.data.vertices))
# IK-luut eivät saa vetää verkkoa
for g in list(mesh.vertex_groups):
    if g.name.startswith("IK"):
        mesh.vertex_groups.remove(g)
# matta materiaali ja tekstuurikoko
for mat in mesh.data.materials:
    if mat and mat.use_nodes:
        for n in mat.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED":
                n.inputs["Roughness"].default_value = max(0.85, n.inputs["Roughness"].default_value)
                n.inputs["Metallic"].default_value = 0.0
                for k in ("Roughness", "Metallic"):
                    for l in list(n.inputs[k].links):
                        mat.node_tree.links.remove(l)
for img in bpy.data.images:
    if img.size[0] > tex_px:
        img.scale(tex_px, int(img.size[1] * tex_px / img.size[0]))
if rig_head == "-y":
    arm.matrix_world = Matrix.Rotation(-1.5707963, 4, "Z") @ arm.matrix_world
    bpy.context.view_layer.update()
for a in bpy.data.actions:
    a.name = a.name.split("|")[-1]   # "WolfArmature|WolfArmature|Idle" -> "Idle"
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_animations=True, export_apply=False)
print("EXPORTED", dst, [a.name for a in bpy.data.actions])
