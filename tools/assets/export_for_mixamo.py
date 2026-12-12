"""Blender-kehittäjätyökalu: valmistelee riggaamattoman mallin Mixamoa varten.
Käyttö: blender -b --python tools/assets/export_for_mixamo.py -- <sisään.glb> <ulos_kansio> <nimi> [kolmioiden_tavoite]
Tekee: tuo glTF, poistaa armature- ja muut kuin mesh-objektit, yhdistää meshit, käyttää kaikki muunnokset (location/rotation/scale),
vie pelkän meshin FBX:nä (Y ylös, katsoo +Z:aan, tekstuurit upotettuina, path_mode COPY) sekä OBJ+MTL+tekstuuri ZIP-pakettina."""
import os, sys, zipfile
import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, outdir, name = argv[0], argv[1], argv[2]
os.makedirs(outdir, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)

# 1) irrota meshit vanhemmistaan (säilytä muunnos) ja poista armature- ja muut kuin mesh-objektit
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o.parent is not None:
        m = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = m
removed = []
for o in list(bpy.data.objects):
    if o.type != 'MESH':
        removed.append((o.name, o.type))
        bpy.data.objects.remove(o, do_unlink=True)
print("REMOVED", removed)
meshes = [o for o in bpy.data.objects if o.type == 'MESH']
for o in meshes:
    for mod in list(o.modifiers):
        if mod.type == 'ARMATURE':
            o.modifiers.remove(mod)
    o.vertex_groups.clear()

# 2) yhdistä yhdeksi meshiksi ja käytä kaikki muunnokset
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
obj.name = name
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# 2b) valinnainen harvennus (kolmioiden tavoitemäärä argumenttina 4)
if len(argv) > 3:
    target = int(argv[3])
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    if tris > target:
        dec = obj.modifiers.new("Decimate", "DECIMATE")
        dec.ratio = target / tris
        bpy.ops.object.modifier_apply(modifier="Decimate")
        print("DECIMATED to", len(obj.data.polygons))

# 3) asento: jalat z=0:ssa, keskitetty x/y (Blender: Z ylös, hahmo katsoo -Y:hyn)
vs = [v.co for v in obj.data.vertices]
zmin = min(v.z for v in vs)
cx = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
cy = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
for v in obj.data.vertices:
    v.co = Vector((v.co.x - cx, v.co.y - cy, v.co.z - zmin))
obj.data.update()
size = obj.dimensions
print("SIZE", tuple(round(d, 3) for d in size), "verts", len(obj.data.vertices), "faces", len(obj.data.polygons),
      "tris", sum(len(p.vertices) - 2 for p in obj.data.polygons))

# 3a) yksinkertaista materiaali: värikuva suoraan Principled BSDF:n Base Coloriin (FBX-vienti tunnistaa vain tämän)
albedo = None
for node_mat in obj.data.materials:
    if node_mat and node_mat.use_nodes:
        for n in node_mat.node_tree.nodes:
            if n.type == "TEX_IMAGE" and n.image is not None and albedo is None:
                albedo = n.image
        # OBJ-vienti kertoi map_Kd:n, joten ensimmäinen kuvasolmu on värikuva
if albedo is not None:
    for node_mat in obj.data.materials:
        node_mat.use_nodes = True
        nt = node_mat.node_tree
        nt.nodes.clear()
        out_n = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = albedo
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out_n.inputs["Surface"])
        bsdf.inputs["Roughness"].default_value = 0.9
    print("ALBEDO", albedo.name)

# 3b) tallenna kuvat levylle (FBX:n upotus lukee tiedostot; glTF-kuvat ovat vain pakattuina)
tex_dir = os.path.join(outdir, "textures")
os.makedirs(tex_dir, exist_ok=True)
for img in bpy.data.images:
    if img.type == "IMAGE" and img.size[0] > 0 and img.name not in ("Render Result", "Viewer Node"):
        fn = (img.name if img.name.lower().endswith(".png") else img.name + ".png").replace(" ", "_")
        p = os.path.join(tex_dir, name + "_" + fn)
        img.filepath_raw = p
        img.file_format = "PNG"
        img.save()
        if img.packed_file is not None:
            img.unpack(method="REMOVE")  # glTF-kuvat ovat WebP-muodossa: upotetaan levylle tallennettu PNG, ei pakattua alkuperäistä
        img.filepath = p
        img.reload()
        print("TEX", p, os.path.getsize(p))

# 4) FBX: Y ylös, eteen katsoo +Z:aan (Blenderin -Y -> FBX +Z), tekstuurit upotettuina
fbx_path = os.path.join(outdir, name + ".fbx")
bpy.ops.object.select_all(action='DESELECT')
obj.select_set(True)
bpy.ops.export_scene.fbx(
    filepath=fbx_path, use_selection=True, object_types={'MESH'},
    axis_forward='-Z', axis_up='Y', apply_unit_scale=True, apply_scale_options='FBX_SCALE_ALL',
    bake_space_transform=True, add_leaf_bones=False, use_armature_deform_only=False,
    path_mode='COPY', embed_textures=True, mesh_smooth_type='FACE', use_mesh_modifiers=True,
    bake_anim=False)
print("FBX", fbx_path, os.path.getsize(fbx_path))

# 5) OBJ + MTL + tekstuuri -> ZIP
obj_dir = os.path.join(outdir, name + "_obj")
os.makedirs(obj_dir, exist_ok=True)
tex_names = []
for img in bpy.data.images:
    if img.type == 'IMAGE' and img.size[0] > 0 and img.name not in ("Render Result", "Viewer Node"):
        fn = (img.name if img.name.lower().endswith((".png", ".jpg", ".jpeg")) else img.name + ".png")
        fn = fn.replace(" ", "_")
        p = os.path.join(obj_dir, fn)
        img.filepath_raw = p
        img.file_format = 'PNG' if fn.lower().endswith(".png") else 'JPEG'
        img.save()
        tex_names.append(fn)
obj_path = os.path.join(obj_dir, name + ".obj")
bpy.ops.wm.obj_export(filepath=obj_path, export_selected_objects=True, forward_axis='NEGATIVE_Z', up_axis='Y',
                      export_materials=True, path_mode='COPY', export_uv=True, export_normals=True)
zip_path = os.path.join(outdir, name + "_obj.zip")
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(os.listdir(obj_dir)):
        z.write(os.path.join(obj_dir, f), f)
print("ZIP", zip_path, os.path.getsize(zip_path), "tekstuurit", tex_names)
