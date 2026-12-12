"""Blender-kehittäjätyökalu: riggaa paikallaan olevan T-asennon goblinin (assets/monsters/New-goblin.glb) vanhan goblinin luunimillä.
Käyttö: blender -b --python tools/assets/rig_goblin.py -- <sisään.glb> <ulos.glb>
Malli skaalataan 1,0 m korkeaksi (kuten vanha goblin), jalat z=0:ssa. Painotus lasketaan etäisyyksistä luihin."""
import sys, math
import bpy
from mathutils import Vector

src, out = sys.argv[sys.argv.index("--") + 1], sys.argv[sys.argv.index("--") + 2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = [o for o in bpy.data.objects if o.type == 'MESH'][0]
mesh = obj.data
mesh.transform(obj.matrix_world)
obj.parent = None
obj.matrix_world = obj.matrix_world.Identity(4)
zs = [v.co.z for v in mesh.vertices]
zmin, zmax = min(zs), max(zs)
s = 1.0 / (zmax - zmin)
cx = (min(v.co.x for v in mesh.vertices) + max(v.co.x for v in mesh.vertices)) * 0.5
cy = (min(v.co.y for v in mesh.vertices) + max(v.co.y for v in mesh.vertices)) * 0.5
for v in mesh.vertices:
    v.co = Vector(((v.co.x - cx) * s, (v.co.y - cy) * s, (v.co.z - zmin) * s))
mesh.update()

# Harvennus: skannattu verkko on liian tiheä moneen goblinille (tavoite noin 10 000 pistettä)
bpy.context.view_layer.objects.active = obj
bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
dec = obj.modifiers.new("Decimate", "DECIMATE")
dec.ratio = min(1.0, 10000.0 / max(len(mesh.vertices), 1))
bpy.ops.object.modifier_apply(modifier="Decimate")
mesh = obj.data
print("=== DECIMATED", len(mesh.vertices))

# Luut: (nimi, vanhempi, pää, häntä). Mitat mallin mittasuhteista (jalat 0, korkeus 1).
def side(n, sx):
    return n + (".L" if sx > 0 else ".R")
BONES = [
    ("Root", None, (0, 0, 0.54), (0, 0, 0.58)),
    ("Spine1", "Root", (0, 0, 0.58), (0, 0, 0.62)),
    ("Spine2", "Spine1", (0, 0, 0.62), (0, 0, 0.70)),
    ("Head", "Spine2", (0, 0, 0.70), (0, 0, 0.97)),
    ("Head_end", "Head", (0, 0, 0.97), (0, 0, 1.0)),
]
for sx in (1, -1):
    z = 0.646
    BONES += [
        (side("Shoulder", sx), "Spine2", (0, 0, z), (0.115 * sx, 0, z)),
        (side("UpperArm", sx), side("Shoulder", sx), (0.115 * sx, 0, z), (0.33 * sx, 0, z)),
        (side("LowerArm", sx), side("UpperArm", sx), (0.33 * sx, 0, z), (0.51 * sx, 0, z)),
        (side("Hand", sx), side("LowerArm", sx), (0.51 * sx, 0, z), (0.60 * sx, 0, z)),
        (side("Hand", sx) + "_end", side("Hand", sx), (0.60 * sx, 0, z), (0.64 * sx, 0, z)),
        (side("UpperLeg", sx), "Root", (0.063 * sx, 0, 0.50), (0.063 * sx, 0, 0.25)),
        (side("LowerLeg", sx), side("UpperLeg", sx), (0.063 * sx, 0, 0.25), (0.063 * sx, 0, 0.057)),
        (side("Foot", sx), side("LowerLeg", sx), (0.063 * sx, 0, 0.057), (0.063 * sx, -0.126, 0.025)),
        (side("Foot", sx) + "_end", side("Foot", sx), (0.063 * sx, -0.126, 0.025), (0.063 * sx, -0.18, 0.0)),
    ]

bpy.ops.object.select_all(action='DESELECT')
arm_data = bpy.data.armatures.new("Armature")
arm = bpy.data.objects.new("Armature", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
ebones = {}
for name, parent, head, tail in BONES:
    eb = arm_data.edit_bones.new(name)
    eb.head = Vector(head)
    eb.tail = Vector(tail)
    eb.use_deform = not name.endswith("_end")
    ebones[name] = eb
for name, parent, head, tail in BONES:
    if parent:
        ebones[name].parent = ebones[parent]
        ebones[name].use_connect = False
bpy.ops.object.mode_set(mode='OBJECT')

# Painotus
def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length

deform = [(n, Vector(h), Vector(t)) for n, _p, h, t in BONES if not n.endswith("_end")]
groups = {n: obj.vertex_groups.new(name=n) for n, _h, _t in deform}
for v in mesh.vertices:
    p = v.co
    cand = []
    for n, h, t in deform:
        if n == "Head":
            if p.z < 0.66:
                continue
            ramp = min(1.0, (p.z - 0.66) / 0.06)
        else:
            ramp = 1.0
            if p.z >= 0.72 and n != "Spine2":
                continue
        d = seg_dist(p, h, t)
        cand.append((ramp / (d + 0.02) ** 3, n))
    cand.sort(reverse=True)
    top = cand[:3]
    total = sum(w for w, _n in top)
    for w, n in top:
        groups[n].add([v.index], w / total, 'REPLACE')

obj.parent = arm
mod = obj.modifiers.new("Armature", 'ARMATURE')
mod.object = arm
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_animations=False, export_skins=True, export_yup=True, export_image_format='AUTO')
print("=== RIGGED", out, "bones", len(BONES), "verts", len(mesh.vertices))
