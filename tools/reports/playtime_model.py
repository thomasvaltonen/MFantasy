"""Playtime model: estimated minutes of play per region and act.

Usage: python tools/reports/playtime_model.py [--md] [--write]

Agents cannot play the game, so the 20 h target (docs/core/kehityssuunnitelma_20h.md)
is tracked with this model. Inputs:
  - data via tools/reports/content_inventory.py (spaces, caches, nests, quests, dialogue)
  - debug/output/playthrough_report.json (route time of the walkthrough bot per region)
  - debug/output/encounters/<region>_s1.json (encounter census: classes per anchor)
  - the user's play log (APPDATA/Godot/app_userdata/Gorbave/playtest-log.json)
    for death frequency, which adds replayed time
Coefficients: tools/reports/playtime_model.json (edit there, not here).
--write stores the report in debug/output/playtime_report.md.
Output is agent-facing; chat reports use the totals only (spoiler rule).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from content_inventory import ROOT, inventory  # noqa: E402

COEF = json.load(open(os.path.join(ROOT, "tools", "reports", "playtime_model.json"), encoding="utf-8"))


def _read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def bot_route_s():
    """Shortest measured bot time per region over all playthrough reports."""
    out = {}
    rep = _read_json(os.path.join(ROOT, "debug", "output", "playthrough_report.json")) or []
    for run in rep:
        for seg in run.get("regions", []):
            t = seg.get("time_s")
            if t:
                r = seg["region"]
                out[r] = min(out.get(r, t), t)
    return out


def census(region):
    data = _read_json(os.path.join(ROOT, "debug", "output", "encounters", f"{region}_s1.json"))
    if not data:
        return None
    prof = COEF["encounter_profile"]
    counts = {}
    for a in data:
        cls = (a.get("judged", {}).get(prof) or {}).get("class")
        if cls:
            counts[cls] = counts.get(cls, 0) + 1
    return counts


def dialogue_region(key):
    # Cursed talkers live in r5; everything else is outdoors (r6) today.
    return "r5" if key.startswith("cursed_") else "r6"


def death_stats():
    """Deaths per played hour by region from the user's log (automation filtered)."""
    path = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Gorbave", "playtest-log.json")
    runs = _read_json(path) or []
    min_s = COEF["death"]["min_segment_s"]
    out = {}
    for r in runs:
        d = r.get("duration_s", 0)
        if d < min_s or r.get("death_cause") in (None, "", "Drowned"):
            continue  # short / drowning entries are mostly automated intro runs
        s = out.setdefault(r.get("region", "?"), {"deaths": 0, "s": 0.0})
        s["deaths"] += 1
        s["s"] += d
    return out


