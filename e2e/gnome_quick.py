# Pictures that are put together from what the screen shows and from GNOME's own file, or taken
# while the mouse still rests, must be the same as if GNOME had taken them at the end.
import signal
FLIP = """
import gi, os, signal, sys; gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gdk, GLib
a = Gtk.Application(application_id='bs.flip'); colours = ['#d02020', '#2050d0', '#20a040']; at = [0]; film = [False]
c = Gtk.CssProvider()
def paint(): c.load_from_string('window, headerbar {background: %s;}' % colours[at[0] % 3])
def flip(): at[0] += 1; paint(); return True
def roll(): film[0] = not film[0]; return True
def tick(): film[0] and flip(); return True
def go(a):
    w = Gtk.ApplicationWindow(application=a, title='flip', default_width=1000, default_height=700); w.maximize(); paint()
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), c, 900); w.present()
    GLib.unix_signal_add(0, signal.SIGUSR1, flip); GLib.unix_signal_add(0, signal.SIGUSR2, roll); GLib.timeout_add(16, tick)
a.connect('activate', go); a.run()
"""
RED, BLUE, GREEN = (0xD0, 0x20, 0x20), (0x20, 0x50, 0xD0), (0x20, 0xA0, 0x40)
def line(p, x, y, w):
    """w pixels of a row, three bytes each. Whole rows compare much faster than their pixels."""
    n = p.get_n_channels(); i = y * p.get_rowstride() + x * n; b = bytearray(pixels(p)[i:i + w * n])
    if n == 4: del b[3::4]
    return bytes(b)
def colours(p):
    """Every colour in the picture."""
    return {tuple(row[i:i + 3]) for row in {line(p, 0, y, p.get_width()) for y in range(p.get_height())} for i in range(0, len(row), 3)}
def apart(p, base, x, y):
    """The places where p isn't what base shows at (x, y)."""
    w, out = p.get_width(), []
    for row in range(p.get_height()):
        a, b = line(p, 0, row, w), line(base, x, row + y, w)
        if a != b: out += [(col, row) for col in range(w) if a[col * 3:col * 3 + 3] != b[col * 3:col * 3 + 3]]
    return out
def left(): return [p for p in glob.glob(f"{HOME}/**/Screenshot*.png", recursive=True)]
def pull(x, y, w, h):
    move(x, y); button(True)
    for _ in range(10): nudge(w / 10, h / 10)
def go():
    """Opens the picker."""
    open_picker("grab/area?then=save")
def let_go():
    """The picture, and how long after the button it was there."""
    before = shots(); t = time.time(); rd("NotifyPointerButton", "(ib)", 0x110, False)
    while not shots() - before and time.time() < t + 6: time.sleep(0.002)
    ms = (time.time() - t) * 1000; new = shots() - before; time.sleep(0.2)
    return GdkPixbuf.Pixbuf.new_from_file(new.pop()) if new else None, ms

gset("org.gnome.desktop.interface", "enable-animations", "true")
flip = start(["python3", "-c", FLIP], "flip.log"); time.sleep(1.5)
if not os.environ.get("STILL"):  # the picker opens live
    os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True); open(f"{HOME}/.config/bloodshot/config", "a").write("freeze-screen = no\n")
app = start([BIN], "bloodshot.log"); time.sleep(1.2)
move(600, 400); button(True); button(False); time.sleep(0.3); key(45); time.sleep(0.6)
time.sleep(4)  # until the greeting has gone
base = look("quick-0"); time.sleep(0.8)
fast, got = [], {}
for name, x in (("left", 900), ("right", 2900)):
    move(x, 500); time.sleep(0.2)
    got[name] = taken(lambda: run("grab/fullscreen?then=save")); time.sleep(1.2)
