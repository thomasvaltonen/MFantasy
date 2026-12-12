import bpy, sys
src = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, [m.name for m in o.data.materials] if o.type=='MESH' else '')
for m in bpy.data.materials:
    print("MAT", m.name, m.blend_method, getattr(m,'surface_render_method',None))
    if m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type=='BSDF_PRINCIPLED':
                print("  alpha", n.inputs['Alpha'].default_value, [l.from_node.type for l in n.inputs['Alpha'].links])
for im in bpy.data.images: print("IMG", im.name, im.size[0], im.size[1], im.alpha_mode)
