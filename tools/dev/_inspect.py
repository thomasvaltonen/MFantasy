import bpy, sys
src = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
tris = 0
verts = 0
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, tuple(round(x, 2) for x in o.dimensions))
    if o.type == 'MESH':
        o.data.calc_loop_triangles()
        tris += len(o.data.loop_triangles)
        verts += len(o.data.vertices)
print("TRIS", tris, "VERTS", verts)
for im in bpy.data.images:
    print("IMG", im.name, im.size[0], im.size[1])
for m in bpy.data.materials:
    print("MAT", m.name)
print("ARM", [a.name for a in bpy.data.armatures], "ACTIONS", [a.name for a in bpy.data.actions])
