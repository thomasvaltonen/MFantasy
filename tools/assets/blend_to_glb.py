"""Blender-kehittäjätyökalu: muuntaa .blend-tiedoston GLB:ksi animaatioineen.
Käyttö: blender -b <tiedosto.blend> --python tools/assets/blend_to_glb.py -- <ulos.glb>
Tulostaa myös yhteenvedon (objektit, luurangot, animaatiot) lokiin."""
import sys
import bpy

out = sys.argv[sys.argv.index("--") + 1]
print("=== SUMMARY", bpy.data.filepath)
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, tuple(round(v, 3) for v in o.dimensions))
for a in bpy.data.armatures:
    print("ARMATURE", a.name, "bones=", len(a.bones))
for act in bpy.data.actions:
    print("ACTION", act.name, tuple(act.frame_range))
for m in bpy.data.materials:
    print("MATERIAL", m.name)
bpy.ops.export_scene.gltf(
    filepath=out,
    export_format="GLB",
    export_animations=True,
    export_apply=False,
    export_image_format="AUTO",
    export_yup=True,
)
print("=== EXPORTED", out)
