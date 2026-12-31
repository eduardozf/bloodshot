"""Drives Bloodshot in a hidden GNOME session with real key presses and pointer moves."""
import glob, os, select, shutil, subprocess, sys, time
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf, Gio, GLib

T, OUT, BIN = os.environ["T"], os.environ["OUT"], os.environ["BIN"]
HOME = os.environ["HOME"]
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
kids, fails = [], 0

def ok(good, what, more=""):
    global fails
    fails += not good
    print("ok  " if good else "FAIL", what, more if not good else "", flush=True)

def start(cmd, log):
    p = subprocess.Popen(cmd, stdout=open(f"{T}/{log}", "w"), stderr=subprocess.STDOUT)
    kids.append(p)
    return p

def until(f, s=10):
    end = time.time() + s
    while time.time() < end:
        v = f()
        if v: return v
        time.sleep(0.05)

def call(name, path, face, method, args=None):
    return bus.call_sync(name, path, face, method, args, None, 0, 20000, None)

def owned(name):
    return call("org.freedesktop.DBus", "/", "org.freedesktop.DBus", "NameHasOwner", GLib.Variant("(s)", (name,)))[0]

def share(k): call("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "UpdateActivationEnvironment", GLib.Variant("(a{ss})", ({k: os.environ[k]},)))
def gset(schema, key, value): subprocess.run(["gsettings", "set", schema, key, value], check=True)

gset("org.gnome.shell", "welcome-dialog-last-shown-version", "'99'")
gset("org.gnome.desktop.interface", "enable-animations", "false")
gset("org.gnome.desktop.interface", "enable-hot-corners", "false")
gset("org.gnome.mutter", "center-new-windows", "false")  # as GNOME 46 does; the checks count on it
gset("org.gnome.desktop.background", "picture-options", "none")  # one colour everywhere, or GNOME's own wallpaper differs
gset("org.gnome.desktop.notifications", "show-banners", "false")  # without GDM, "Screen Lock disabled" would lie over the windows for a while
gset("org.gnome.shell", "disable-user-extensions", "false" if os.environ.get("STILL") else "true")
if os.environ.get("STILL"):  # with Bloodshot's own extension
    shutil.copytree(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../gnome"), f"{HOME}/.local/share/gnome-shell/extensions/bloodshot@bloodshot")
    gset("org.gnome.shell", "enabled-extensions", "['bloodshot@bloodshot']")

MEDIA = "org.gnome.settings-daemon.plugins.media-keys"
gset(MEDIA, "custom-keybindings", "['/org/mine/']")
KEYS = os.path.join(os.path.dirname(__file__), "..", "shortcuts.sh")
def get(schema, key): return subprocess.run(["gsettings", "get", schema, key], capture_output=True, text=True).stdout.strip()
if not os.environ.get("OWN_KEYS"): subprocess.run([KEYS], check=True)  # with OWN_KEYS, Print stays GNOME's

# So that GNOME knows Bloodshot by name.
os.makedirs(f"{HOME}/.local/share/applications", exist_ok=True)
here = os.path.dirname(os.path.abspath(__file__))
open(f"{HOME}/.local/share/applications/bloodshot.desktop", "w").write(open(f"{here}/../assets/bloodshot.desktop").read().replace("Exec=bloodshot", f"Exec={BIN}"))
os.environ["WAYLAND_DISPLAY"] = "wayland-bs"; share("WAYLAND_DISPLAY")
start(["gnome-shell", "--headless", "--wayland", "--wayland-display", "wayland-bs"] + ["--virtual-monitor", "1920x1080"] * int(os.environ.get("MONITORS") or 2), "shell.log")
if not until(lambda: owned("org.gnome.Mutter.RemoteDesktop") and owned("org.gnome.Shell"), 20):
    print(open(f"{T}/shell.log").read()[-3000:]); sys.exit(2)
time.sleep(2)
def display():
    for line in open(f"{T}/shell.log"):
        if "public X11 display" in line: return line.split("display ")[1].split(",")[0]
os.environ["DISPLAY"] = until(display, 5) or ""
os.environ["XAUTHORITY"] = (glob.glob(f"{os.environ['XDG_RUNTIME_DIR']}/.mutter-Xwaylandauth*") or [""])[0]
for k in ("DISPLAY", "XAUTHORITY"):
    share(k)
print("display", os.environ["DISPLAY"], flush=True)
# What GNOME hands its frames to. Without it, every picture comes from the portal, and Bloodshot
# doesn't say so. So the checks only begin once a frame has come through.
helper = os.path.join(os.path.dirname(os.path.realpath(BIN)), "bloodshot-frame")
def framed(by):
    """Whether the helper hands over a frame before then. One that says nothing mustn't hold this up."""
    if not os.path.exists(helper): return False
    p = subprocess.Popen([helper, "-"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
    try:
        p.stdin.write(b"0 0 64 64\n0 0 0 64 64 0 0 0 0\n"); p.stdin.flush()
        return bool(select.select([p.stdout], [], [], max(0, by - time.monotonic()))[0]) and p.stdout.read(1) == b"\1"
    except BrokenPipeError: return False  # it has given up already
    finally: p.kill(); p.wait()
if not os.environ.get("NO_FRAMES"):
    video = start(["sh", os.path.join(here, "video.sh")], "video.log")
    by = time.monotonic() + 15
    if not until(lambda: framed(by), 15):
        print(f"no frames from GNOME through {helper}\n" + open(f"{T}/video.log").read()[-3000:])
        for p in reversed(kids): p.terminate()
        sys.exit(2)
# Screenshots were allowed once already, as on a desktop in use.
until(lambda: call("org.freedesktop.DBus", "/", "org.freedesktop.DBus", "StartServiceByName", GLib.Variant("(su)", ("org.freedesktop.impl.portal.PermissionStore", 0))))
def allow(yes="yes", names=("", "bloodshot")):
    for who in names: call("org.freedesktop.impl.portal.PermissionStore", "/org/freedesktop/impl/portal/PermissionStore", "org.freedesktop.impl.portal.PermissionStore", "SetPermission", GLib.Variant("(sbssas)", ("screenshot", True, "screenshot", who, [yes])))
if not os.environ.get("ASK"): allow()

start(["/usr/libexec/gsd-media-keys"], "keys.log")
RD = "org.gnome.Mutter.RemoteDesktop"
sess = call(RD, "/org/gnome/Mutter/RemoteDesktop", RD, "CreateSession")[0]
def rd(m, sig=None, *a): call(RD, sess, RD + ".Session", m, GLib.Variant(sig, a) if sig else None)
rd("Start")
def glide(dx, dy):
    n = int(max(abs(dx), abs(dy)) // 60) + 1
    for _ in range(n): rd("NotifyPointerMotionRelative", "(dd)", dx / n, dy / n)
def move(x, y):
    # Small steps from the bottom left: GNOME has pointer barriers along the top panel, and a
    # move into the bottom edge sticks where two screens meet. The steps add up to a little less
    # than a whole pixel, which newer versions don't round.
    glide(0, 1300); glide(0, -400); glide(-4200, 0); glide(0, 1300); time.sleep(0.03); glide(x + 0.3, y - 1079 + 0.3); time.sleep(0.08)
def nudge(x, y): rd("NotifyPointerMotionRelative", "(dd)", float(x), float(y)); time.sleep(0.03)
def button(down): rd("NotifyPointerButton", "(ib)", 0x110, down); time.sleep(0.05)
def key(*codes):
    for c in codes: rd("NotifyKeyboardKeycode", "(ub)", c, True); time.sleep(0.02)
    for c in reversed(codes): rd("NotifyKeyboardKeycode", "(ub)", c, False); time.sleep(0.02)
def drag(x, y, w, h):
    move(x, y); button(True)
    for _ in range(10): nudge(w / 10, h / 10)
    button(False)
def wheel(steps, sideways=False):
    """Down or to the right, or back if negative."""
    for _ in range(abs(steps)): rd("NotifyPointerAxisDiscrete", "(ui)", int(sideways), 1 if steps > 0 else -1); time.sleep(0.01)
def played(): return open(f"{T}/played").read().splitlines() if os.path.exists(f"{T}/played") else []
ESC, PRINT, SHIFT, ALT, CTRL, S = 1, 99, 42, 56, 29, 31

def look(name):
    """What the screens show, straight from GNOME."""
    got = []
    sub = bus.signal_subscribe(None, "org.freedesktop.portal.Request", "Response", None, None, 0, lambda *a: got.append(a[5]))
    call("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "org.freedesktop.portal.Screenshot", "Screenshot", GLib.Variant("(sa{sv})", ("", {})))
    ctx = GLib.MainContext.default()
    until(lambda: (ctx.iteration(False), got)[1], 10)
    bus.signal_unsubscribe(sub)
    if not got or got[0][0] != 0: return None
    p = GLib.filename_from_uri(got[0][1]["uri"])[0]
    pic = GdkPixbuf.Pixbuf.new_from_file(p); shutil.move(p, f"{OUT}/{name}.png")
    return pic
def pixels(p):
    """All its bytes. Each get_pixels copies them, 16 MB for two screens, so it's asked only once."""
    if not hasattr(p, "kept"): p.kept = p.get_pixels()
    return p.kept
def pixel(p, x, y):
    b, i = pixels(p), y * p.get_rowstride() + x * p.get_n_channels()
    return tuple(b[i:i + 3])

APP = """
import gi, sys; gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, Gdk
a = Gtk.Application(application_id=sys.argv[1])
def pasted(c, r):
    try: t = c.read_texture_finish(r); print('picture', t.get_width(), t.get_height(), flush=True)
    except Exception as e: print('no picture', e, flush=True)
def pressed(e, v, *r):
    print('key', Gdk.keyval_name(v), flush=True)
    if v == Gdk.KEY_v: c = Gdk.Display.get_default().get_clipboard(); c.read_texture_async(None, pasted)
    return False
def go(a):
    w = Gtk.ApplicationWindow(application=a, title=sys.argv[1], default_width=700, default_height=450)
    k = Gtk.EventControllerKey(); k.connect('key-pressed', pressed); w.add_controller(k)
    w.connect('notify::is-active', lambda *r: print('active', w.is_active(), flush=True))
    c = Gtk.CssProvider(); c.load_from_string('window, headerbar {background: %s;}' % sys.argv[2])
    Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), c, 900); w.present()
a.connect('activate', go); a.run()
"""
def window(name, colour): return start(["python3", "-c", APP, name, colour], name + ".log")

def heard(name): return open(f"{T}/{name}.log").read()
def shots():
    """Bloodshot's saves, not the portal's short-lived files."""
    return {p for p in glob.glob(f"{HOME}/**/*.png", recursive=True) if not os.path.basename(p).startswith("Screenshot")}
def taken(do, s=6):
    before = shots(); do()
    new = until(lambda: shots() - before, s)
    if not new: return None
    time.sleep(0.2)
    return GdkPixbuf.Pixbuf.new_from_file(new.pop())
def same(p, want): return p is not None and all(abs(a - b) < 3 for a, b in zip(p, want))
def size(p): return p and (p.get_width(), p.get_height())
def run(cmd): subprocess.run([BIN, cmd], timeout=5)
def picker(): return "+0+0" in subprocess.run("xwininfo -root -tree | grep 'Bloodshot capture'", shell=True, capture_output=True, text=True).stdout
def open_picker(cmd):
    """Opens the picker, however long this computer takes for it, and gives it a moment to settle."""
    run(cmd); until(picker, 10); time.sleep(0.5)

if os.environ.get("STILL"): key(ESC); key(ESC); time.sleep(0.4)  # GNOME may begin with the overview
try:
    exec(open(os.environ.get("STEPS") or os.path.join(os.path.dirname(__file__), "gnome_steps.py")).read())
except Exception:
    import traceback; traceback.print_exc(file=sys.stdout); fails += 1
    print(open(f"{T}/shell.log").read()[-1500:])
print("failures:", fails)
for p in reversed(kids): p.terminate()
sys.exit(fails > 0)
