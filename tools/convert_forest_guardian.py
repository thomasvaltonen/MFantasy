"""Metsänvartijan (assets/_source/forest_guardian_owner, CC0; lähde poistettu 5.12.2026, tulos assets/generated/forest_guardian; palautus gitin historiasta) muunnos peliin: FBX -> yksi verkko, tekstuurit, 1,83 m korkeus, origo jalkojen välissä,
kasvot -Y (Blenderissä; Godotissa +Z). Tulos: assets/generated/forest_guardian/forest_guardian_static.glb (+ esikatselukuvat argumentin kansioon).
Käyttö: blender -b --python tools/convert_forest_guardian.py -- <repo-juuri> [esikatselukansio]"""
import bpy, sys, os, mathutils, math
args = sys.argv[sys.argv.index("--") + 1:]
root = args[0]
prev = args[1] if len(args) > 1 else ""
src = os.path.join(root, "assets/_source/forest_guardian_owner")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=os.path.join(src, "source/modelo final.fbx"))
tex = {"matt1": ("Mat1_Color_final.jpg", "Mat1_Normal.jpg"), "matt2": ("Mat2_Color_final.jpg", "Mat2_Normal.jpg")}
for m in bpy.data.materials:
    if m.name not in tex:
        continue
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    col = nt.nodes.new("ShaderNodeTexImage")
    col.image = bpy.data.images.load(os.path.join(src, "textures", tex[m.name][0]))
    nt.links.new(col.outputs["Color"], bsdf.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeTexImage")
    nm.image = bpy.data.images.load(os.path.join(src, "textures", tex[m.name][1]))
    nm.image.colorspace_settings.name = "Non-Color"
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.9
    bsdf.inputs["Metallic"].default_value = 0.0
# Lähde on esittelyarkki: kirves ja kilpi seisovat erillään hahmon sivuilla. Ne jätetään pois (oma esine myöhemmin), samoin niiden
# koristeet (lehdet ja oksat samoissa verkoissa kuin pään koristeet): pisteet hahmon leveyden ulkopuolella poistetaan.
import bmesh
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.name in ("filo_hacha", "mango_hacha", "mano_escudo", "muneca_escudo"):
        bpy.data.objects.remove(o)
for o in [o for o in bpy.data.objects if o.type == "MESH"]:
    bm = bmesh.new()
    bm.from_mesh(o.data)
    mw = o.matrix_world
    bad = [v for v in bm.verts if not (-0.034 < (mw @ v.co).x < 0.033)]
    bmesh.ops.delete(bm, geom=bad, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
meshes = [o for o in bpy.data.objects if o.type == "MESH" and len(o.data.vertices) > 0]
for o in bpy.data.objects:
    if o.type != "MESH":
        o.select_set(False)
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
ob.name = "forest_guardian"
for o in list(bpy.data.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o)
vs = [ob.matrix_world @ v.co for v in ob.data.vertices]
mn = mathutils.Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
mx = mathutils.Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
print("BBOX", tuple(mn), tuple(mx))
h = mx.z - mn.z
# keskikohta: pään (rungon) x ja y, koska oikea käsi roikkuu jalkojen tasolle asti (jalkojen keskiarvo vinoutuisi)
head = [v for v in vs if v.z > mn.z + h * 0.9]
cx = sum(v.x for v in head) / len(head)
cy = sum(v.y for v in head) / len(head)
s = 1.83 / h
for v in ob.data.vertices:
    w = ob.matrix_world @ v.co
    v.co = mathutils.Vector(((w.x - cx) * s, (w.y - cy) * s, (w.z - mn.z) * s))
ob.matrix_world = mathutils.Matrix.Identity(4)
ob.data.update()
out = os.path.join(root, "assets/generated/forest_guardian/forest_guardian_static.glb")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=False, export_yup=True)
print("OUT", out, "tris", len(ob.data.polygons))
if prev:
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_WORKBENCH"
    scn.display.shading.color_type = "TEXTURE"
    scn.render.resolution_x = 700
    scn.render.resolution_y = 900
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scn.collection.objects.link(cam)
    scn.camera = cam
    for name, ang in (("front", 0.0), ("side", 90.0)):
        a = math.radians(ang)
        cam.location = (math.sin(a) * 4.5, -math.cos(a) * 4.5, 0.95)
        cam.rotation_euler = (math.radians(90), 0, a)
        scn.render.filepath = os.path.join(prev, "guardian_%s.png" % name)
        bpy.ops.render.render(write_still=True)
