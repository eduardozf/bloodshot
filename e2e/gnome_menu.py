# The menu.
import ctypes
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

class Shape(ctypes.Structure): _fields_ = [("x", ctypes.c_short), ("y", ctypes.c_short), ("w", ctypes.c_ushort), ("h", ctypes.c_ushort), ("xhot", ctypes.c_ushort), ("yhot", ctypes.c_ushort), ("serial", ctypes.c_ulong), ("pixels", ctypes.POINTER(ctypes.c_ulong)), ("atom", ctypes.c_ulong), ("name", ctypes.c_char_p)]
X11, Fix = ctypes.CDLL("libX11.so.6"), ctypes.CDLL("libXfixes.so.3")
X11.XOpenDisplay.restype = ctypes.c_void_p; X11.XOpenDisplay.argtypes = [ctypes.c_char_p]; Fix.XFixesGetCursorImage.restype = ctypes.POINTER(Shape); Fix.XFixesGetCursorImage.argtypes = [ctypes.c_void_p]; Fix.XFixesQueryExtension.argtypes = [ctypes.c_void_p] * 3
dpy = X11.XOpenDisplay(None); e1, e2 = ctypes.c_int(), ctypes.c_int(); Fix.XFixesQueryExtension(dpy, ctypes.byref(e1), ctypes.byref(e2))
def shape():
    """The pointer's shape, as something to compare."""
    time.sleep(0.25); c = Fix.XFixesGetCursorImage(dpy).contents
    return (c.xhot, c.yhot, c.w, c.h, hash(tuple(c.pixels[i] for i in range(c.w * c.h))))
os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True); open(f"{HOME}/.config/bloodshot/config", "w").write("notifications = no\nmore-tools = yes\n")
PAGE = """
import gi; gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gdk
a = Gtk.Application(application_id='bs.bars'); c = Gtk.CssProvider()
c.load_from_string('window {background: #f4f4f4;} .a {background: #3050a0;} .b {background: #e4e4e4;}')
def go(a):
    w = Gtk.ApplicationWindow(application=a, title='bars', decorated=False, default_width=1000, default_height=700); f = Gtk.Fixed(); w.set_child(f)
    for cls, x, y, wd, ht in (('b', 300, 200, 60, 200), ('a', 500, 200, 120, 200)):
        b = Gtk.Box(); b.add_css_class(cls); b.set_size_request(wd, ht); f.put(b, x, y)
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), c, 900); w.maximize(); w.present()
a.connect('activate', go); a.run()
"""
key(ESC); key(ESC); time.sleep(0.4); start(["python3", "-c", PAGE], "bars.log"); time.sleep(1.8)
app = start([BIN], "bloodshot.log"); time.sleep(1.3)
BLUE = (0x30, 0x50, 0xA0)
for _ in range(8):
    under = look("ruler-0"); time.sleep(0.4)
    if any(same(pixel(under, u, 330), BLUE) for u in range(0, 1900, 20)): break
bx = next(u for u in range(1900) if same(pixel(under, u, 330), BLUE)); by = next(v for v in range(1000) if same(pixel(under, bx + 5, v), BLUE))
OX, OY = bx - 500, by - 200  # so that the dark bar is at 500, 200 of the capture
open_picker("grab/area?then=edit"); drag(OX, OY, 800, 500)
x, y, w, h = until(lambda: find("Bloodshot"), 10); time.sleep(0.5); print("editor", x, y, w, h)
CX, CY = x + w / 2, y + 46 + (h - 46) / 2 - 36
def at(px, py): return CX + (px - 400), CY + (py - 250)
STRIP = y + h - 112 + 17; WORDS, M, V, B1, B2 = 20, 50, 47, 2, 3
INK = (0x2F, 0x6F, 0xED)
def lines(p): return spots(p, INK)

move(x + 40, y + 24); hand = shape(); move(*at(100, 60)); cross = shape(); ok(hand != cross, "the pointer is a hand on a button", (hand[:4], cross[:4]))
# The menu.
key(ESC); key(ESC); key(ESC); time.sleep(0.5); move(1400, 200); subprocess.run([BIN], timeout=5); time.sleep(0.8); look("menu-1"); time.sleep(0.5)
mx, my, mw, mh = find("Bloodshot menu"); print("menu", mx, my, mw, mh); move(mx + 150, my + mh - 8 - 34 - 13 - 17); ok(shape() == hand, "and on the menu"); button(True); button(False); time.sleep(0.5); look("menu-2"); time.sleep(0.5)
ok(find("Bloodshot menu")[3] > mh + 30, "More shows more", (mh, find("Bloodshot menu")))
move(mx + 45, my + 40); time.sleep(0.3); look("menu-3"); time.sleep(0.5); button(True); button(False); time.sleep(0.9); a = look("menu-4"); time.sleep(0.4); p = drag(300, 300, 200, 120); time.sleep(1.2); ok(find("Bloodshot") is not None, "Area starts a capture")
ok(app.poll() is None, "it's still running"); print(open(f"{T}/bloodshot.log").read())
