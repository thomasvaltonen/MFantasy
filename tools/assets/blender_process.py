"""Blender-käsittelijä tekoälymalleille (ajetaan ilman käyttöliittymää; kutsuu tools/import_generated.py).
Käyttö: blender -b --python tools/assets/blender_process.py -- <sisään.glb> <ulos.glb> <tyyppi> <raportti.json>
Tyyppi: humanoid | creature | boss | object. Vaiheet: yhdistys, kevennys (polygonibudjetti tyypin mukaan), tekstuurit enintään 2K,
matta materiaali (tyylioppaan mukaan: roughness >= 0,82, metallic 0), origo pohjaan, mittakaava, riggaus rakenteen mukaan
(ei-ihmismäiset: proseduraalinen selkärankaketju ja proseduraaliset animaatiot IDLE/WALK/ATTACK/DIE; ihmismäiset: ei tässä, ks. import_generated.py;
esineet: ei riggausta). Etusuunta: malli katsoo Blenderissä -Y-suuntaan (glTF:ssä +Z), kuten muut mallit (models.json yaw 180)."""
import json
import math
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst, kind, report_path = argv[0], argv[1], argv[2], argv[3]

# polygonibudjetti (kolmiota), tekstuurin enimmäiskoko ja mallin pisin mitta metreinä tyypin mukaan
BUDGET = {"humanoid": 12000, "creature": 12000, "boss": 20000, "object": 4000}
TEX_MAX = {"humanoid": 1024, "creature": 1024, "boss": 2048, "object": 512}
import os
BUDGET["object"] = int(os.environ.get("OBJ_BUDGET", BUDGET["object"]))   # esineet: kolmiobudjetti ja tekstuurikoko voidaan ylittää eräajossa (tools/assets/import_meshy_props.py)
TEX_MAX["object"] = int(os.environ.get("OBJ_TEX", TEX_MAX["object"]))
SIZE = {"humanoid": 1.7, "creature": 2.0, "boss": 4.0, "object": 1.0}   # humanoid: korkeus, muut: pisin mitta

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in bpy.data.objects:
    if o.type != "MESH":
        o.select_set(False)
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
for o in meshes:
    o.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
obj.name = "Body"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.data.objects):
    if o is not obj:
        bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.object.shade_smooth() if False else None

report = {"kind": kind}
obj.data.calc_loop_triangles()
report["tris_before"] = len(obj.data.loop_triangles)

# kevennys
target = int(os.environ.get("BLENDER_BUDGET", BUDGET[kind]))   # BLENDER_BUDGET: yksittäisen mallin oma kolmiobudjetti (tarkka malli, jonka 4000 kolmiota hajottaa)
if report["tris_before"] > target:
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0003)   # saumakohtien kaksoispisteet yhteen: muuten kevennys repii mallin palasiksi
    bpy.ops.object.mode_set(mode="OBJECT")
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = target / report["tris_before"]
    bpy.ops.object.modifier_apply(modifier=mod.name)
obj.data.calc_loop_triangles()
report["tris_after"] = len(obj.data.loop_triangles)

# tekstuurit enintään TEX_MAX (ja aina enintään 2K), materiaali mattaiseksi
tex_max = min(TEX_MAX[kind], 2048)
report["textures"] = []
for im in bpy.data.images:
    if im.size[0] > tex_max or im.size[1] > tex_max:
        s = tex_max / max(im.size[0], im.size[1])
        im.scale(max(int(im.size[0] * s), 1), max(int(im.size[1] * s), 1))
    report["textures"].append([im.name, im.size[0], im.size[1]])
for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        continue
    for name in ("Metallic", "Roughness"):
        for link in list(bsdf.inputs[name].links):
            mat.node_tree.links.remove(link)   # tekoälymallin metallic-roughness-tekstuuri pois: tyylioppaan mukaan matta
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.88
    report["roughness"] = 0.88

# origo pohjaan (jalanjälki keskelle, alin piste z = 0) ja mittakaava
def bounds():
    pts = [Vector(c) for c in obj.bound_box]   # objektin muunnokset on käytetty, paikalliset koordinaatit = maailma
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi

