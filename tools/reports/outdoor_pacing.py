"""Ulkomaailman tahtimittari (V7, 4.12.2026): laskee datasta, paljonko ulkona on sisältöä ja miten se jakautuu tien varrelle.

Raportoi (ei sisällön nimiä, vain lukuja ja tunnuksia agentille):
- suunnitelman mittarit: tehtävät, puhuvat dialogit ulkona, kohtaamiset (kulkijaryhmät), pysyvät valinnat, sisätilat
- metsätien kiinnostavat kohdat tien suunnassa (x) ja aukot kävellen (walk_speed) ja juosten; yli 120 s aukot merkitään
- ulkona saatava XP (kulkijat kerran, löydöt arviolla) suhteessa muodon seuraavaan tasoon tasoilta 12-16 (tier 0 ja 1)

Käyttö: python tools/reports/outdoor_pacing.py [--json]
"""
import json
import math
import sys

D = "data/"


def load(n):
    return json.load(open(D + n, encoding="utf-8"))


bal, mons, life, quests, dia = load("balance.json"), load("monsters.json"), load("outdoor_life.json"), load("quests.json"), load("dialogue.json")
regions = load("regions.json")["regions"]
r6 = dict(regions["r6"])
r6.update(life["patch"]["r6"])
strip = r6["strip"]
walk = float(bal["player"]["walk_speed"])
run = float(bal["player"]["run_speed"])

# --- suunnitelman mittarit
outdoor_dialogues = set()
for sp in dia["speakers"].values():
    for e in sp:
        outdoor_dialogues.add(e["dialogue"])
for w in strip["wanderers"] + r6.get("wanderers", []):
    if "talk" in w:
        outdoor_dialogues.add(w["talk"]["dialogue"])
for did in dia["dialogues"]:
    if did.startswith(("own_", "ember_", "road_", "village_", "hideout_")):
        outdoor_dialogues.add(did)
groups = {}
for w in strip["wanderers"] + r6.get("wanderers", []):
    k = w.get("chance_key", w["id"].rstrip("0123456789") or w["id"])
    groups.setdefault(k, []).append(w)
choices = set()
for d in dia["dialogues"].values():
    for n in d["nodes"].values():
        for ch in n.get("choices", []):
            for e in ch.get("do", []):
                if "story" in e and e["story"] in ("feud_end", "bandit_deal", "mine_bar"):
                    choices.add(e["story"])
                if e.get("community") == "decide":
                    choices.add("decision:" + str(e.get("decision")))
metrics = {
    "tasks": len(quests["quests"]),
    "outdoor_dialogues": len(outdoor_dialogues),
    "encounter_groups": len(groups),
    "lasting_choices": len(choices),
    "interiors": 1,
}
targets = {"tasks": 25, "outdoor_dialogues": 30, "encounter_groups": 8, "lasting_choices": 3, "interiors": 1}

# --- metsätien kohdat tien suunnassa
pts = []
for rm in strip["rooms"]:
    pts.append((float(rm["x"]), "room:" + rm["id"]))
for w in strip["wanderers"]:
    pts.append((float(w["pos"][0]), "wanderer:" + w.get("chance_key", w["id"])))
for c in strip.get("caches", []):
    x = next((float(rm["x"]) for rm in strip["rooms"] if rm["id"] == c.get("room")), None)
    if x is not None:
        pts.append((x, "cache:" + c["id"]))
for pid, p in quests["places"].items():
    if "x" in p and "z_off" in p:
        pts.append((float(p["x"]), "place:" + pid))
pts.append((float(strip["village_x"]), "village"))
pts.sort()
seen = []
for x, k in pts:
    if not seen or abs(seen[-1][0] - x) > 6.0:
        seen.append([x, [k]])
    else:
        seen[-1][1].append(k)
gaps = []
prev = 0.0
for x, ks in seen:
    g = x - prev
    gaps.append({"from": round(prev), "to": round(x), "m": round(g), "walk_s": round(g / walk), "run_s": round(g / run), "long": g / walk > 120.0, "next": ks[:3]})
    prev = x

# --- XP ulkona
xp_once = 0.0
for w in strip["wanderers"] + r6.get("wanderers", []):
    m = mons.get(w["species"], {})
    if m.get("size_class") == "giant":
        continue
    xp_once += float(m.get("xp", 0))
prog = bal["progression"]
disc = float(prog["discovery_xp"]) * (len(strip["rooms"]) + len(quests["places"])) + float(prog["discovery_xp_observation"]) * 20


def growth(total, first, n):
    lo, hi = 0.5, 3.0
    for _ in range(80):
        g = (lo + hi) / 2
        s = first * n if abs(g - 1) < 1e-6 else first * (g ** n - 1) / (g - 1)
        lo, hi = (g, hi) if s < total else (lo, g)
    return (lo + hi) / 2


def need(tier, lvl, cap):
    t = prog["xp_tiers"][tier]
    g = growth(t["total"], t["first"], cap - 1)
    return round(t["first"] * g ** (lvl - 1))


xp_rows = []
for tier, cap in ((0, 20), (1, 24)):
    for lvl in (12, 14, 16):
        to_cap = sum(need(tier, l, cap) for l in range(lvl, cap))
        xp_rows.append({"tier": tier, "level": lvl, "xp_to_cap": to_cap, "outdoor_xp_share": round((xp_once + disc) / max(to_cap, 1), 2)})

rep = {"metrics": metrics, "targets": targets, "road_points": len(seen), "gaps": gaps, "xp_outdoor_once": round(xp_once), "xp_discovery_est": round(disc), "xp_vs_cap": xp_rows}
if "--json" in sys.argv:
    print(json.dumps(rep, ensure_ascii=False, indent=1))
else:
    print("mittarit (nyt / tavoite):", {k: f"{metrics[k]}/{targets[k]}" for k in metrics})
    print("metsätien kohtia:", len(seen), " pisin aukko:", max(g["m"] for g in gaps), "m")
    for g in gaps:
        print(f"  x {g['from']:>4} -> {g['to']:>4}: {g['m']:>3} m, kävellen {g['walk_s']:>3} s, juosten {g['run_s']:>3} s{'  PITKÄ' if g['long'] else ''}")
    print("XP ulkona kerran (kulkijat):", round(xp_once), " löydöt arviolta:", round(disc))
    for r in xp_rows:
        print(f"  tier {r['tier']} taso {r['level']}: katolle {r['xp_to_cap']} XP, ulkona saatavilla {r['outdoor_xp_share']:.0%}")
