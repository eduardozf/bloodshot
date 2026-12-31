# With the GNOME extension (STILL=1): the screen is held still while an area is picked, and the
# Print key works while one of GNOME's menus, the overview or a program's own menu is open.
MENU = """
import gi; gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gdk, GLib
a = Gtk.Application(application_id='bs.menu'); c = Gtk.CssProvider(); c.load_from_string('window, headerbar {background: #2050d0;} popover contents {background: #20a040;}')
def go(a):
    w = Gtk.ApplicationWindow(application=a, title='menu', default_width=900, default_height=600); w.maximize()
    b = Gtk.MenuButton(label='open', halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER); p = Gtk.Popover(); f = Gtk.Box(); f.set_size_request(400, 200); p.set_child(f); b.set_popover(p); w.set_child(b)
    p.connect('closed', lambda *x: print('closed', flush=True))
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), c, 900); w.present()
a.connect('activate', go); a.run()
"""
BLUE, GREEN = (0x20, 0x50, 0xD0), (0x20, 0xA0, 0x40)
def click(x, y): move(x, y); button(True); button(False); time.sleep(0.3)

os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True)
conf = lambda t: open(f"{HOME}/.config/bloodshot/config", "w").write("after-area = thumbnail\nsave-after-capture = yes\n" + t)
conf(""); key(ESC); key(ESC); time.sleep(0.5)
start(["python3", "-c", MENU], "menu.log"); time.sleep(2); click(1500, 900)
app = start([BIN], "bloodshot.log"); time.sleep(1.2)
def pick(name, x=700, y=8, w=520, h=400):
    ok(until(picker, 4), f"{name}: the picker opens"); time.sleep(0.35)
    def do(): drag(x, y, w, h)
    p = taken(do); time.sleep(0.25); ok(not picker(), f"{name}: and closes"); return p
# GNOME's own panel: notifications and calendar.
click(960, 15); time.sleep(0.4); want = look("still-0"); key(PRINT)
p = pick("calendar"); ok(size(p) == (520, 400), "calendar: a picture of the right size", size(p))
def alike(p, want, x, y): return p and want and max(abs(a - b) for u in range(5, p.get_width(), 31) for v in range(40, p.get_height(), 17) for a, b in zip(pixel(p, u, v), pixel(want, x + u, y + v)))
d = alike(p, want, 700, 8); ok(d is not None and d < 6, "calendar: the open panel is in it", d); p and p.savev(f"{OUT}/still-1.png", "png", [], [])
now = look("still-2"); ok(same(pixel(now, 900, 200), BLUE), "the desktop is back afterwards, without the panel", pixel(now, 900, 200))
# The menus at the right end of the bar.
time.sleep(0.3); click(1890, 15); time.sleep(0.4); want = look("still-3"); key(PRINT); p = pick("quick settings", 1500, 40, 400, 300)
d = alike(p, want, 1500, 40); ok(d is not None and d < 6, "quick settings: they're in it", d)
# A program's own menu, which goes as soon as something else has the keyboard.
time.sleep(0.3); click(960, 572); time.sleep(0.5); want = look("still-4"); key(PRINT); p = pick("menu", 700, 500, 500, 350)
green = p and sum(same(pixel(p, u, v), GREEN) for u in range(0, 500, 10) for v in range(0, 350, 10)); ok(green and green > 400, "menu: it's in the picture", green); p and p.savev(f"{OUT}/still-5.png", "png", [], [])
ok("closed" in heard("menu"), "menu: though it had long closed")
# The overview.
time.sleep(0.3); key(125); time.sleep(0.8); want = look("still-6"); key(PRINT); p = pick("overview", 300, 100, 600, 500)
d = alike(p, want, 300, 100); ok(d is not None and d < 6, "overview: it's in the picture", d)
# The whole screen, bar and all, without GNOME's recording sign.
time.sleep(0.4); click(960, 15); time.sleep(0.4); p = taken(lambda: key(SHIFT, PRINT)); time.sleep(0.3); p and p.savev(f"{OUT}/still-7.png", "png", [], [])
ok(size(p) == (1920, 1080), "whole screen with a menu open", size(p)); now = look("still-8"); ok(same(pixel(now, 900, 200), BLUE), "and the desktop is back")
# It's of the screen the pointer is on, also where X isn't told that it has moved: in the overview,
# and while a button is held.
def moved(name, at, do):
    want = look(f"still-over-{name}"); p = taken(do); p and p.savev(f"{OUT}/still-over-{name}-got.png", "png", [], [])
    d, other = (p and want and max(abs(a - b) for u in range(100, 1900, 200) for v in range(100, 1050, 150) for a, b in zip(pixel(p, u, v), pixel(want, there + u, v))) for there in (at, 1920 - at))
    ok(size(p) == (1920, 1080) and d is not None and d < 6 <= other, f"whole screen, the pointer moved: {name}", (size(p), d, other))
for name, before, x, at in (("in the overview, to the right", 900, 2900, 1920), ("in the overview, to the left", 2900, 900, 0)):
    time.sleep(0.6); click(before, 1000); key(125); time.sleep(0.8); move(x, 700); moved(name, at, lambda: key(SHIFT, PRINT))
time.sleep(0.6); click(300, 900); button(True); nudge(1400, -100); nudge(1200, -100); time.sleep(0.2)
moved("with a button held, to the right", 1920, lambda: run("grab/fullscreen?then=save")); button(False); time.sleep(0.6)
# Giving up, and being killed, give the screen back too.
key(PRINT); ok(until(picker, 4), "the picker opens again"); time.sleep(0.2); key(ESC); time.sleep(0.4); click(960, 15); time.sleep(0.4); now = look("still-9"); ok(not same(pixel(now, 900, 200), BLUE), "after Esc the screen is live"); key(ESC); time.sleep(0.3)
key(PRINT); until(picker, 4); time.sleep(0.2); app.kill(); time.sleep(0.6); click(960, 15); time.sleep(0.4); now = look("still-10"); ok(not same(pixel(now, 900, 200), BLUE), "and if Bloodshot dies"); key(ESC)
conf("freeze-screen = no\n"); app = start([BIN], "bloodshot.log"); time.sleep(1.2)
click(960, 572); time.sleep(0.5); key(PRINT); p = pick("not frozen", 700, 500, 500, 350); ok(p and not any(same(pixel(p, u, v), GREEN) for u in range(0, 500, 10) for v in range(0, 350, 10)), "switched off, the menu is gone"); print(heard("bloodshot"))
shell = [l for l in open(f"{T}/shell.log") if "JS ERROR" in l or "bloodshot@" in l]; ok(not shell, "nothing went wrong in GNOME Shell", shell[:5])
# Switched off, it isn't one that waits for a new login, so Bloodshot's menu has no more to say than before.
def tall():
    subprocess.run([BIN], timeout=5); time.sleep(0.8); said = subprocess.run("xwininfo -name 'Bloodshot menu' | grep Height", shell=True, capture_output=True, text=True).stdout.split(); key(ESC); time.sleep(0.4); return said and int(said[1])
lit = tall(); gset("org.gnome.shell", "enabled-extensions", "[]"); time.sleep(0.8); dark = tall(); ok(lit and lit == dark, "switched off, nobody is asked to log out for it", (lit, dark))
