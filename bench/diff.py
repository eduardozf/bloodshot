#!/usr/bin/env python3
"""Shows what changed between two results: bench/diff.py results/OLD.json results/NEW.json"""
import json, sys
WHAT = [("picker_ms", "picker visible, ms"), ("picker_p95_ms", "  slowest 5%, ms"), ("save_ms", "whole screen saved, ms"), ("save_p95_ms", "  slowest 5%, ms"), ("area_ms", "area saved, ms"), ("area_p95_ms", "  slowest 5%, ms"),
        ("memory_idle_mb", "memory waiting, MB"), ("memory_after_mb", "memory after use, MB"), ("cpu_idle_percent", "processor waiting, %"), ("move_cpu_own_percent", "processor while picking, %")]
old, new = (json.load(open(p)) for p in sys.argv[1:3])
for r, name in ((old, "old"), (new, "new")): print(f"{name}: {r['date']}  {r['cpu']}  {r['rounds']} rounds  others {r.get('others_busy_percent', '?')}% busy")
if old["cpu"] != new["cpu"]: print("Different computers: only compare tools within one result.")
for tool in new["tools"]:
    a, b = old["tools"].get(tool), new["tools"][tool]
    if not a: continue
    print(f"\n{tool}  {a['version']} -> {b['version']}")
    for key, label in WHAT:
        x, y = a.get(key), b.get(key)
        if x is None or y is None: continue
        print(f"  {label:28}{x:>9} -> {y:<9}{f'{(y - x) / x * 100:+.0f}%' if x else ''}")
