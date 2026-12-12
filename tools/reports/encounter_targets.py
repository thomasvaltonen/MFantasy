"""Check encounter census results against the ecosystem targets (V6).

Usage: python tools/reports/encounter_targets.py [region ...]   (default: every region in the targets file)

Reads debug/output/encounters/<region>_s1.json written by
`node tools/reports/encounter_census.js <region> 1 3` and the rules in
tools/reports/encounter_targets.json. Exit code 1 if any rule fails or the census is
missing, so it can gate a commit or a night report. Output is agent-facing.
"""
import hashlib
import json
import os
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))


def load(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return json.load(f)


def changed_inputs(region):
    """Data files that differ from what the census was measured with (None: the census recorded no inputs)."""
    path = os.path.join("debug", "output", "encounters", f"{region}_s1.inputs.json")
    if not os.path.exists(os.path.join(ROOT, path)):
        return None
    changed = []
    for name, digest in load(path).items():
        with open(os.path.join(ROOT, name), "rb") as f:
            now = hashlib.sha1(f.read().replace(b"\r\n", b"\n")).hexdigest()
        if now != digest:
            changed.append(name)
    return changed


def check_region(region, rules):
    path = os.path.join("debug", "output", "encounters", f"{region}_s1.json")
    if not os.path.exists(os.path.join(ROOT, path)):
        return [(False, f"{region}: census missing ({path})")]
    anchors = {a["anchor"]: a for a in load(path)}
    results = []
    changed = changed_inputs(region)
    if changed is None or changed:
        why = "no recorded inputs" if changed is None else "changed since: " + ", ".join(changed)
        results.append((False, f"{region}: census out of date ({why}); run node tools/reports/encounter_census.js {region} 1 3"))
    for rule in rules:
        kind = rule["kind"]
        if kind == "count":
            prof = rule["profile"]
            hits = [k for k, a in anchors.items() if k.startswith(rule["anchors"])
                    and (a["judged"].get(prof) or {}).get("class") in rule["classes"]]
            ok = len(hits) >= rule["min"]
            msg = f"{rule['anchors']}* {prof} in {rule['classes']}: {len(hits)} (min {rule['min']})"
        else:
            a = anchors.get(rule["anchor"])
            if a is None:
                results.append((False, f"{rule['anchor']}: anchor missing"))
                continue
            if kind == "joined_max":
                n = a.get("joined", 0)
                ok = n <= rule["max"]
                msg = f"{rule['anchor']} joined {n} (max {rule['max']})"
            else:
                cls = (a["judged"].get(rule["profile"]) or {}).get("class")
                ok = cls is not None and (cls in rule["in"] if "in" in rule else cls not in rule["not_in"])
                want = f"in {rule['in']}" if "in" in rule else f"not in {rule['not_in']}"
                msg = f"{rule['anchor']} {rule['profile']}: {cls} ({want})"
        results.append((ok, f"{region}: {msg} - {rule.get('why', '')}"))
    return results


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    targets = {k: v for k, v in load(os.path.join("tools", "reports", "encounter_targets.json")).items() if not k.startswith("_")}
    regions = sys.argv[1:] or list(targets)
    failed = 0
    for region in regions:
        for ok, msg in check_region(region, targets.get(region, [])):
            print(("PASS " if ok else "FAIL ") + msg)
            failed += 0 if ok else 1
    print(f"{failed} failing")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
