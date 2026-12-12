"""Content inventory: what each region contains, compared with the 20 h plan.

Usage: python tools/reports/content_inventory.py [--md]

Reads data/*.json only (no engine). Counts per region: spaces, nests,
wanderers, caches, landmarks, treasure rooms, transitions; and game-wide:
quests, dialogues (nodes and words), species, forms, skills (hidden),
equipment. Targets come from docs/core/kehityssuunnitelma_20h.md luku 2.2.
The playtime model (tools/reports/playtime_model.py) imports `inventory()`.
Output is agent-facing (content names allowed); never paste it into chat.
"""
import json
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
TARGETS = {"regions": 10, "quests": 85, "dialogues": 50, "species": 75,
           "skills": 80, "hidden_skill_share": 0.33}


def load(name):
    with open(os.path.join(ROOT, "data", name), encoding="utf-8") as f:
        return json.load(f)


def _n(x):
    return len(x) if isinstance(x, (list, dict)) else 0


def dialogue_stats():
    d = load("dialogue.json")["dialogues"]
    out = {}
    for key, v in d.items():
        nodes = v.get("nodes", {})
        words = 0
        for n in nodes.values():
            words += len(n.get("text", "").split())
            for c in n.get("choices", []):
                words += len(c.get("text", "").split())
        out[key] = {"nodes": len(nodes), "words": words}
    return out


def region_stats():
    regions = load("regions.json")
    regions = regions.get("regions", regions)
    spaces = load("spaces.json")
    out = {}
    for rid, r in regions.items():
        sp = spaces.get(rid, {}) if isinstance(spaces.get(rid), dict) else {}
        out[rid] = {
            "name": r.get("name", rid),
            "spaces": _n(sp.get("spaces")) or _n(r.get("spaces")),
            "nests": max(_n(r.get("nests")), _n(sp.get("nests"))),
            "wanderers": max(_n(r.get("wanderers")), _n(sp.get("wanderers"))),
            "caches": _n(r.get("caches")),
            "landmarks": _n(r.get("landmarks")),
            "treasure_rooms": _n(r.get("treasure_rooms")),
            "transitions": _n(r.get("transitions")),
            "giants": _n(r.get("giants")),
        }
    # Outdoor additions live in outdoor_life.json (patch per region, extras).
    ol = load("outdoor_life.json")
    for rid, patch in (ol.get("patch") or {}).items():
        if rid in out and isinstance(patch, dict):
            out[rid]["wanderers"] += _n(patch.get("wanderers"))
            out[rid]["caches"] += _n(patch.get("caches"))
            out[rid]["landmarks"] += _n(patch.get("sites"))
    return out


def inventory():
    ev = load("evolutions.json")
    forms = {k: v for k, v in ev.items() if isinstance(v, dict)}
    sk = load("skills.json")
    skills = {k: v for k, v in sk.get("skills", sk).items() if isinstance(v, dict)}
    mon = load("monsters.json")
    species = {k: v for k, v in mon.get("species", mon).items() if isinstance(v, dict)}
    q = load("quests.json")["quests"]
    eq = load("equipment.json")
    items = eq.get("items", eq)
    return {
        "regions": region_stats(),
        "dialogues": dialogue_stats(),
        "quests": list(q.keys()) if isinstance(q, dict) else [x.get("id") for x in q],
        "species": len(species),
        "forms_by_tier": _by_tier(forms),
        "skills": len(skills),
        "hidden_skills": sum(1 for v in skills.values() if v.get("hidden")),
        "equipment": len(items) if isinstance(items, (list, dict)) else 0,
    }


def _by_tier(forms):
    out = {}
    for v in forms.values():
        t = v.get("tier", 0)
        out[t] = out.get(t, 0) + 1
    return dict(sorted(out.items()))


def report(inv, md=False):
    lines = []
    row = (lambda *c: "| " + " | ".join(str(x) for x in c) + " |") if md else (lambda *c: "  ".join(f"{x!s:>10}" for x in c))
    lines.append(row("region", "spaces", "nests", "wander", "caches", "landm", "vault", "trans", "giants"))
    if md:
        lines.append("|" + "---|" * 9)
    for rid, r in inv["regions"].items():
        lines.append(row(rid, r["spaces"], r["nests"], r["wanderers"], r["caches"], r["landmarks"],
                         r["treasure_rooms"], r["transitions"], r["giants"]))
    lines.append("")
    t = TARGETS
    hid = inv["hidden_skills"] / max(1, inv["skills"])
    lines.append(f"regions {len(inv['regions'])}/{t['regions']}  quests {len(inv['quests'])}/{t['quests']}  "
                 f"dialogues {len(inv['dialogues'])}/{t['dialogues']}  species {inv['species']}/{t['species']}  "
                 f"skills {inv['skills']}/{t['skills']} (hidden {hid:.0%} / {t['hidden_skill_share']:.0%})  "
                 f"forms by tier {inv['forms_by_tier']}  equipment {inv['equipment']}")
    return "\n".join(lines)


if __name__ == "__main__":
    print(report(inventory(), md="--md" in sys.argv))
