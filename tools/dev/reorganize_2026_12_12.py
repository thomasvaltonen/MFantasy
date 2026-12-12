"""Repo reorganisation of 12.12.2026 (re-runnable on a newer main): moves files with `git mv` and rewrites every path that
names them in tracked text files. The root CLAUDE.md is left alone on purpose.

Run from the repo root:  python -I tools/dev/reorganize_2026_12_12.py [--dry]
Idempotent: files already at their new place are skipped, and the rewrite only touches old paths.
"""
import os
import re
import subprocess
import sys

DRY = "--dry" in sys.argv
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)

# --- debug/: tools by purpose --------------------------------------------------------------------------------------------
DEBUG = {
    "play": "play_at_species play_evolution play_forest play_form play_ghost play_intro play_outdoor play_r2_to_r3 play_r2_to_r4 play_tribe",
    "bugs": "bug_list bug_mark bug_open",
    "runs": ("bot_run eco_run hunt_run chase_quality playthrough_run soak_run showcase_run intro_run outdoor_flow_run region_build_profile "
             "difficulty_report matchup_report strength_table fps_probe fps_stress fps_walk forest_route_fps forest_proto city_perf city_census "
             "route_census den_balance encounter_probe encounter_whatif prop_audit_run prop_summary room_reach den_response walk_area"),
    "probes": ("bore_probe brood_probe chest_probe cover_probe den_probe hole_probe nav_probe nav_probe2 pit_probe pool_probe route_probe "
               "shaft_probe slope_probe stuck_probe visitor_probe whisper_probe wyrm_probe nav_grid floor_grid flat_scan island_check mesh_check "
               "space_los near_props room_floors spider_path territory_map enemy_map air_map cam_repro kit_aabb bone_axes list_anims "
               "measure_model model_info model_size club_test"),
    "shots": ("ability_shot brood_shots city_shots den_gap_shot dialogue_shot evo_show_shot evo_tree_shot form_pose_shot form_shot gate_shot "
              "glow_shot lava_shots loading_shot loot_shot map_shots menu_shot mesh_shots move_shot nest_shots outdoor_top panels_shots "
              "point_shot pool_wake_shots prologue_shots room_shot ruins_shot scene_shot skill_shot sneak_shot space_shots species_lineup "
              "stash_shot start_shot style_slice swim_start_shots transition_shot tribe_shots ui_final ui_layout ui_menus ui_shots "
              "village_shot wyrm_shots zoom_shot effect_show form_compare camera_forms intro_seam bake_form_icons"),
    "views": "asset_view enemy_view form_view hall_view model_view model_preview prop_view region_view rig_view",
}
DEBUG_PY = {"ui_montage.py": "shots", "prologue_montage.py": "shots"}
# screenshot and report folders written by the tools: out of the import (debug/output/.gdignore), kept in git
OUTPUT_DIRS = ["ui_ref", "ui_shots", "spaces", "nests", "mesh", "kit", "style_slice", "generated", "bugfix", "bugfix2", "bugfix3", "bugfix4",
               "tribes", "encounters", "maps", "prop_audit", "brood", "lava", "wyrm", "seam", "ui_options", "prologue", "_tmpshots", "_tmp"]
OUTPUT_FILES = ["playtime_report.md", "playtime_report.json", "playthrough_report.json", "content_inventory_report.md"]

# --- tools/: helpers by purpose; the commands people type (run_tests.js, godot.cmd, gen_regions.js, bake_sites.gd, import_generated.py,
# package_mac.py, audit_assets.py, playthrough.js) stay in tools/ itself ---------------------------------------------------------
TOOLS = {
    "assets": ("blend_to_glb.py blender_preview.py blender_process.py convert_forest_guardian.py export_for_mixamo.py import_meshy_props.py "
               "make_city_lite.py make_icon_vector.py make_player_skin.py measure_assets.gd measure_obj.gd list_nodes.gd rig_ape.py rig_beast.py "
               "rig_goblin.py rig_lizard.py rig_spider.py rig_wyrm.py bake_autorig.gd bake_brute.gd bake_brute2.gd bake_meshy.gd prep_golems.gd "
               "prep_necromancer.gd slice_icon_sheets.py slice_skill_icons.py trim_tree_roots.py gen_reliefs.py"),
    "ui": "compose_noir.py gen_ui_theme_noir.gd",
    "audio": ("aiff_read.py extend_ambience.py gen_intro_audio.py gen_outdoor_ambience.py import_owner_sfx.py import_ui_sfx.py "
              "synth_ambience.py synth_sfx.py trim_long_sfx.py"),
    "reports": ("content_inventory.py coverage_audit.py encounter_census.js encounter_targets.py encounter_targets.json outdoor_pacing.py "
                "playtime_model.py playtime_model.json"),
    "data": "gen_items_extra.py gen_skills_extra.py migrate_equipment_slots.py",
    "world": "gen_city_cave.gd city_cave.json",
    "dev": "_inspect.py _inspect2.py",
}

MOVES = []   # (old, new) for single files
DIR_MOVES = []   # (old dir, new dir)


