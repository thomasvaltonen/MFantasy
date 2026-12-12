"""Quality coverage of creatures: animations (Q7) and voices (Q9).

Usage: python tools/reports/coverage_audit.py [region ...] [--strict]

Reads data/*.json only (no engine). For every species that appears in a
region (any string equal to a species id inside that region's entries in
regions.json / spaces.json), checks:
  - animations: the species' model (models.json) has logical anims
    idle, walk, telegraph, death (jog/sprint optional: walk is reused);
    a missing hit is listed as flinch_only (code fallback Enemy._flinch),
    goblin-kind models carry the player's built-in set
  - voice: audio.json voices.species or voices.families gives a sound;
    falling back to voices.default (generic growl) counts as a gap
Giants use voices.giant and are skipped for voice.
--strict exits 1 on any gap in the listed regions (default: r1, the
starting area, where new quality work lands first).
Output is agent-facing (species ids are content; keep them out of chat).
"""
import json
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
REQUIRED_ANIMS = ["idle", "walk", "telegraph", "hit", "death"]


def load(name):
    with open(os.path.join(ROOT, "data", name), encoding="utf-8") as f:
        return json.load(f)


def strings(node):
    if isinstance(node, str):
        yield node
    elif isinstance(node, dict):
        for k, v in node.items():
            yield k
            yield from strings(v)
    elif isinstance(node, list):
        for v in node:
            yield from strings(v)


def species_by_region(species):
    out = {}
    for fname in ("regions.json", "spaces.json"):
        data = load(fname)
        data = data.get("regions", data) if isinstance(data, dict) else data
        if not isinstance(data, dict):
            continue
        for rid, body in data.items():
            if rid.startswith("_"):
                continue
            found = out.setdefault(rid, set())
            for s in strings(body):
                if s in species:
                    found.add(s)
    return out


def audit(regions=None):
    mon = load("monsters.json")
    species = {k: v for k, v in mon.get("species", mon).items() if isinstance(v, dict) and not k.startswith("_")}
    models = load("models.json")
    models = models.get("models", models)
    voices = load("audio.json")["voices"]
    by_region = species_by_region(species)
    rows = {}
    for rid in sorted(by_region):
        if regions and rid not in regions:
            continue
        for sp in sorted(by_region[rid]):
            cfg = species[sp]
            mdl = models.get(cfg.get("model", ""), {}) if isinstance(models, dict) else {}
            anims = mdl.get("anims", {}) if isinstance(mdl, dict) else {}
            missing = [a for a in REQUIRED_ANIMS if a not in anims]
            if isinstance(mdl, dict) and mdl.get("kind") == "goblin":
                missing = []   # the player's goblin model: its animation set is built in (UAL), not mapped in models.json
            soft = [a for a in missing if a == "hit"]   # Enemy._flinch leans the model back when there is no hit animation
            missing = [a for a in missing if a != "hit"]
            if not mdl:
                missing = ["<model missing>"]
            voice = voices["species"].get(sp) or voices.get("families", {}).get(cfg.get("family", ""))
            giant = bool(cfg.get("giant")) or cfg.get("size_class") == "giant"
            rows.setdefault(rid, []).append({
                "species": sp, "model": cfg.get("model"), "missing_anims": missing, "flinch_only": soft,
                "voice": voice or (None if not giant else voices.get("giant")), "giant": giant,
            })
    return rows


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    strict = "--strict" in sys.argv
    rows = audit(args or None)
    gaps = 0
    tot = {"species": 0, "anim_ok": 0, "voice_ok": 0}
    for rid, lst in rows.items():
        print(f"== {rid}: {len(lst)} species")
        for r in lst:
            tot["species"] += 1
            a_ok = not r["missing_anims"]
            v_ok = r["voice"] is not None
            tot["anim_ok"] += a_ok
            tot["voice_ok"] += v_ok
            if r["flinch_only"]:
                tot["flinch_only"] = tot.get("flinch_only", 0) + 1
            if not (a_ok and v_ok):
                gaps += 1
                print(f"  {r['species']:<24} model={r['model']:<20} anims_missing={r['missing_anims']} voice={'generic' if not v_ok else r['voice']}")
    print(f"TOTAL species-in-region {tot['species']}, anims complete {tot['anim_ok']} (hit by code flinch {tot.get('flinch_only', 0)}), own voice {tot['voice_ok']}, gaps {gaps}")
    if strict and gaps:
        sys.exit(1)


if __name__ == "__main__":
    main()
