# The picker lies over the live screen and the picture is taken after it has gone, so nothing of
# it may be left in the picture, and the window underneath must look as it did before.
def differ(p, base, x, y):
    """Pixels of p that aren't what base shows at (x, y)."""
    a, b, n, m = p.get_pixels(), base.get_pixels(), p.get_n_channels(), base.get_n_channels()
    bad, rows, most = 0, [], 0
    for row in range(p.get_height()):
        for col in range(0, p.get_width(), 2):
            i, j = row * p.get_rowstride() + col * n, (row + y) * base.get_rowstride() + (col + x) * m
            d = max(abs(a[i + k] - b[j + k]) for k in range(3))
            if d > 3: bad += 1; rows.append(row + y); most = max(most, d)
    if bad: print("  differs", bad, "rows", min(rows), max(rows), "by up to", most, flush=True)
    return bad

os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True); open(f"{HOME}/.config/bloodshot/config", "w").write("freeze-screen = no\n")
gset("org.gnome.desktop.interface", "enable-animations", "true")
gset("org.gnome.desktop.interface", "clock-format", "'24h'")
subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "cursor-blink", "false"])
under = window("bs.red", "#fafafa"); time.sleep(1.5)
app = start([BIN], "bloodshot.log"); time.sleep(1.2)
move(600, 400); button(True); button(False); time.sleep(0.3)
key(45); time.sleep(0.6)  # the first key only makes GNOME notice the keyboard
base = look("live-0"); time.sleep(0.6)
p = taken(lambda: run("grab/fullscreen?then=save"))  # the picker opens live
bad = []
for i in range(int(os.environ.get("TIMES") or 8)):
    open_picker("grab/area?then=save")
    if i == 0: look("live-1"); time.sleep(0.7)
    x, y, w, h = [(200, 60, 800, 500), (300, 80, 500, 300), (1700, 700, 500, 340), (640, 900, 640, 150)][i % 4]
    p = taken(lambda: drag(x, y, w, h))
    bad.append(differ(p, base, x, y) if size(p) == (w, h) else size(p))
    if p and (i < 4 or bad[-1]): p.savev(f"{OUT}/live-took-{i}.png", "png", [], [])
ok(bad == [0] * len(bad), "nothing of the picker is in the picture, and the window looks focused", bad)

# The picker goes for the picture, and comes back with it.
open_picker("grab/area?then=save"); key(44); until(lambda: not picker(), 2); until(picker, 10); time.sleep(0.5); look("live-2"); time.sleep(0.6)
for _ in range(3): nudge(40, 25)
look("live-3"); time.sleep(0.6)
under.terminate(); time.sleep(0.6)  # the window goes, but not from the frozen picture
p = taken(lambda: drag(300, 80, 500, 300)); ok(size(p) == (500, 300) and differ(p, base, 300, 80) == 0, "Z freezes the screen, and an area of that is exact", size(p))
open_picker("grab/area?then=save")
p = taken(lambda: key(28)); ok(size(p) == (3840, 1080), "Enter takes everything", size(p))
