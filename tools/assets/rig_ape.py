"""Apinan uudelleenriggaus (ajetaan Blenderillä ilman käyttöliittymää):
blender -b --python tools/assets/rig_ape.py -- <lähde.glb> <ulos.glb> [--preview <kuvaprefix>]
Lähdemalli (Trellis, ~300 k kolmiota) kevennetään, malliin rakennetaan oma luuranko (selkäranka, pää, olkapäät, kädet, jalat),
painot lasketaan (Blenderin automaattipainot, varalla etäisyyspainot) ja malli saa omat avainkehysanimaatiot:
IDLE, WALK, RUN, ATTACK (kaksoisnyrkki-isku, osuma 0,5 s kohdalla), HIT, DIE. Nimet vastaavat models.json-vientiä (ape).
Mittakaava: pisin mitta 2,0 m (kuten ensimmäinen versio, scale 1.0), origo jalkojen alla keskellä, malli katsoo Blenderissä -Y-suuntaan.
Luut nimetty x-merkin mukaan: .L = +x, .R = -x."""
import json
import math
import sys

import bpy
from mathutils import Vector, Quaternion, Euler

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
preview = argv[argv.index("--preview") + 1] if "--preview" in argv else None
TRI_BUDGET = 22000
TEX_MAX = 2048

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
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
for o in list(bpy.data.objects):
    if o is not obj:
        bpy.data.objects.remove(o, do_unlink=True)

