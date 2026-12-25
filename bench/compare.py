exec(open(os.path.join(os.path.dirname(os.environ["STEPS"]), "rivals.py")).read())
# Every round times each tool once, so whatever else the computer does falls on all of them alike.
def mid(v): return round(statistics.median(v), 1) if v else None
def worst(v): return round(sorted(v)[max(0, int(len(v) * 0.95 + 0.5) - 1)], 1) if v else None
move(700, 400); button(True); button(False); time.sleep(0.5); key(45); time.sleep(0.5); glide(0, 500)
out = {t.name: {"version": t.version, "picker": [], "first": [], "save": [], "area": [], "missed": 0} for t in tools}
for t in tools:
    if t.resident: start(t.resident, t.name + ".log")
time.sleep(5)
def busy():
    """Processor time everything on this computer has used, and all there was."""
    v = [int(x) for x in open("/proc/stat").readline().split()[1:9]]; return sum(v) - v[3] - v[4], sum(v)
b0 = busy()
for t in tools:
    if t.resident: out[t.name]["memory_idle_mb"] = round(pss(t.pids()), 1); out[t.name]["cpu0"] = spent(t.pids())
time.sleep(8)
b1 = busy(); others = round((b1[0] - b0[0]) / (b1[1] - b0[1]) * 100)
if others > 15: print(f"NOTE: other programs keep this computer {others}% busy; run this again when it's quiet.", flush=True)
for t in tools:
    if t.resident: out[t.name]["cpu_idle_percent"] = round((spent(t.pids()) - out[t.name].pop("cpu0")) / 80, 2)
for i in range(ROUNDS + 1):
    for t in tools[i % len(tools):] + tools[:i % len(tools)]:
        r = out[t.name]; v, base = watch(t.pick) if not t.blind else (None, None); shut = back(base, t.leave) if v else True
        s = saved(t, i)
        if i == 0: continue  # a first go to warm up
        if v and shut: r["first"].append(v[0]); r["picker"].append(v[1])
        elif not t.blind: r["missed"] += 1
        if s: r["save"].append(s[0]); r["save_size"], r["save_bytes"] = s[1], s[2]
        else: r["missed"] += 1
time.sleep(8)  # time to tidy up, for those that do
for t in tools:
    if t.resident: out[t.name]["memory_after_mb"] = round(pss(t.pids()), 1)
for i in range(ROUNDS + 1):
    for t in tools[i % len(tools):] + tools[:i % len(tools)]:
        r = out[t.name]
        if "area_cannot" in r: continue
        s = area(t, i)
        if s and i: r["area"].append(s[0]); r.setdefault("area_sizes", []).append(s[1]); r["area_bytes"] = s[2]
        elif not s: r["area_missed"] = r.get("area_missed", 0) + 1
        # Twice nothing at the start: it can't, and its own log says why.
        if i == 1 and r.get("area_missed") == 2: r["area_cannot"] = next((l.strip() for l in open(f"{T}/{t.name}.log") if "Critical" in l), "saved nothing") if t.resident else "saved nothing"
# The mouse over each open picker, and over none, in short turns.
SLICES = max(5, ROUNDS // 2); turns = [None] + tools; turns = [t for t in turns if not t or not t.blind]; costs = {t: [] for t in tools + [None]}
for i in range(SLICES):
    for t in turns[i % len(turns):] + turns[:i % len(turns)]:
        c = moving(t)
        if c: costs[t].append(c)
def cost(t): return dict(zip(("move_cpu_percent", "move_cpu_raw_percent", "move_clock_ghz"), (mid(v) for v in (zip(*costs[t]) if costs[t] else [()] * 3))), move_n=len(costs[t]))
nothing = cost(None)
for t in tools:
    r = out[t.name]; r.update(cost(t)); r["area_size"] = ", ".join(sorted(set(r.pop("area_sizes", [])))) or None
    if costs[t]: r["move_cpu_own_percent"] = round(r["move_cpu_percent"] - nothing["move_cpu_percent"], 1)
cpu_name = next(l.split(":")[1].strip() for l in open("/proc/cpuinfo") if l.startswith("model name"))
for r in out.values():
    for k in ("picker", "first", "save", "area"):
        v = r.pop(k); r[k + "_ms"], r[k + "_p95_ms"], r[k + "_n"] = mid(v), worst(v), len(v)
res = {"date": time.strftime("%Y-%m-%d"), "cpu": cpu_name, "gnome": tools[-1].version if tools[-1].name.startswith("GNOME") else "", "screen": "1920x1080", "rounds": ROUNDS, "others_busy_percent": others, "nothing_open": nothing, "tools": out}
json.dump(res, open(f"{OUT}/result.json", "w"), indent=1)
cols = [("picker_ms", "picker ms"), ("picker_p95_ms", "p95"), ("save_ms", "save ms"), ("save_p95_ms", "p95"), ("save_bytes", "bytes"), ("area_ms", "area ms"), ("area_p95_ms", "p95"), ("area_n", "n"), ("area_size", "size"), ("memory_idle_mb", "idle MB"), ("memory_after_mb", "used MB"), ("cpu_idle_percent", "idle cpu%"), ("move_cpu_percent", "move cpu%"), ("move_cpu_own_percent", "own cpu%"), ("move_n", "n"), ("missed", "missed")]
print("tool".ljust(16), *[c[1].rjust(10) for c in cols])
for n, r in out.items(): print(n.ljust(16), *[str(r.get(c[0], "-")).rjust(10) for c in cols], flush=True)
print("nothing open".ljust(16), nothing)
for n, r in out.items():
    if "area_cannot" in r: print(f"{n} can't save an area: {r['area_cannot']}")