TRACKED = set(subprocess.run(["git", "ls-files"], capture_output=True, text=True, encoding="utf-8").stdout.splitlines())


def tracked(path):
    return path in TRACKED


for cat, names in DEBUG.items():
    for n in names.split():
        for ext in [".gd", ".gd.uid", ".tscn"]:
            MOVES.append(("debug/%s%s" % (n, ext), "debug/%s/%s%s" % (cat, n, ext)))
for f, cat in DEBUG_PY.items():
    MOVES.append(("debug/" + f, "debug/%s/%s" % (cat, f)))
for d in OUTPUT_DIRS:
    DIR_MOVES.append(("debug/" + d, "debug/output/" + d))
for f in OUTPUT_FILES:
    MOVES.append(("debug/" + f, "debug/output/" + f))
for cat, names in TOOLS.items():
    for n in names.split():
        for ext in ["", ".uid"] if n.endswith(".gd") else [""]:
            MOVES.append(("tools/%s%s" % (n, ext), "tools/%s/%s%s" % (cat, n, ext)))
# the test world is a game scene (start screen "Test world"), not a test: it lives with the other worlds
for ext in ["test_world.gd", "test_world.gd.uid", "test_world.tscn"]:
    MOVES.append(("testworld/" + ext, "world/test_world/" + ext))
MOVES.append(("HANDOFF.md", "docs/plans/kilo/HANDOFF.md"))


def git(*a):
    if DRY:
        print("git", *a)
        return
    subprocess.run(["git", *a], check=True)


done = []
for old, new in MOVES:
    if os.path.exists(old) and tracked(old):
        os.makedirs(os.path.dirname(new), exist_ok=True)
        git("mv", old, new)
        done.append((old, new))
    elif os.path.exists(old):   # untracked leftover (engine-made .uid etc.): move it along on disk
        os.makedirs(os.path.dirname(new), exist_ok=True)
        if not DRY:
            os.replace(old, new)
for old, new in DIR_MOVES:
    if not os.path.isdir(old):
        continue
    files = subprocess.run(["git", "ls-files", old], capture_output=True, text=True).stdout.split()
    for f in files:
        if f.endswith(".import"):   # the output folder is not imported any more: the import records go
            git("rm", "-q", "--cached", f)
            if not DRY:
                os.remove(f)
            continue
        nf = new + f[len(old):]
        os.makedirs(os.path.dirname(nf), exist_ok=True)
        git("mv", f, nf)
    for dp, _dn, fn in os.walk(old, topdown=False):   # untracked files in the folder (ignored shots) follow it
        for x in fn:
            src = os.path.join(dp, x)
            if x.endswith(".import"):
                if not DRY:
                    os.remove(src)
                continue
            dst = new + src.replace("\\", "/")[len(old):]
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if not DRY:
                os.replace(src, dst)
        if not DRY:
            try:
                os.rmdir(dp)
            except OSError:
                pass
    done.append((old, new))
if not DRY:
    os.makedirs("debug/output", exist_ok=True)
    open("debug/output/.gdignore", "w").close()
    for f in ["debug/.gitkeep"]:
        if tracked(f):
            git("rm", "-q", f)

# --- rewrite references ------------------------------------------------------------------------------------------------------
TEXT_EXT = (".gd", ".tscn", ".tres", ".js", ".py", ".json", ".md", ".cfg", ".cmd", ".txt", ".gdshader", ".html", ".yaml", ".godot")
SKIP = {"CLAUDE.md", "tools/dev/reorganize_2026_12_12.py"}   # the root CLAUDE.md is not edited (its owner's rule); data/CLAUDE.md and the others are


def patterns():
    pairs = []
    for old, new in MOVES:
        pairs.append((old, new))
    for old, new in DIR_MOVES:
        pairs.append((old, new))
    # longest first, so debug/ui_shots.gd is matched before the folder debug/ui_shots
    pairs.sort(key=lambda p: -len(p[0]))
    out = []
    for old, new in pairs:
        is_dir = (old, new) in DIR_MOVES
        tail = r"(?=[/\\\"'`\s)\],;:*]|$)" if is_dir else r"(?![A-Za-z0-9_]|\.[A-Za-z0-9_])"
        # the path either starts a string or follows res:// or a separator; not part of a longer name
        # a bare root file name (HANDOFF.md) must not match after a folder, or a second run rewrites docs/plans/kilo/HANDOFF.md again
        lead = r"(?<![A-Za-z0-9_.-])" if "/" in old else r"(?<![A-Za-z0-9_./\\-])"
        out.append((old, re.compile(lead + re.escape(old) + tail), new))
        for sep in (["\\", "\\\\"] if "/" in old else []):   # Windows-style mentions in commands: tools\x.py and tools\\x.py
            out.append((old.replace("/", sep), re.compile(r"(?<![A-Za-z0-9_.-])" + re.escape(old.replace("/", sep)) + tail), new.replace("/", sep)))
    return out


