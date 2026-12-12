"""Blender-työkalu: kuvat mallista (edestä, sivulta, ylhäältä, vinosti) tekstuurein, Workbench-renderöinnillä ilman käyttöliittymää.
Käyttö: blender -b --python tools/assets/blender_preview.py -- <sisään.glb> <ulos_kansio> [nimi]
Malli oletetaan jo käsitellyksi (Z ylös) tai tuoduksi suoraan glTF:stä (tuoja muuntaa Y ylös -> Z ylös). Kuvat: <nimi>_front/side/top/iso.png."""
import os
import sys
import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, outdir = argv[0], argv[1]
name = argv[2] if len(argv) > 2 else os.path.splitext(os.path.basename(src))[0]
os.makedirs(outdir, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
pts = []
for o in bpy.data.objects:
    if o.type == 'MESH':
        for c in o.bound_box:
            pts.append(o.matrix_world @ Vector(c))
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
ctr = (lo + hi) * 0.5
size = max((hi - lo).x, (hi - lo).y, (hi - lo).z)
sc = bpy.context.scene
sc.render.engine = 'BLENDER_WORKBENCH'
sc.render.resolution_x = 640
sc.render.resolution_y = 640
sc.display.shading.light = 'STUDIO'
sc.display.shading.color_type = 'TEXTURE'
sc.display.shading.show_shadows = False
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0.12, 0.12, 0.14)
cam_data = bpy.data.cameras.new("cam")
cam_data.type = 'ORTHO'
cam_data.ortho_scale = size * 1.25
cam = bpy.data.objects.new("cam", cam_data)
sc.collection.objects.link(cam)
sc.camera = cam
views = {"front": (0, -1, 0), "side": (1, 0, 0), "top": (0, 0, 1), "iso": (1, -1, 0.7)}
for vname, d in views.items():
    v = Vector(d).normalized()
    cam.location = ctr + v * size * 3.0
    direction = ctr - cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(outdir, "%s_%s.png" % (name, vname))
    bpy.ops.render.render(write_still=True)
print("PREVIEW", name, [round(x, 2) for x in (hi - lo)])
