"""Meshy-esinemallien eräkäsittely (puut, talot, kylän esineet): assets/_source/incoming/<kansio>/Meshy_AI_model.glb (5.12.2026: tuodut lähteet poistettu, uudet tähän)
-> Blender (tools/assets/blender_process.py, tyyppi object: kevennys, 512 px, matta, origo pohjaan, pisin mitta 1 m) -> assets/<ulos>/<tunnus>.glb.
Käyttö: python tools/assets/import_meshy_props.py [--out outdoor_meshy] [--match 10k_Low_Poly|Clean_Big] [--force] [--only tunnus1,tunnus2]
Tunnus: kansion nimestä ilman etuliitettä Meshy_AI_(10k_Low_Poly_), päivämäärää ja hajautetta, pienellä. Mittakaava (metriä) ei ole tässä: se on datassa (data/outdoor_assets.json)."""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "assets", "_source", "incoming")
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 4.5\blender.exe")
args = sys.argv[1:]
out_name = args[args.index("--out") + 1] if "--out" in args else "outdoor_meshy"
match = args[args.index("--match") + 1].split("|") if "--match" in args else ["10k_Low_Poly", "Clean_Big"]
force = "--force" in args
only = args[args.index("--only") + 1].split(",") if "--only" in args else None
out_dir = os.path.join(ROOT, "assets", out_name)
DEFS = json.load(open(os.path.join(ROOT, "data", "outdoor_assets.json"), encoding="utf-8"))["assets"]
os.makedirs(out_dir, exist_ok=True)


def ident(folder):
    s = re.sub(r"^Meshy_AI_(10k_Low_Poly_)?", "", folder)
    s = re.sub(r"_2026\d{4}_.*$", "", s)
    return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")


report = {}
for folder in sorted(os.listdir(SRC)):
    p = os.path.join(SRC, folder, "Meshy_AI_model.glb")
    if not os.path.isfile(p) or not any(m in folder for m in match):
        continue
    tid = ident(folder)
    if only and tid not in only:
        continue
    dst = os.path.join(out_dir, tid + ".glb")
    if os.path.exists(dst) and not force:
        print("ohitetaan (valmis):", tid)
        continue
    rp = os.path.join(out_dir, "_" + tid + "_report.json")
    # budjetti rooleittain (24.11.: kevennys rikkoi kolmiot, joten budjetit nostettu lähelle lähteitä): talot 20000, isot puut 12000, kivikitti 40000 (lähteet 370 000-1 100 000 kolmiota), muut 10000.
    # Lähteet ovat 10k-malleja, joten 10000+ ei kevennä niitä lainkaan; ympäristömuuttuja OBJ_BUDGET ohittaa kaiken.
    d = DEFS.get(tid, {})
    big = d.get("kind") == "house" or (d.get("kind") == "tree" and d.get("size", 0) >= 8)
    dwarf = folder.startswith("Meshy_AI_Dwarf")
    budget = 20000 if d.get("kind") == "house" else 12000 if big else 40000 if dwarf else 10000
    env = dict(os.environ, OBJ_BUDGET=os.environ.get("OBJ_BUDGET", str(budget)), OBJ_TEX=str(1024 if (big or dwarf) else 512))
    r = subprocess.run([BLENDER, "-b", "--python", os.path.join(ROOT, "tools", "assets", "blender_process.py"), "--", p, dst, "object", rp], capture_output=True, text=True, timeout=900, env=env)
    ok = os.path.exists(dst)
    rep = json.load(open(rp)) if os.path.exists(rp) else {}
    if os.path.exists(rp):
        os.remove(rp)
    report[tid] = {"ok": ok, "kolmiot": rep.get("tris_after", rep.get("triangles")), "alkup_kolmiot": rep.get("tris_before")}
    print(tid, "OK" if ok else "VIRHE " + r.stderr[-300:], report[tid], flush=True)
json.dump(report, open(os.path.join(out_dir, "_tuontiraportti.json"), "w"), indent=1)
