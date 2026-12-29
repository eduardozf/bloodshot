# Open menus without the GNOME extension: "Capture in 3 seconds" gets the desktop's own, and the Print
# key a program's. Only with the extension does Print also work while one of the desktop's is open.
MENU = """
import gi; gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gdk
a = Gtk.Application(application_id='bs.menu'); c = Gtk.CssProvider(); c.load_from_string('window, headerbar {background: #2050d0;} popover contents {background: #20a040;}')
def go(a):
    w = Gtk.ApplicationWindow(application=a, title='menu', default_width=900, default_height=600); w.maximize()
    b = Gtk.MenuButton(label='open', halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER); p = Gtk.Popover(); f = Gtk.Box(); f.set_size_request(400, 200); p.set_child(f); b.set_popover(p); w.set_child(b)
    g = Gtk.GestureClick(); g.set_propagation_phase(Gtk.PropagationPhase.CAPTURE); g.connect('pressed', lambda *x: print('pressed', flush=True)); w.add_controller(g)
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), c, 900); w.present()
a.connect('activate', go); a.run()
"""
def click(x, y): move(x, y); button(True); button(False); time.sleep(0.3)
def menu_at():
    for l in subprocess.run(["xwininfo", "-root", "-tree"], capture_output=True, text=True).stdout.splitlines():
        if '"Bloodshot menu": ("bloodshot"' in l:
            v = dict(q.strip().split(":", 1) for q in subprocess.run(["xwininfo", "-id", l.split()[0]], capture_output=True, text=True).stdout.splitlines() if ":" in q)
            return [int(v[k]) for k in ("Absolute upper-left X", "Absolute upper-left Y", "Height")]
def part(p, x, y, w, h, step=9):
    """Every so many pixels of a part. Each get_pixels copies the whole picture, so it's asked only once."""
    b, n, r = p.get_pixels(), p.get_n_channels(), p.get_rowstride()
    return [tuple(b[v * r + u * n:v * r + u * n + 3]) for v in range(y, y + h, step) for u in range(x, x + w, step)]
def apart(p, q, *where): return max(abs(a - b) for s, t in zip(part(p, *where), part(q, *where)) for a, b in zip(s, t))

os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True); open(f"{HOME}/.config/bloodshot/config", "w").write("after-area = thumbnail\nsave-after-capture = yes\n")
ok(not os.path.exists(f"{HOME}/.local/share/gnome-shell/extensions/bloodshot@bloodshot"), "the extension isn't there")
key(ESC); key(ESC); time.sleep(0.5); start(["python3", "-c", MENU], "menu.log")
# GNOME 50 can lose the first clicks of a session, whoever they're for.
until(lambda: (click(1500, 900), time.sleep(0.4), "pressed" in heard("menu"))[2], 20)
app = start([BIN], "bloodshot.log"); time.sleep(1.2); closed = look("delayed-closed"); time.sleep(0.3)

def countdown(name, open_it, *where):
    """Starts it from Bloodshot's menu, as a person would, and opens something meanwhile."""
    move(1500, 600); subprocess.run([BIN], timeout=5); at = until(menu_at, 5); time.sleep(0.3); seen = []
    def do(): click(at[0] + 150, at[1] + 95); open_it(); time.sleep(0.4); seen.append(look(f"delayed-{name}"))
    p = taken(do, 8); p and p.savev(f"{OUT}/delayed-{name}-got.png", "png", [], [])
    there = apart(seen[0], closed, *where); d = size(p) == (1920, 1080) and apart(p, seen[0], *where)
    ok(there > 40 and d is not False and d < 6, f"{name}: open, and in the picture after the countdown", (there, size(p), d)); time.sleep(0.3); key(ESC); time.sleep(0.6)
countdown("calendar", lambda: click(960, 15), 700, 60, 520, 300)
countdown("quick settings", lambda: click(1890, 15), 1560, 50, 320, 100)
countdown("overview", lambda: key(125), 300, 100, 1300, 800); key(ESC); time.sleep(0.5)

click(960, 15); time.sleep(0.4); key(PRINT); time.sleep(1.5); ok(not picker(), "Print can't be heard over GNOME's calendar"); key(ESC); key(ESC); time.sleep(0.6)
click(960, 572); time.sleep(0.5); key(PRINT); ok(until(picker, 5), "over a program's menu, it opens the picker"); key(ESC); key(ESC); time.sleep(0.6)

# Bloodshot's menu asks for a new login only while there's an extension that would come on with it.
def tall():
    subprocess.run([BIN], timeout=5); until(menu_at, 5); time.sleep(0.3); h = menu_at()[2]; key(ESC); time.sleep(0.5); return h
plain = tall(); shutil.copytree(f"{here}/../gnome", f"{HOME}/.local/share/gnome-shell/extensions/bloodshot@bloodshot")
def height(enabled, disabled, all_off): gset("org.gnome.shell", "enabled-extensions", enabled); gset("org.gnome.shell", "disabled-extensions", disabled); gset("org.gnome.shell", "disable-user-extensions", all_off); return tall()
OURS = "['bloodshot@bloodshot']"; added = height(OURS, "[]", "false"); ok(added == plain + 52, "for an extension that's new and switched on, Bloodshot's menu asks for a new login", (plain, added))
others = [height("['another@one']", "[]", "false"), height(OURS, OURS, "false"), height(OURS, "[]", "true")]; ok(others == [plain] * 3, "but not for one that's off, by itself or with all others", (plain, others))
ok(app.poll() is None, "it's still running"); print(heard("bloodshot"))