lo, hi = bounds()
dim = hi - lo
ref = dim.z if kind == "humanoid" else max(dim.x, dim.y, dim.z)
k = SIZE[kind] / ref
for v in obj.data.vertices:
    v.co = (v.co - Vector(((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, lo.z))) * k
obj.data.update()
bpy.context.view_layer.update()
xs = [v.co for v in obj.data.vertices]
lo = Vector((min(p.x for p in xs), min(p.y for p in xs), min(p.z for p in xs)))
hi = Vector((max(p.x for p in xs), max(p.y for p in xs), max(p.z for p in xs)))
report["dims"] = [round(x, 3) for x in (hi - lo)]
report["base_z"] = round(lo.z, 4)

# riggaus
def make_rig():
    """Proseduraalinen selkärankaketju pisimmän vaaka-akselin suuntaan (häntä -> pää), vertex-painot akselin mukaan."""
    long_axis = 1 if (hi.y - lo.y) >= (hi.x - lo.x) else 0
    n = 6
    a0, a1 = lo[long_axis], hi[long_axis]
    zc = (hi.z - lo.z) * 0.45
    arm_data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", arm_data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    root = arm_data.edit_bones.new("Root")
    root.head = (0, 0, 0)
    root.tail = (0, 0, 0.3)
    names = []
    prev = root
    for i in range(n):
        b = arm_data.edit_bones.new("Spine%d" % i)
        t0 = a0 + (a1 - a0) * i / n
        t1 = a0 + (a1 - a0) * (i + 1) / n
        h = [0.0, 0.0, zc]
        t = [0.0, 0.0, zc]
        h[long_axis] = t0
        t[long_axis] = t1
        b.head = tuple(h)
        b.tail = tuple(t)
        b.parent = prev
        prev = b
        names.append(b.name)
    bpy.ops.object.mode_set(mode="OBJECT")
    # painot: jokainen kärki saa kahden vierekkäisen luun painon akselikoordinaatin mukaan (pehmeä siirtymä)
    for nm in names:
        obj.vertex_groups.new(name=nm)
    seg = (a1 - a0) / n
    for v in obj.data.vertices:
        u = (v.co[long_axis] - a0) / seg - 0.5
        i0 = max(0, min(n - 1, int(math.floor(u))))
        i1 = max(0, min(n - 1, i0 + 1))
        f = max(0.0, min(1.0, u - i0))
        f = f * f * (3 - 2 * f)
        if i0 == i1:
            obj.vertex_groups[names[i0]].add([v.index], 1.0, "REPLACE")
        else:
            obj.vertex_groups[names[i0]].add([v.index], 1.0 - f, "REPLACE")
            obj.vertex_groups[names[i1]].add([v.index], f, "REPLACE")
    obj.parent = arm
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    return arm, names, long_axis

def key(arm, bone, frame, rot=(1, 0, 0, 0), loc=(0, 0, 0)):
    pb = arm.pose.bones[bone]
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = rot
    pb.location = loc
    pb.keyframe_insert("rotation_quaternion", frame=frame)
    pb.keyframe_insert("location", frame=frame)

def quat(axis, ang):
    ax = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[axis]
    s = math.sin(ang / 2)
    return (math.cos(ang / 2), ax[0] * s, ax[1] * s, ax[2] * s)

def new_action(arm, name, length, loop):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return act

def build_animations(arm, names, long_axis):
    # sivuttainen aaltoliike selkärankaa pitkin: kierto pystyakselin ympäri, vaihe etenee ketjussa
    n = len(names)
    FPS = 24
    bpy.context.scene.render.fps = FPS
    def wave(name, length, amp, phase_step, bob, pitch_amp=0.0):
        new_action(arm, name, length, True)
        for f in range(0, length + 1):
            t = 2 * math.pi * f / length
            key(arm, "Root", f, (1, 0, 0, 0), (0, 0, abs(math.sin(t)) * bob if bob else 0.0))
            for i, nm in enumerate(names):
                a = math.sin(t - i * phase_step) * amp
                p = math.sin(t * (2 if pitch_amp else 1) - i * phase_step) * pitch_amp
                q = quat("z", a)
                if pitch_amp:
                    qp = quat("x", p)
                    q = (q[0] * qp[0] - q[1] * qp[1] - q[2] * qp[2] - q[3] * qp[3],
                         q[0] * qp[1] + q[1] * qp[0] + q[2] * qp[3] - q[3] * qp[2],
                         q[0] * qp[2] - q[1] * qp[3] + q[2] * qp[0] + q[3] * qp[1],
                         q[0] * qp[3] + q[1] * qp[2] - q[2] * qp[1] + q[3] * qp[0])
                key(arm, nm, f, q)
    wave("IDLE", 48, 0.025, 0.5, 0.0, 0.02)
    wave("WALK", 24, 0.11, 0.7, 0.035, 0.0)
    # hyökkäys: selkäranka kaartuu taakse ja iskee eteen (pystykierto, pää = viimeiset luut)
    new_action(arm, "ATTACK", 30, False)
    for f, amt in ((0, 0.0), (10, -1.0), (15, 1.6), (30, 0.0)):
        key(arm, "Root", f, (1, 0, 0, 0), (0, 0, 0))
        for i, nm in enumerate(names):
            w = (i + 1) / n
            key(arm, nm, f, quat("x" if long_axis == 1 else "y", amt * 0.16 * w))
    # kuolema: kyljelleen ja lysähtää
    new_action(arm, "DIE", 36, False)
    for f, u in ((0, 0.0), (36, 1.0)):
        key(arm, "Root", f, quat("y" if long_axis == 1 else "x", u * 1.3), (0, 0, -u * 0.05))
        for i, nm in enumerate(names):
            key(arm, nm, f, quat("z", u * 0.12 * (1 if i % 2 == 0 else -1)))
    bpy.context.scene.frame_start = 0
    bpy.context.scene.frame_end = 48
    for act in bpy.data.actions:
        for fc in act.fcurves:
            for kp in fc.keyframe_points:
                kp.interpolation = "LINEAR" if act.name in ("WALK", "IDLE") else "BEZIER"

if kind in ("creature", "boss"):
    arm, names, long_axis = make_rig()
    build_animations(arm, names, long_axis)
    report["rig"] = "proceduraalinen selkärankaketju (%d luuta)" % len(names)
    report["actions"] = [a.name for a in bpy.data.actions]
elif kind == "object":
    report["rig"] = "ei"
else:
    report["rig"] = "humanoid: Mixamo-valmistelu (ks. import_generated.py)"

bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85,
                          export_animations=(kind in ("creature", "boss")), export_animation_mode="ACTIONS",
                          export_apply=False, export_yup=True)
with open(report_path, "w", encoding="utf-8") as fh:
    json.dump(report, fh, ensure_ascii=False, indent=1)
print("PROCESSED", json.dumps(report, ensure_ascii=False))