PATS = patterns()
files = subprocess.run(["git", "ls-files"], capture_output=True, text=True, encoding="utf-8").stdout.splitlines()   # after the moves
changed = 0
for f in files:
    if f in SKIP or not f.endswith(TEXT_EXT) or f.startswith("addons/") or not os.path.isfile(f):
        continue
    try:
        s = open(f, encoding="utf-8").read()
    except (UnicodeDecodeError, OSError):
        continue
    t = s
    for key, rx, new in PATS:
        if key in t:
            t = rx.sub(lambda _m, n=new: n, t)
    if t != s:
        changed += 1
        if DRY:
            print("rewrite", f)
        else:
            open(f, "w", encoding="utf-8", newline="").write(t)
print("moved %d, rewrote %d files" % (len(done), changed))

# --- scripts that found the repo or a sibling from their own place ------------------------------------------------------------
FIXES = {
    "tools/ui/compose_noir.py": [('os.path.dirname(os.path.abspath(__file__)), "..", "assets"', 'os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets"')],
    "tools/audio/synth_ambience.py": [('os.path.dirname(__file__), "..", "assets"', 'os.path.dirname(__file__), "..", "..", "assets"')],
    "tools/reports/content_inventory.py": [('os.path.join(os.path.dirname(__file__), ".."))', 'os.path.join(os.path.dirname(__file__), "..", ".."))')],
    "tools/reports/coverage_audit.py": [('os.path.join(os.path.dirname(__file__), ".."))', 'os.path.join(os.path.dirname(__file__), "..", ".."))')],
    "tools/reports/encounter_targets.py": [('os.path.join(os.path.dirname(__file__), ".."))', 'os.path.join(os.path.dirname(__file__), "..", ".."))'),
                                           ('os.path.join("tools", "encounter_targets.json")', 'os.path.join("tools", "reports", "encounter_targets.json")')],
    "tools/reports/playtime_model.py": [('os.path.join(ROOT, "tools", "playtime_model.json")', 'os.path.join(ROOT, "tools", "reports", "playtime_model.json")')],
    "tools/audio/gen_intro_audio.py": [('os.path.dirname(os.path.dirname(os.path.abspath(__file__)))', 'os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))')],
    "tools/assets/gen_reliefs.py": [('os.path.dirname(os.path.dirname(os.path.abspath(__file__)))', 'os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))')],
    "tools/assets/import_meshy_props.py": [('ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))', 'ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))'),
                                           ('os.path.join(ROOT, "tools", "blender_process.py")', 'os.path.join(ROOT, "tools", "assets", "blender_process.py")')],
    "tools/assets/make_city_lite.py": [('ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))', 'ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))')],
    "tools/assets/trim_tree_roots.py": [('ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))', 'ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))')],
    "tools/import_generated.py": [('os.path.join(ROOT, "tools", "export_for_mixamo.py")', 'os.path.join(ROOT, "tools", "assets", "export_for_mixamo.py")'),
                                  ('os.path.join(ROOT, "tools", "blender_process.py")', 'os.path.join(ROOT, "tools", "assets", "blender_process.py")')],
    "tools/audit_assets.py": [('"debug/ui_")', '"debug/output/")')],
    "tools/playthrough.js": [("fs.writeFileSync(`debug/playthrough_${s}.log`, log);", "fs.mkdirSync('debug/output', { recursive: true });\n  fs.writeFileSync(`debug/output/playthrough_${s}.log`, log);")],
    "debug/openworld/shots.gd": [('save_png("res://debug/openworld/%s.png" % arg)', 'save_png(_out("%s.png" % arg))'),
                                 ('save_png("res://debug/openworld/%s.png" % kv[0])', 'save_png(_out("%s.png" % kv[0]))'),
                                 ("\nfunc _ready()", "\n## Pictures go to debug/output/openworld/ (not imported).\nfunc _out(file: String) -> String:\n\tDirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(\"res://debug/output/openworld\"))\n\treturn \"res://debug/output/openworld/\" + file\n\n\nfunc _ready()")],
    "debug/openworld/talk.gd": [('save_png("res://debug/openworld/dialogue.png")', 'save_png(_out_png())'),
                                ("\nfunc _ready()", "\nfunc _out_png() -> String:\n\tDirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(\"res://debug/output/openworld\"))\n\treturn \"res://debug/output/openworld/dialogue.png\"\n\n\nfunc _ready()")],
    ".gitignore": [("debug/playthrough_*.log\ndebug/playthrough_report.json", "debug/output/playthrough_*.log\ndebug/output/playthrough_report.json\n\n# test runner logs and junit XML (tools/run_tests.js)\ntests/results/\nsim_*.log\nsim_*.xml\n\n# Python caches\n__pycache__/\n*.pyc")],
}
for f, subs in FIXES.items():
    if not os.path.isfile(f):
        continue
    s = open(f, encoding="utf-8").read()
    t = s
    for a, b in subs:
        if b not in t:
            t = t.replace(a, b)
    if t != s and not DRY:
        open(f, "w", encoding="utf-8", newline="").write(t)
# tracked Python caches go (they are rebuilt on every run)
for f in sorted(TRACKED):
    if "/__pycache__/" in f or f.startswith("__pycache__/"):
        if os.path.exists(f):
            git("rm", "-q", "--cached", f)
