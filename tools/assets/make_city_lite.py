"""Lighter copies of the dwarf kit shapes for the city (no textures; the originals' materials are used).
Run: blender -b --python tools/assets/make_city_lite.py"""
import bpy, os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUDGET = {"ruined_wall": 900, "ruined_pillar": 800, "ruined_floor": 300, "cobblestone_floor_tile": 500, "ruined_arch": 3000,
          "stone_rubble": 1200,
          # carved pieces seen close up: about a quarter of the delivered 40 000, harder cuts tore their surfaces
          "stone_pillar": 7000, "guardian_statue": 14000, "broken_stone_pillar": 9000, "fallen_ruins": 10000, "open_stone_chest": 10000,
          "stone_altar": 10000, "stone_barrel": 7000, "stone_bench": 8000, "stone_bowl": 7000, "stone_brazier": 8000, "stone_chest": 10000,
          "stone_fire_pit": 9000, "stone_jar": 7000, "stone_pedestal": 8000, "stone_sarcophagus": 10000, "stone_torch_bracket": 5000,
          "stone_urn": 7000, "stone_wall": 10000, "stone_workbench_anvil": 10000}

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
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "assets", "city_lite", "dwarf_%s.glb" % name), export_format="GLB",
                              export_materials="PLACEHOLDER")