def observed_crossing_min():
    """Median life length of lives that ended in r2 = upper bound for crossing r1 (repeat player)."""
    path = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Gorbave", "playtest-log.json")
    runs = _read_json(path) or []
    vals = sorted(r["duration_s"] / 60 for r in runs
                  if r.get("region") == "r2" and r.get("duration_s", 0) >= COEF["death"]["min_segment_s"])
    return vals[len(vals) // 2] if vals else None


def model():
    inv = inventory()
    c = COEF
    routes = bot_route_s()
    deaths = death_stats()
    dlg = inv["dialogues"]
    rows = {}
    for rid, r in inv["regions"].items():
        m = {}
        route = routes.get(rid, c["default_route_s"].get(rid, 60))
        m["route"] = route * c["bot_time_factor"] / 60
        m["explore"] = r["spaces"] * c["min_per_space"]
        m["finds"] = (r["caches"] * c["min_per_cache"] + r["landmarks"] * c["min_per_landmark"]
                      + r["treasure_rooms"] * c["min_per_treasure_room"] + r["giants"] * c["min_per_giant"])
        m["nests"] = r["nests"] * c["min_per_nest"]
        cen = census(rid)
        if cen:
            m["encounters"] = sum(n * c["engage_share"][k] * c["encounter_min"][k] for k, n in cen.items())
        else:
            m["encounters"] = r["wanderers"] * c["min_per_wanderer_no_census"]
        words = sum(v["words"] for k, v in dlg.items() if dialogue_region(k) == rid)
        nodes = sum(v["nodes"] for k, v in dlg.items() if dialogue_region(k) == rid)
        m["dialogue"] = words / c["dialogue_wpm"] + nodes * c["dialogue_node_s"] / 60
        if rid == "r6":
            m["quests"] = len(inv["quests"]) * (c["quest_overhead_min"] + c["quest_goal_min"])
        m["evolution"] = c["evolutions_by_region"].get(rid, 0) * c["evolution_min"]
        base = sum(m.values())
        m["rest_eat"] = base * c["rest_eat_share"]
        content = sum(m.values())
        ds = deaths.get(rid)
        replay = 0.0
        if ds and ds["s"] > 0:
            per_min = ds["deaths"] / (ds["s"] / 60)
            avg_seg = ds["s"] / ds["deaths"] / 60
            replay = content * per_min * avg_seg * c["death"]["lost_share_of_segment"]
        rows[rid] = {"parts": m, "content": content, "replay": replay,
                     "deaths_per_h": (ds["deaths"] / (ds["s"] / 3600)) if ds and ds["s"] else None,
                     "critical": content * c["critical"].get(rid, 0.5),
                     "act": c["act"].get(rid, "?"), "deaths": ds}
    cal = COEF.get("calibration", {})
    obs = observed_crossing_min()
    factor = 1.0
    if obs and rows.get("r1", {}).get("critical"):
        factor = obs * cal.get("first_time_factor", 1.5) / rows["r1"]["critical"]
        factor = max(cal.get("min_factor", 0.3), min(cal.get("max_factor", 1.5), factor))
    for r in rows.values():
        r["cal_content"] = r["content"] * factor
        r["cal_critical"] = r["critical"] * factor
    rows["_calibration"] = {"observed_r1_crossing_min": obs, "factor": factor}
    return rows


def report(rows, md=False):
    out = []
    head = ["region", "act", "content min", "critical min", "+deaths min", "route", "explore", "finds", "nests", "enc", "dialog", "quests"]
    out.append("| " + " | ".join(head) + " |" if md else "  ".join(f"{h:>12}" for h in head))
    if md:
        out.append("|" + "---|" * len(head))
    acts = {}
    calib = rows.get("_calibration", {})
    for rid, r in rows.items():
        if rid.startswith("_"):
            continue
        p = r["parts"]
        cells = [rid, r["act"], f"{r['content']:.0f}", f"{r['critical']:.0f}", f"{r['replay']:.0f}",
                 f"{p['route']:.0f}", f"{p['explore']:.0f}", f"{p['finds']:.0f}", f"{p['nests']:.0f}",
                 f"{p['encounters']:.0f}", f"{p['dialogue']:.0f}", f"{p.get('quests', 0):.0f}"]
        out.append("| " + " | ".join(cells) + " |" if md else "  ".join(f"{x:>12}" for x in cells))
        a = acts.setdefault(r["act"], [0.0, 0.0, 0.0, 0.0])
        a[0] += r["content"]; a[1] += r["critical"]; a[2] += r["cal_content"]; a[3] += r["cal_critical"]
    out.append("")
    tgt = COEF["targets_h"]
    tot = [0.0, 0.0, 0.0, 0.0]
    for act in ["I", "II", "III", "IV"]:
        a = acts.get(act, [0.0, 0.0, 0.0, 0.0])
        tot = [x + y for x, y in zip(tot, a)]
        out.append(f"act {act}: raw {a[0]/60:.1f} h (critical {a[1]/60:.1f}), calibrated {a[2]/60:.1f} h (critical {a[3]/60:.1f}) / target {tgt[act]} h")
    out.append(f"TOTAL: raw {tot[0]/60:.1f} h, calibrated {tot[2]/60:.1f} h (critical {tot[3]/60:.1f} h) / target {tgt['total']} h")
    obs = calib.get("observed_r1_crossing_min")
    out.append(f"Calibration: observed r1 crossing (repeat player, median) {obs if obs is None else round(obs, 1)} min, factor {calib.get('factor', 1):.2f}.")
    dph = {rid: round(r["deaths_per_h"], 1) for rid, r in rows.items() if not rid.startswith("_") and r.get("deaths_per_h")}
    out.append(f"Deaths per played hour (user log): {dph}")
    out.append("Death replay time is not counted in hours (replaying is not content); tune difficulty with the death rate instead.")
    return "\n".join(out)


if __name__ == "__main__":
    rows = model()
    md = "--md" in sys.argv or "--write" in sys.argv
    text = report(rows, md)
    print(text)
    if "--write" in sys.argv:
        with open(os.path.join(ROOT, "debug", "output", "playtime_report.md"), "w", encoding="utf-8") as f:
            f.write("# Kestomallin raportti (tools/reports/playtime_model.py)\n\n" + text + "\n")
