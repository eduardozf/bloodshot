# Every annotation can be moved, resized and pointed, sliders can be dragged, and the ruler measures
# by itself. Needs one monitor's worth of plain window behind it.
def click(x, y): move(x, y); button(True); button(False); time.sleep(0.25)
def pull(x, y, dx, dy, look_as=None):
    move(x, y); button(True)
    for _ in range(12): nudge(dx / 12, dy / 12)
    if look_as: time.sleep(0.25); look(look_as); time.sleep(0.5)
    button(False); time.sleep(0.25)
def find(title):
    for l in subprocess.run(["xwininfo", "-root", "-tree"], capture_output=True, text=True).stdout.splitlines():
        if f'"{title}": ("bloodshot"' not in l: continue
        said = subprocess.run(["xwininfo", "-id", l.split()[0]], capture_output=True, text=True).stdout
        v = dict(q.strip().split(":", 1) for q in said.splitlines() if ":" in q)
        if "IsViewable" in said and int(v["Width"]) > 200: return [int(v[k]) for k in ("Absolute upper-left X", "Absolute upper-left Y", "Width", "Height")]
def saved():
    """What the editor would save now."""
    return taken(lambda: key(CTRL, S), 4)
def spots(p, c):
    """Where exactly this colour is."""
    b, n, r, out = p.get_pixels(), p.get_n_channels(), p.get_rowstride(), []
    for v in range(p.get_height()):
        row = b[v * r:v * r + p.get_width() * n]; i = row.find(bytes(c))
        while i >= 0:
            if i % n == 0: out.append((i // n, v))
            i = row.find(bytes(c), i + 1)
    return out
def red(p): return spots(p, (0xE5, 0x2B, 0x3F))
def box(p):
    r = red(p); return r and (min(x for x, _ in r), min(y for _, y in r), max(x for x, _ in r), max(y for _, y in r))
PAGE = (0xF4, 0xF4, 0xF4)
os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True); open(f"{HOME}/.config/bloodshot/config", "w").write("notifications = no\n")
window("bs.page", "#f4f4f4"); time.sleep(1.5); click(960, 500); key(125, 103)
for _ in range(8):
    time.sleep(0.6); under = look("tools-0")
    if same(pixel(under, 1300, 800), PAGE): break
    click(960, 500); key(125, 103)
time.sleep(0.4)
app = start([BIN], "bloodshot.log"); time.sleep(1.3)
open_picker("grab/area?then=edit"); drag(400, 200, 800, 500)
x, y, w, h = until(lambda: find("Bloodshot"), 10); time.sleep(0.5); print("editor", x, y, w, h)
CX, CY = x + w / 2, y + 46 + (h - 46) / 2 - 36
def at(px, py): return CX + (px - 400), CY + (py - 250)
STRIP = y + h - 112 + 17
N, V, R = 49, 47, 19

key(N); click(*at(200, 150)); look("tools-1-step"); time.sleep(0.5); a = saved(); b = box(a)
ok(b and b[0] < 215 and b[1] < 165 and b[2] > 230, "a number has a pointer, whose tip is where I clicked", b)
pull(*at(200, 150), -60, 200); c = box(saved()); ok(c[2] - b[2] in range(-3, 4) and c[0] < 150 and c[3] > 325, "its tip moves by itself", (b, c))
r = red(saved()); mid = [p for p in r if p[1] < 260]; cx, cy = (min(p[0] for p in mid if p[1] < 215) + max(p[0] for p in mid)) / 2, 0
pull(*at(b[2] - 19, 184), 200, 0); d = box(saved()); ok(d[2] - c[2] in range(190, 211) and abs(d[0] - c[0]) < 20, "and so does the number", (c, d)); look("tools-2-step"); time.sleep(0.5)
# Off the picture: it grows, with the page going on.
pull(*at(d[2] - 19, 184), 500, 0); p = saved(); print("size", size(p)); look("tools-3-out"); time.sleep(0.5)
ok(size(p)[0] > 850 and same(pixel(p, size(p)[0] - 1, 5), PAGE) and same(pixel(p, 820, 480), PAGE), "a number past the edge makes the picture larger, in the page's colour", (size(p), pixel(p, size(p)[0] - 1, 5)))
for _ in range(4): key(CTRL, 44); time.sleep(0.1)
key(V); time.sleep(0.2)

# Shapes: corners, sides, and a slider that follows the mouse.
key(R); pull(*at(100, 100), 200, 120); key(V); click(*at(200, 101)); a = box(saved())
pull(*at(300, 160), 60, 0); b = box(saved()); ok(b[2] - a[2] in range(57, 64) and b[3] == a[3], "a side stretches a box one way", (a, b))
pull(*at(360, 220), 40, 60); c = box(saved()); ok(c[2] - b[2] in range(37, 44) and c[3] - b[3] in range(57, 64) and c[:2] == b[:2], "a corner both ways", (b, c))
def thick(p): return sum(same(pixel(p, 250, v), (0xE5, 0x2B, 0x3F)) for v in range(85, 120))
p0 = thick(saved())
# The strip: 16 + 200 + 122 + buttons + 34 wide, in the middle. Its slider comes after the colours.
img = look("tools-4-box"); time.sleep(0.5)
def knob(img): return [u for u in range(int(x) + 100, int(x + w) - 100) if sum(pixel(img, u, int(STRIP))) > 735]
def slider(img):
    """Where the knob is: the last light thing before the buttons that isn't the white swatch."""
    accent = [u for u in range(int(x) + 100, int(x + w) - 100) if same(pixel(img, u, int(STRIP)), (0xDC, 0x1F, 0x3A))]
    run_, best = [], []
    for u in accent:
        run_ = run_ + [u] if run_ and u == run_[-1] + 1 else [u]
        if len(run_) > len(best) and len(run_) < 100: best = run_
    return best[-1] + 7
k = slider(img); move(k, STRIP); button(True); sizes = []
for _ in range(4): nudge(13, 0); time.sleep(0.12)
time.sleep(0.2); mid = look("tools-5-slide"); time.sleep(0.5); button(False); time.sleep(0.2); p1 = thick(saved())
ok(slider(mid) - k in range(46, 58), "the slider's knob follows the mouse while it's dragged", slider(mid) - k)
ok(p1 > p0 + 2, "and so does the line", (p0, p1)); key(CTRL, 44); time.sleep(0.2); ok(thick(saved()) == p0, "one undo takes the whole drag back", (p0, thick(saved())))
# Pen strokes too.
key(25); pull(*at(500, 100), 100, 100); key(V); click(*at(550, 150)); a = red(saved()); pull(*at(600, 200), 80, 80); b = red(saved()); far = max(max(u, v) for u, v in b if u > 480)
ok(max(u for u, v in b) - max(u for u, v in a) in range(76, 84), "a stroke is resized by its corner", (max(u for u, v in a), max(u for u, v in b)))
# A crop is final: what sticks out of it doesn't bring the rest back.
key(ESC); key(V); move(*at(700, 450)); pull(*at(700, 450), -350, -200); key(28); time.sleep(0.3); ok(size(saved()) == (350, 200), "a crop through a drawing stays that size", size(saved()))
ok(app.poll() is None, "it's still running"); print(open(f"{T}/bloodshot.log").read())