# The last one's notes are still up when this one starts, and must not be in it.
got["right, right after another,"] = taken(lambda: run("grab/fullscreen?then=save,thumbnail")); time.sleep(0.4)
got["right, over its preview,"] = taken(lambda: run("grab/fullscreen?then=save")); time.sleep(6.5)
after = look("quick-1"); time.sleep(0.8)
for name, p in got.items():
    p.savev(f"{OUT}/quick-{name.split(",")[0]}-{len(name)}.png", "png", [], [])
    # The clock and the icons in the bar move on by themselves: as before will do, or as after.
    bad = set.intersection(*(set(apart(p, b, 0 if name == "left" else 1920, 0)) for b in (base, after))) if size(p) == (1920, 1080) else None
    ok(bad == set(), f"the {name} screen is exactly what GNOME shows", (size(p), bad and (len(bad), sorted(bad)[:3])))
ok(not left(), "GNOME's own file is cleared away", left())

go(); move(1500, 200); button(True)
for _ in range(10): nudge(90, 60)
time.sleep(0.4); p, ms = let_go(); time.sleep(0.8)
bad = apart(p, base, 1500, 200) if size(p) == (900, 600) else None
ok(bad == [], "an area across both screens is exact", (size(p), bad and len(bad))); fast.append(ms)
# The window is on one of the two screens; the areas are well inside it.
held = os.environ.get("STILL")  # with the extension, nothing changes while an area is picked
at = 0 if pixel(base, 900, 500) == RED else 1920
ok(pixel(base, at + 900, 500) == RED, "the test window is there", pixel(base, at + 900, 500))
go(); pull(at + 300, 300, 600, 400); time.sleep(0.4); p, ms = let_go(); time.sleep(0.6); fast.append(ms)
ok(size(p) == (600, 400) and colours(p) == {RED}, "a rested area is exact", (size(p), p and list(colours(p))[:4]))
go(); pull(at + 300, 300, 600, 400); time.sleep(0.4); flip.send_signal(signal.SIGUSR1); time.sleep(0.2); p, _ = let_go(); time.sleep(0.6)
ok(size(p) == (600, 400) and colours(p) == {RED if held else BLUE}, "what changes while the mouse rests is in the picture, unless the screen is held still", (size(p), p and list(colours(p))[:4]))
go(); pull(at + 300, 300, 600, 400); time.sleep(0.4); nudge(50, 30); p, _ = let_go(); time.sleep(0.6)
ok(size(p) == (650, 430) and colours(p) == {BLUE}, "a last move after resting counts", (size(p), p and list(colours(p))[:4]))
go(); pull(at + 300, 300, 600, 400); time.sleep(0.4); nudge(50, 30); time.sleep(0.1); nudge(-50, -30); time.sleep(0.3); flip.send_signal(signal.SIGUSR1); time.sleep(0.15); p, _ = let_go(); time.sleep(0.6)
ok(size(p) == (600, 400) and colours(p) == {BLUE if held else GREEN}, "so does coming back to the same area", (size(p), p and list(colours(p))[:4]))
flip.send_signal(signal.SIGUSR2); time.sleep(0.3); good, slow = [], 0
for i in range(4):
    # One colour is one frame: the window fades from colour to colour. The picker's shade would be darker.
    go(); pull(at + 300, 300, 600, 400); time.sleep(0.3); p, ms = let_go(); time.sleep(0.6); c = colours(p) if p else set(); slow = max(slow, ms)
    good.append((size(p) == (600, 400) and len(c) == 1 and sum(list(c)[0]) > 230) or (size(p), len(c), list(c)[:3]))
ok(good == [True] * 4, "over a film every picture is one whole frame", good)
flip.send_signal(signal.SIGUSR2); time.sleep(0.3)
go(); pull(at + 300, 300, 600, 400); time.sleep(0.4); key(ESC); time.sleep(0.3); button(False); time.sleep(0.4)
helpers = subprocess.run(["pgrep", "-f", os.path.dirname(os.path.realpath(BIN)) + "/bloodshot-frame"], capture_output=True, text=True).stdout.split()
mine = [h for h in helpers if T.encode() in open(f"/proc/{h}/environ", "rb").read()]
ok(not mine, "nothing goes on recording after Escape", mine)
print("  after the button, on two screens and on one:", *(round(v) for v in fast), "ms")
ok(max(fast) < 150, "both without waiting for GNOME's own file", fast)