report = {}
obj.data.calc_loop_triangles()
report["tris_before"] = len(obj.data.loop_triangles)
mod = obj.modifiers.new("Decimate", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.ratio = TRI_BUDGET / report["tris_before"]
bpy.ops.object.modifier_apply(modifier=mod.name)
obj.data.calc_loop_triangles()
report["tris_after"] = len(obj.data.loop_triangles)

for im in bpy.data.images:
    if im.size[0] > TEX_MAX or im.size[1] > TEX_MAX:
        s = TEX_MAX / max(im.size[0], im.size[1])
        im.scale(max(int(im.size[0] * s), 1), max(int(im.size[1] * s), 1))
for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        continue
    for name in ("Metallic", "Roughness"):
        for link in list(bsdf.inputs[name].links):
            mat.node_tree.links.remove(link)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.88

# mittakaava (pisin mitta 2 m) ja origo jalkojen alle keskelle (jalkaterien alin kohta z = 0)
verts = [v.co.copy() for v in obj.data.vertices]
dim = Vector((max(v.x for v in verts) - min(v.x for v in verts), max(v.y for v in verts) - min(v.y for v in verts), max(v.z for v in verts) - min(v.z for v in verts)))
K = 2.0 / max(dim.x, dim.y, dim.z)
feet_z = min(v.z for v in verts if abs(v.x) < 0.26 and v.y > -0.12)   # jalkaterät (käsien rystyset ovat alempana ja ulompana)
cx = (max(v.x for v in verts) + min(v.x for v in verts)) * 0.5
cy = (max(v.y for v in verts) + min(v.y for v in verts)) * 0.5
OFF = Vector((cx, cy, feet_z))
for v in obj.data.vertices:
    v.co = (v.co - OFF) * K
obj.data.update()


def P(x, y, z):
    """Lähdemallin koordinaatit -> mallin koordinaatit."""
    return (Vector((x, y, z)) - OFF) * K


# --- luuranko (lähdemallin koordinaatit: z ylös, etu -Y) ---
LM = {
    "hips": (0, 0.08, -0.09), "spine1": (0, 0.07, 0.0), "spine2": (0, 0.03, 0.10), "neck": (0, -0.02, 0.17),
    "head": (0, -0.05, 0.20), "head_top": (0, -0.14, 0.40),
    "shoulder": (0.24, -0.02, 0.185), "elbow": (0.345, -0.03, -0.055), "wrist": (0.40, -0.04, -0.31), "knuckle": (0.41, -0.05, -0.42),
    "hip_j": (0.115, 0.08, -0.12), "knee": (0.11, 0.02, -0.27), "ankle": (0.15, 0.12, -0.37), "toe": (0.15, -0.05, -0.395),
}
arm_data = bpy.data.armatures.new("Rig")
arm = bpy.data.objects.new("Rig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
eb = arm_data.edit_bones


def bone(name, head, tail, parent=None, roll=0.0):
    b = eb.new(name)
    b.head = head
    b.tail = tail
    b.roll = roll
    if parent is not None:
        b.parent = eb[parent]
    return b


def pt(k, side=1):
    x, y, z = LM[k]
    return P(x * side, y, z)


bone("Root", P(0, 0.05, feet_z), P(0, 0.05, feet_z) + Vector((0, 0, 0.25)))
eb["Root"].head = Vector((0, 0, 0))
eb["Root"].tail = Vector((0, 0, 0.25))
bone("Hips", pt("hips"), pt("spine1"), "Root")
bone("Spine1", pt("spine1"), pt("spine2"), "Hips")
bone("Spine2", pt("spine2"), pt("neck"), "Spine1")
bone("Neck", pt("neck"), pt("head"), "Spine2")
bone("Head", pt("head"), pt("head_top"), "Neck")
for side, sx in ((".L", 1), (".R", -1)):
    bone("Clavicle" + side, pt("spine2"), pt("shoulder", sx), "Spine2")
    bone("UpperArm" + side, pt("shoulder", sx), pt("elbow", sx), "Clavicle" + side)
    bone("ForeArm" + side, pt("elbow", sx), pt("wrist", sx), "UpperArm" + side)
    bone("Hand" + side, pt("wrist", sx), pt("knuckle", sx), "ForeArm" + side)
    bone("UpperLeg" + side, pt("hip_j", sx), pt("knee", sx), "Hips")
    bone("LowerLeg" + side, pt("knee", sx), pt("ankle", sx), "UpperLeg" + side)
    bone("Foot" + side, pt("ankle", sx), pt("toe", sx), "LowerLeg" + side)
bpy.ops.object.mode_set(mode="OBJECT")

# --- painot: luukohtainen vaikutussäde, paino = exp(-2 (d / säde)^2) lähimpien luiden segmenteille (Blenderin automaattipainot epäonnistuvat tälle verkolle) ---
RADIUS = {"Hips": 0.16, "Spine1": 0.16, "Spine2": 0.17, "Neck": 0.10, "Head": 0.14, "Clavicle": 0.08, "UpperArm": 0.085, "ForeArm": 0.08, "Hand": 0.075,
          "UpperLeg": 0.095, "LowerLeg": 0.08, "Foot": 0.075}
obj.parent = arm
mod = obj.modifiers.new("Armature", "ARMATURE")
mod.object = arm
segs = {}
for b_ in arm_data.bones:
    if b_.name == "Root":
        continue
    base = b_.name.split(".")[0]
    segs[b_.name] = (b_.head_local.copy(), b_.tail_local.copy(), RADIUS[base] * K)
    obj.vertex_groups.new(name=b_.name)


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


for v in obj.data.vertices:
    ws = []
    for n_, (h, t_, r) in segs.items():
        d = seg_dist(v.co, h, t_)
        w = math.exp(-2.0 * (d / r) ** 2)
        if w > 0.002:
            ws.append((w, n_))
    if not ws:
        ws = [(1.0, min(segs, key=lambda n_: seg_dist(v.co, segs[n_][0], segs[n_][1])))]
    ws.sort(reverse=True)
    ws = ws[:4]
    tot = sum(w for w, _ in ws)
    for w, n_ in ws:
        obj.vertex_groups[n_].add([v.index], w / tot, "REPLACE")
report["weights"] = "etäisyyspainot (luukohtainen säde)"

# enintään 4 vaikutusta pistettä kohti (glTF) ja normalisointi
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.mode_set(mode="WEIGHT_PAINT") if False else None
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
# Root ja ei-muotoileviin ryhmiin: poistetaan Root-paino (liike tulee Hips-luusta)
if "Root" in obj.vertex_groups:
    obj.vertex_groups.remove(obj.vertex_groups["Root"])

# --- animaatiot ---
FPS = 24
bpy.context.scene.render.fps = FPS
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="POSE")
for pb in arm.pose.bones:
    pb.rotation_mode = "XYZ"


def pose(frame, spec, root_loc=(0, 0, 0), root_rot=(0, 0, 0)):
    """spec: {luu: (rx, ry, rz) asteina}. Muut luut lepoasennossa."""
    for pb in arm.pose.bones:
        r = spec.get(pb.name, (0, 0, 0))
        pb.rotation_euler = Euler((math.radians(r[0]), math.radians(r[1]), math.radians(r[2])), "XYZ")
        pb.keyframe_insert("rotation_euler", frame=frame)
    rb = arm.pose.bones["Root"]
    rb.location = Vector(root_loc)
    rb.keyframe_insert("location", frame=frame)
    rb.rotation_euler = Euler((math.radians(root_rot[0]), math.radians(root_rot[1]), math.radians(root_rot[2])), "XYZ")
    rb.keyframe_insert("rotation_euler", frame=frame)


def new_action(name, loop):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    return act


def lr(spec_l, spec_r=None):
    """Sama asento molemmille puolille (R peilattu: y- ja z-kierron merkki kääntyy)."""
    out = {}
    for n, r in spec_l.items():
        out[n + ".L"] = r
        rr = spec_r.get(n) if spec_r else (r[0], -r[1], -r[2])
        out[n + ".R"] = rr
    return out


def merge(*ds):
    o = {}
    for d in ds:
        o.update(d)
    return o


# Kierron suunnat (Blenderin luu: x = sivuakseli, positiivinen x-kierto kallistaa luun kärjen taakse/ylös lepoasennossa alaspäin osoittaville raajoille eteen).
# Raajat osoittavat alas (-z), joten x-kierto +: kärki eteen (-y) tai taakse; tarkistetaan esikatselusta ja korjataan merkillä SW.
SW = float(argv[argv.index("--sw") + 1]) if "--sw" in argv else 1.0


def swing(deg):
    return (deg * SW, 0, 0)


# IDLE: hengitys ja kevyt heilunta (2,0 s)
new_action("IDLE", True)
n = 48
for f in range(0, n + 1):
    t = 2 * math.pi * f / n
    br = math.sin(t)
    pose(f, merge(
        {"Spine1": (2.0 * br, 0, 0), "Spine2": (2.5 * br, 0, 1.0 * math.sin(t * 0.5)), "Neck": (-1.5 * br, 0, 0), "Head": (1.0 * br, 2.0 * math.sin(t * 0.5), 0)},
        lr({"UpperArm": swing(3.0 * br), "ForeArm": swing(-10.0 - 2.0 * br)}),
    ), (0, 0, 0.01 * br))
# WALK: nelinkäynti, vuorottaiset kädet ja jalat (1,5 s: lyhyet jalat, rauhallinen sykli)
new_action("WALK", True)
n = 36
for f in range(0, n + 1):
    t = 2 * math.pi * f / n
    s = math.sin(t)
    c = math.cos(t)
    L = {"UpperLeg": swing(26 * s), "LowerLeg": swing(max(0.0, -s) * 40 + 8), "Foot": swing(-12 * s)}
    R = {"UpperLeg": swing(-26 * s), "LowerLeg": swing(max(0.0, s) * 40 + 8), "Foot": swing(12 * s)}
    A_L = {"UpperArm": swing(-14 * s), "ForeArm": swing(-10 - max(0.0, s) * 8)}
    A_R = {"UpperArm": swing(14 * s), "ForeArm": swing(-10 - max(0.0, -s) * 8)}
    sp = {"Hips": (0, 0, 5 * s), "Spine1": (0, 0, -4 * s), "Spine2": (3, 0, -3 * s), "Head": (-2, 0, 3 * s)}
    d = {}
    for k, v in L.items():
        d[k + ".L"] = v
    for k, v in R.items():
        d[k + ".R"] = v
    for k, v in A_L.items():
        d[k + ".L"] = v
    for k, v in A_R.items():
        d[k + ".R"] = v
    pose(f, merge(sp, d), (0.02 * math.sin(t * 2) * 0.5, 0, 0.02 * abs(c)))
# RUN: nopeampi, suuremmat liikkeet (0,9 s)
new_action("RUN", True)
n = 22
for f in range(0, n + 1):
    t = 2 * math.pi * f / n
    s = math.sin(t)
    c = math.cos(t)
    d = {}
    d["UpperLeg.L"] = swing(38 * s)
    d["UpperLeg.R"] = swing(-38 * s)
    d["LowerLeg.L"] = swing(max(0.0, -s) * 60 + 12)
    d["LowerLeg.R"] = swing(max(0.0, s) * 60 + 12)
    d["Foot.L"] = swing(-15 * s)
    d["Foot.R"] = swing(15 * s)
    d["UpperArm.L"] = swing(-26 * s)
    d["UpperArm.R"] = swing(26 * s)
    d["ForeArm.L"] = swing(-18 - max(0.0, s) * 20)
    d["ForeArm.R"] = swing(-18 - max(0.0, -s) * 20)
    sp = {"Hips": (0, 0, 7 * s), "Spine1": (6, 0, -5 * s), "Spine2": (6, 0, -4 * s), "Neck": (-4, 0, 0), "Head": (-3, 0, 4 * s)}
    pose(f, merge(sp, d), (0, 0, 0.05 * abs(c)))
# ATTACK: nousee ylös, kaksoisnyrkki-isku alas (osuma 0,5 s = kuva 12), palautuu (1,25 s = 30 kuvaa)
new_action("ATTACK", False)
UP = merge({"Hips": (-3, 0, 0), "Spine1": (-6, 0, 0), "Spine2": (-8, 0, 0), "Neck": (4, 0, 0), "Head": (6, 0, 0)},
           lr({"UpperArm": swing(-135), "ForeArm": swing(-45), "Clavicle": swing(0)}),
           lr({"UpperLeg": swing(8), "LowerLeg": swing(14)}))
HIT = merge({"Hips": (10, 0, 0), "Spine1": (22, 0, 0), "Spine2": (26, 0, 0), "Neck": (-10, 0, 0), "Head": (-14, 0, 0)},
            lr({"UpperArm": swing(20), "ForeArm": swing(-6)}),
            lr({"UpperLeg": swing(-18), "LowerLeg": swing(30)}))
REST = {}
pose(0, REST)
pose(4, merge({"Spine2": (-3, 0, 0)}, lr({"UpperArm": swing(-20)})))   # lähtö
pose(9, UP)
pose(11, UP)
pose(12, HIT, (0, -0.06, -0.06))
pose(16, HIT, (0, -0.06, -0.06))
pose(22, merge({"Spine2": (6, 0, 0)}, lr({"UpperArm": swing(-20)})))
pose(30, REST)
# HIT: säpsähdys taakse (0,5 s)
new_action("HIT", False)
pose(0, REST)
pose(3, merge({"Spine1": (-8, 0, 4), "Spine2": (-10, 0, 6), "Neck": (6, 0, 0), "Head": (10, 8, 0)}, lr({"UpperArm": swing(14)})), (0, 0.03, 0))
pose(12, REST)
# DIE: polvet taipuvat, koko vartalo kaatuu eteen vatsalleen (juuren kierto) ja kädet ottavat vastaan (1,4 s)
new_action("DIE", False)
pose(0, REST)
pose(8, merge({"Hips": (10, 0, 0), "Spine1": (14, 0, 0), "Spine2": (14, 0, 0), "Neck": (6, 0, 0), "Head": (10, 0, 0)},
              lr({"UpperLeg": swing(-35), "LowerLeg": swing(60), "UpperArm": swing(-20)})), (0, -0.02, -0.22), (8, 0, 0))
pose(20, merge({"Hips": (8, 0, 0), "Spine1": (10, 0, 0), "Spine2": (8, 0, 0), "Neck": (6, 0, 0), "Head": (10, 0, 0)},
               lr({"UpperLeg": swing(-20), "LowerLeg": swing(40), "UpperArm": swing(-75), "ForeArm": swing(-20)})), (0, -0.05, -0.05), (58, 0, 0))
pose(32, merge({"Hips": (2, 0, 0), "Spine1": (4, 0, 0), "Spine2": (4, 0, 0), "Neck": (4, 0, 0), "Head": (12, 0, 6)},
               lr({"UpperLeg": swing(-6), "LowerLeg": swing(18), "UpperArm": swing(-95), "ForeArm": swing(-15)})), (0, -0.10, 0.34), (88, 0, 0))
bpy.ops.object.mode_set(mode="OBJECT")
for act in bpy.data.actions:
    for fc in act.fcurves:
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR" if act.name in ("WALK", "RUN", "IDLE") else "BEZIER"
bpy.context.scene.frame_start = 0
bpy.context.scene.frame_end = 48

report["actions"] = [a.name for a in bpy.data.actions]
report["vertex_groups"] = len(obj.vertex_groups)

if preview:
    # esikatselukuvat: kuva ja kuva-aika per animaatio, sivu- ja etunäkymä
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = 420
    sc.render.resolution_y = 420
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.2, 0.2, 0.22)
    cd = bpy.data.cameras.new("c")
    cd.type = "ORTHO"
    cd.ortho_scale = 3.2
    cam = bpy.data.objects.new("c", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    shots = [("IDLE", 0), ("WALK", 6), ("WALK", 18), ("RUN", 4), ("ATTACK", 10), ("ATTACK", 13), ("HIT", 3), ("DIE", 20), ("DIE", 32)]
    for view, loc, rot in (("side", (6, 0, 1.0), (math.pi / 2, 0, math.pi / 2)), ("front", (0, -6, 1.0), (math.pi / 2, 0, 0))):
        cam.location = loc
        cam.rotation_euler = rot
        for name, fr in shots:
            arm.animation_data.action = bpy.data.actions[name]
            sc.frame_set(fr)
            sc.render.filepath = "%s_%s_%s_%d.png" % (preview, view, name, fr)
            bpy.ops.render.render(write_still=True)
    sys.exit(0)

obj.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88,
                          export_animations=True, export_animation_mode="ACTIONS", export_apply=False, export_yup=True,
                          export_def_bones=False)
with open(dst + ".report.json", "w", encoding="utf-8") as fh:
    json.dump(report, fh, ensure_ascii=False, indent=1)
print("PROCESSED", json.dumps(report, ensure_ascii=False))
