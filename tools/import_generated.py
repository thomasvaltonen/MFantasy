"""Tekoälymallien tuontiputki. Käyttö: python tools/import_generated.py [tiedostonimi_osa]
Lukee kansion `assets/_source/incoming/` (5.12.2026; aiemmin _source/generated) GLB-tiedostot. Jokaisen vieressä on samanniminen .txt, jossa on kolme riviä:
  1. mikä (esim. "Spider Queen")   2. työkalu (esim. "TRELLIS.2")   3. ihmismäinen: kyllä / ei
Jos .txt puuttuu, se luodaan: mikä tiedostonimestä, työkalu TRELLIS.2, ihmismäisyys "ei" (tarkista malli ja korjaa tarvittaessa).
Vaiheet: (1) alkuperäinen kopioidaan kansioon assets/_source/incoming/, (2) Blender käsittelee (tools/assets/blender_process.py: kevennys,
tekstuurit, matta materiaali, origo, mittakaava, riggaus rakenteen mukaan) -> assets/generated/<tunnus>.glb, (3) tila kirjataan
data/generated.json:iin (tunnus, tyyppi, kolmiot, mitat, rigi, tila: valmis / tarvitsee_mixamon / epäonnistui + syy).
Ihmismäiset: Mixamo-valmistelu (tools/assets/export_for_mixamo.py) kansioon assets/_source/incoming/mixamo/; tila "tarvitsee_mixamon".
Pelikäyttö (models.json, monsters.json) ja CREDITS.md ovat käsin hallittuja ja tarkistetaan testissä (tests/fast/test_generated.gd)."""
import json
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KEEP_DIR = os.path.join(ROOT, "assets", "_source", "incoming")
SRC_DIR = KEEP_DIR   # sisääntulokansio ja arkisto ovat sama (22.11.: erillinen "generated glb models" oli kaksoiskappale); lisää uusi <nimi>.glb ja <nimi>.txt tähän
OUT_DIR = os.path.join(ROOT, "assets", "generated")
REG = os.path.join(ROOT, "data", "generated.json")
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 4.5\blender.exe")

BOSS_WORDS = ("queen", "king", "lord", "hydra", "dragon", "boss", "titan", "colossus")
OBJECT_WORDS = ("chest", "barrel", "crate", "torch", "statue", "altar", "table", "chair", "lamp", "sword", "shield", "cauldron", "obelisk", "brazier")


def slug(name):
    s = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")
    return s or "model"


def read_sidecar(path_txt, stem):
    if not os.path.exists(path_txt):
        what = re.sub(r"[-_]+$", "", stem).strip()
        with open(path_txt, "w", encoding="utf-8") as fh:
            fh.write("%s\nTRELLIS.2\nei\n" % what)
    lines = [l.strip() for l in open(path_txt, encoding="utf-8").read().splitlines() if l.strip()]
    lines += [""] * (3 - len(lines))
    return {"what": lines[0], "tool": lines[1] or "TRELLIS.2", "humanoid": lines[2].lower() in ("kyllä", "kylla", "yes", "true", "1")}


def classify(info):
    if info["humanoid"]:
        return "humanoid"
    w = info["what"].lower()
    if any(k in w for k in OBJECT_WORDS):
        return "object"
    if any(k in w for k in BOSS_WORDS):
        return "boss"
    return "creature"


def run_blender(args):
    return subprocess.run([BLENDER, "-b", "--python"] + args, capture_output=True, text=True, timeout=900)


def main():
    only = sys.argv[1].lower() if len(sys.argv) > 1 else ""
    os.makedirs(KEEP_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    reg = json.load(open(REG, encoding="utf-8")) if os.path.exists(REG) else {}
    for fn in sorted(os.listdir(SRC_DIR)):
        if not fn.lower().endswith(".glb") or (only and only not in fn.lower()):
            continue
        stem = fn[:-4]
        info = read_sidecar(os.path.join(SRC_DIR, stem + ".txt"), stem)
        kind = classify(info)
        mid = slug(info["what"])
        entry = {"file": fn, "what": info["what"], "tool": info["tool"], "humanoid": info["humanoid"], "type": kind, "id": mid}
        if os.path.abspath(SRC_DIR) != os.path.abspath(KEEP_DIR):
            shutil.copy2(os.path.join(SRC_DIR, fn), os.path.join(KEEP_DIR, fn))
        out = os.path.join(OUT_DIR, mid + ".glb")
        rep_path = os.path.join(OUT_DIR, mid + ".report.json")
        if kind == "humanoid":
            md = os.path.join(KEEP_DIR, "mixamo")
            r = run_blender([os.path.join(ROOT, "tools", "assets", "export_for_mixamo.py"), "--", os.path.join(SRC_DIR, fn), md, mid, "20000"])
            entry["status"] = "tarvitsee_mixamon" if r.returncode == 0 else "epäonnistui"
            entry["reason"] = "ihmismäinen: lataa %s Mixamoon (kansio assets/_source/incoming/mixamo), vie rigattuna ja animaatioiden kanssa takaisin" % mid
        else:
            r = run_blender([os.path.join(ROOT, "tools", "assets", "blender_process.py"), "--", os.path.join(SRC_DIR, fn), out, kind, rep_path])
            if r.returncode != 0 or not os.path.exists(out):
                entry["status"] = "epäonnistui"
                entry["reason"] = (r.stderr or r.stdout)[-400:]
            else:
                rep = json.load(open(rep_path, encoding="utf-8"))
                entry.update({"status": "valmis", "tris": rep["tris_after"], "tris_before": rep["tris_before"], "dims": rep["dims"], "rig": rep["rig"], "actions": rep.get("actions", [])})
            if os.path.exists(rep_path):
                os.remove(rep_path)
        reg[mid] = entry
        print("%s: %s %s" % (fn, entry["status"], entry.get("reason", "")))
    with open(REG, "w", encoding="utf-8") as fh:
        json.dump(reg, fh, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
