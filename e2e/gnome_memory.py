# Whether memory stays level however long it runs: many captures, pickers, editors and copies.
# With a build made by `blood build bloodshot.main --asan`, whatever is never given back is listed too.
app = start([BIN], "bloodshot.log"); time.sleep(1.5)
move(600, 400); button(True); button(False); time.sleep(0.3); key(45); time.sleep(0.3)
def pid_of(word):
    """This session's own process: suites may run side by side."""
    for p in subprocess.run(["pgrep", "-f", word], capture_output=True, text=True).stdout.split():
        try:
            if T.encode() in open(f"/proc/{p}/environ", "rb").read(): return int(p)
        except OSError: pass
xserver = pid_of("Xwayland.*mutter-Xwaylandauth")
def mb(pid): return round(sum(int(l.split()[1]) for l in open(f"/proc/{pid}/smaps_rollup") if l.startswith("Pss:")) / 1024, 1)
def files(): return len(os.listdir(f"/proc/{app.pid}/fd"))
ROUNDS = 5; log = [(mb(app.pid), files(), mb(xserver))]
print("start: MB, open files, X server MB", log[0], flush=True)
for r in range(ROUNDS):
    for i in range(12):
        what = i % 4
        if app.poll() is not None: print("ended with", app.poll(), "before step", r * 12 + i, open(f"{T}/bloodshot.log").read()[-1500:], flush=True); raise SystemExit
        if what == 0: taken(lambda: run("grab/fullscreen?then=save"))
        if what == 1: run("grab/area?then=copy,thumbnail"); time.sleep(0.4); drag(200 + 9 * i, 100, 500, 300); time.sleep(0.4)
        if what == 2: run("grab/area"); time.sleep(0.4); button(True); nudge(90, 60); key(ESC); button(False)
        if what == 3: run("grab/fullscreen?then=edit"); time.sleep(0.8); key(CTRL, 46); time.sleep(0.15)  # Ctrl+C closes it
    time.sleep(6)  # older captures get packed while nothing happens
    log.append((mb(app.pid), files(), mb(xserver))); print("after", (r + 1) * 12, log[-1], flush=True)
half = log[len(log) // 2 + 1:]
ok(app.poll() is None, "it's still running")
if "asan" not in BIN:  # that keeps freed memory on purpose, to catch its use
    ok(max(v[0] for v in half) - min(v[0] for v in half) < 12, "memory levels off", log)
    ok(half[-1][2] - half[0][2] < 12, "the X server keeps nothing either", log)
ok(log[-1][1] <= log[1][1], "no file stays open", log)
run("quit"); until(lambda: app.poll() is not None, 20)
said = open(f"{T}/bloodshot.log").read()
ok(app.poll() == 0 and "Sanitizer" not in said, "it ends cleanly, with nothing left behind", f"{app.poll()} {said[:6000]}")
