"""Lighter copies of the dwarf kit shapes for the city block-out (no textures; the originals' materials are used).
Run: blender -b --python debug/city_lite/make_lite.py"""
import bpy, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUDGET = {"ruined_wall": 900, "ruined_pillar": 800, "ruined_floor": 300, "cobblestone_floor_tile": 500, "ruined_arch": 3000,
          "stone_rubble": 1200, "guardian_statue": 9000, "broken_stone_pillar": 3000, "fallen_ruins": 3000, "open_stone_chest": 3000,
          "stone_altar": 3000, "stone_barrel": 2000, "stone_bench": 2000, "stone_bowl": 2500, "stone_brazier": 2500, "stone_chest": 3000,
          "stone_fire_pit": 3000, "stone_jar": 2000, "stone_pedestal": 2500, "stone_sarcophagus": 3000, "stone_torch_bracket": 1200,
          "stone_urn": 2000, "stone_wall": 3000, "stone_workbench_anvil": 3000}

for name, budget in BUDGET.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "props_meshy", "dwarf_%s.glb" % name))
    for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=0.0008)
        bpy.ops.mesh.quads_convert_to_tris()
        bpy.ops.object.mode_set(mode="OBJECT")
        tris = len(ob.data.polygons)
        if tris > budget:
            mod = ob.modifiers.new("lite", "DECIMATE")
            mod.ratio = budget / tris
            bpy.ops.object.modifier_apply(modifier=mod.name)
        print("LITE %s %s: %d -> %d" % (name, ob.name, tris, len(ob.data.polygons)))
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "debug", "city_lite", "dwarf_%s.glb" % name), export_format="GLB",
                              export_materials="PLACEHOLDER")
