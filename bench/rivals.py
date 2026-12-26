# Times Bloodshot and other screenshot tools side by side, in the same hidden GNOME session, from
# the video frames the session really shows. Run it with bench/run.sh, never by hand.
sys.path.insert(0, os.environ["TOOLS"] + "/py")
import json, platform, re, statistics, threading, warnings
warnings.filterwarnings("ignore")
gi.require_version("Gst", "1.0")
from gi.repository import Gst
import numpy as np
Gst.init(None)
TOOLS = os.path.realpath(os.environ["TOOLS"]); BIN = os.path.realpath(BIN); ROUNDS = int(os.environ.get("ROUNDS", 10))
W, H = 1920, 1080

# A desktop with something on it: smooth colour, fine grain and hard edges, as real screens have.
rng = np.random.default_rng(7)
yy, xx = np.mgrid[0:H, 0:W]
art = np.stack([90 + 60 * np.sin(xx / 310 + yy / 500), 110 + 50 * np.cos(yy / 260), 140 + 60 * np.sin((xx + yy) / 420)], -1)
art[100:700, 150:1100] = 245
for k in range(24): art[130 + k * 23:142 + k * 23, 180:180 + int(rng.integers(300, 880))][:, ::3] = 40
art[:, 1200:] += rng.normal(0, 6, (H, W - 1200, 3))
rgb = GLib.Bytes.new(np.clip(art, 0, 255).astype(np.uint8).tobytes())
GdkPixbuf.Pixbuf.new_from_bytes(rgb, GdkPixbuf.Colorspace.RGB, False, 8, W, H, W * 3).savev(f"{HOME}/wall.png", "png", [], [])
gset("org.gnome.desktop.background", "picture-uri", f"file://{HOME}/wall.png"); gset("org.gnome.desktop.background", "picture-uri-dark", f"file://{HOME}/wall.png")
gset("org.gnome.desktop.interface", "enable-animations", "true")
STORE = "org.freedesktop.impl.portal.PermissionStore"
for name in ("", "bloodshot", "org.flameshot.Flameshot", "org.ksnip.ksnip"):
    call(STORE, "/org/freedesktop/impl/portal/PermissionStore", STORE, "SetPermission", GLib.Variant("(sbssas)", ("screenshot", True, "screenshot", name, ["yes"])))

# The session's own video. e2e/gnome.py has started PipeWire, kept away from the real sound cards.
SC = "org.gnome.Mutter.ScreenCast"
connector = call("org.gnome.Mutter.DisplayConfig", "/org/gnome/Mutter/DisplayConfig", "org.gnome.Mutter.DisplayConfig", "GetCurrentState")[1][0][0][0]
frames, lock = [], threading.Lock()
sy, sx = np.arange(20, H, 45), np.arange(20, W, 45)
def got(sink, buf, pad):
    now = time.monotonic()
    good, m = buf.map(Gst.MapFlags.READ)
    if good:
        a = np.frombuffer(m.data, np.uint8)
        if a.size >= W * H * 4: 
            s = a[:a.size // H * H].reshape(H, -1)[sy][:, (sx[:, None] * 4 + np.arange(3)).ravel()].astype(np.int16)
            with lock: frames.append((now, s))
        buf.unmap(m)
def camera(on):
    """Starts or stops the video, which costs processor time of its own."""
    global cast, pipe
    if not on: pipe.set_state(Gst.State.NULL); call(SC, cast, SC + ".Session", "Stop"); return
    cast = call(SC, "/org/gnome/Mutter/ScreenCast", SC, "CreateSession", GLib.Variant("(a{sv})", ({},)))[0]
    stream = call(SC, cast, SC + ".Session", "RecordMonitor", GLib.Variant("(sa{sv})", (connector, {"cursor-mode": GLib.Variant("u", 0)})))[0]
    node = []
    sub = bus.signal_subscribe(None, SC + ".Stream", "PipeWireStreamAdded", stream, None, 0, lambda *a: node.append(a[5][0]))
    call(SC, cast, SC + ".Session", "Start")
    until(lambda: (GLib.MainContext.default().iteration(False), node)[1], 5); bus.signal_unsubscribe(sub)
    pipe = Gst.parse_launch(f"pipewiresrc path={node[0]} do-timestamp=true always-copy=true ! video/x-raw,format=BGRx ! fakesink name=s signal-handoffs=true sync=false")
    with lock: frames.clear()
    pipe.get_by_name("s").connect("handoff", got); pipe.set_state(Gst.State.PLAYING); until(seen, 3)
def seen():
    with lock: return list(frames)
camera(True); time.sleep(1)
def alike(a, b): return float((np.abs(a - b).max() if a.size == 0 else (np.abs(a - b).reshape(len(sy), -1, 3).max(-1) < 12).mean()))
def settled(quiet=0.5, s=6):
    """Waits until nothing has moved for a while, and answers the look of the screen."""
    end = time.monotonic() + s
    while time.monotonic() < end:
        f = seen()
        if f and time.monotonic() - f[-1][0] > quiet: return f[-1][1]
        # Small things like a blinking caret don't count.
        late = [x for x in f if time.monotonic() - x[0] < quiet]
        if late and f and all(alike(x[1], f[-1][1]) > 0.97 for x in late) and f[0][0] < time.monotonic() - quiet: return f[-1][1]
        time.sleep(0.02)
    f = seen(); return f[-1][1] if f else None

# ksnip runs as it comes. Its own picker opens, but it asks GNOME for the picture in a way GNOME
# refuses since version 41. Its setting that uses the portal instead (ForceGenericWaylandEnabled
# under [ImageGrabber]) takes away "-r" and "-m", and the picker with them.
F, K = f"{TOOLS}/Flameshot-15.0.0.x86_64/squashfs-root", f"{TOOLS}/ksnip-1.10.1-x86_64/squashfs-root"
def sh(*cmd, **kw): return subprocess.Popen(list(cmd), stdout=open(f"{T}/tools.log", "a"), stderr=subprocess.STDOUT, **kw)
class Tool:
    def __init__(t, name, version, resident, pick, full, area, leave, match): t.name, t.version, t.resident, t.pick, t.full, t.area, t.leave, t.match = name, version, resident, pick, full, area, leave, match; t.blind = name == "gnome-screenshot"
    def pids(t):
        """This session's processes that run the tool's own program."""
        out = []
        for p in os.listdir("/proc") if t.match else []:
            try:
                if p.isdigit() and os.readlink(f"/proc/{p}/exe").startswith(t.match) and T.encode() in open(f"/proc/{p}/environ", "rb").read(): out.append(int(p))
            except OSError: pass
        return out
esc = lambda: key(ESC)
# GNOME's older tool, the package as Ubuntu 24.04 has it. Its picker is GNOME Shell's: nothing at all
# shows until an area is dragged, so there's no telling when it's ready.
O = f"{TOOLS}/gnome-screenshot"
def old(*a): return sh(f"{O}/usr/bin/gnome-screenshot", *a, env=dict(os.environ, GSETTINGS_SCHEMA_DIR=f"{O}/usr/share/glib-2.0/schemas"))
OURS = subprocess.run([BIN, "--version"], capture_output=True, text=True).stdout.split()[-1]
tools = [
    Tool("Bloodshot", OURS, [BIN], lambda: sh(BIN, "area"), lambda p: sh(BIN, "grab/fullscreen?then=save"), lambda p: sh(BIN, "grab/area?then=save"), esc, BIN),
    Tool("Flameshot", "15.0.0", [F + "/AppRun"], lambda: sh(F + "/AppRun", "gui"), lambda p: sh(F + "/AppRun", "screen", "-n", "0", "-p", p), lambda p: sh(F + "/AppRun", "gui", "--accept-on-select", "-p", p), esc, F),
    Tool("ksnip", "1.10.1", [K + "/AppRun"], lambda: sh(K + "/AppRun", "-r"), lambda p: sh(K + "/AppRun", "-m", "-p", p), lambda p: sh(K + "/AppRun", "-r", "-p", p), esc, K),
    Tool("gnome-screenshot", "41.0", None, lambda: old("-a"), lambda p: old("-f", p), lambda p: old("-a", "-f", p), esc, O),
    Tool("GNOME built-in", subprocess.run(["gnome-shell", "--version"], capture_output=True, text=True).stdout.split()[-1], None, lambda: key(PRINT), lambda p: (key(SHIFT, PRINT), 0.02)[1], lambda p: key(PRINT), esc, None),
]
# Without OWN_KEYS, Print is Bloodshot's, and its row counts from the key press as GNOME's does.
if not os.environ.get("OWN_KEYS"): tools = [Tool("Bloodshot by key", OURS, [BIN], lambda: key(PRINT), tools[0].full, tools[0].area, esc, BIN)]
only = os.environ.get("ONLY", "").split(",") if os.environ.get("ONLY") else None
if only: tools = [t for t in tools if t.name in only]
def pss(pids):
    n = 0
    for p in pids:
        try: n += sum(int(l.split()[1]) for l in open(f"/proc/{p}/smaps_rollup") if l.startswith("Pss:"))
        except OSError: pass
    return n / 1024
def spent(pids):
    n = 0
    for p in pids:
        try: v = open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split(); n += (int(v[11]) + int(v[12])) * 10
        except OSError: pass
    return n

def watch(go, s=5):
    """From go() to the last big change of the picture: when the picker is all there."""
    base = settled(); 
    with lock: frames.clear()
    t = time.monotonic(); go(); end = settled(0.6, s); f = [x for x in seen() if x[0] >= t]
    if end is None or not f or alike(base, end) > 0.9: return None, base
    first = next((x[0] for x in f if alike(x[1], base) < 0.97), None); ready = f[-1][0]
    for x in reversed(f):
        if alike(x[1], end) < 0.95: break
        ready = x[0]
    return ((first - t) * 1000, (ready - t) * 1000), base
def back(base, leave):
    for _ in range(4):
        leave(); 
        if until(lambda: alike(seen()[-1][1], base) > 0.97, 1.5): return True
    return False
def newest():
    return {p for p in glob.glob(f"{HOME}/**/*.png", recursive=True) if not p.endswith("wall.png") and "/.cache/" not in p}
def whole(p):
    try:
        with open(p, "rb") as h: h.seek(-8, 2); return h.read() == b"IEND\xaeB`\x82"
    except OSError: return False
def saved(tool, i):
    camera(False); time.sleep(0.3)  # the video would only slow down whoever records the screen, too
    before = newest(); p = f"{HOME}/Pictures/{tool.name.replace(' ', '')}-{i}.png"
    t = time.monotonic(); early = tool.full(p)  # Shift goes down this long before Print does
    if isinstance(early, float): t += early
    done = None
    while not done and time.monotonic() < t + 6: done = next((q for q in kept() - before if whole(q)), None) or time.sleep(0.002)
    ms = (time.monotonic() - t) * 1000; r = None
    if done: a = GdkPixbuf.Pixbuf.new_from_file(done); r = ms, f"{a.get_width()}x{a.get_height()}", os.path.getsize(done)
    clean(before); camera(True); return r
def clean(before):
    """Waits for whatever a tool still writes, and removes it, so that the next one starts afresh."""
    time.sleep(0.7)
    for q in newest() - before: os.remove(q)
def kept():
    """The pictures in the folders the tools save to: quick to look through, so it can be asked often."""
    return {e.path for d in ("Pictures", "Pictures/Bloodshot", "Pictures/Screenshots", "Screenshots") if os.path.isdir(f"{HOME}/{d}") for e in os.scandir(f"{HOME}/{d}") if e.name.endswith(".png")}
def pull(x, y, w, h):
    """Drags out an area, and rests with the button still down."""
    move(x, y); button(True)
    for _ in range(10): nudge(w / 10, h / 10)
    time.sleep(0.3)
def area(tool, i):
    """From the user's last move, letting go of the button or for GNOME pressing Enter, to the complete file."""
    before = kept(); p = f"{HOME}/Pictures/{tool.name.replace(' ', '')}-area-{i}.png"
    if tool.blind: base = settled(); tool.area(p); v = True; time.sleep(1.5)
    else: v, base = watch(lambda: tool.area(p))  # nobody can drag before the picker is there
    if not v: back(base, tool.leave); return None
    # GNOME starts with the last area, and dragging inside it would only move it. A small one far away makes room.
    if not tool.match: pull(1500, 900, 60, 40); button(False)
    pull(300, 250, 800, 500)
    if not tool.match: button(False); time.sleep(0.3)
    last = ("NotifyPointerButton", "(ib)", 0x110, False) if tool.match else ("NotifyKeyboardKeycode", "(ub)", 28, True)
    t = time.monotonic(); rd(*last); done = None
    while not done and time.monotonic() < t + 4: done = next((q for q in kept() - before if whole(q)), None) or time.sleep(0.002)
    ms = (time.monotonic() - t) * 1000
    if not tool.match: rd("NotifyKeyboardKeycode", "(ub)", 28, False)
    if not done: back(base, tool.leave); clean(before); return None
    a = GdkPixbuf.Pixbuf.new_from_file(done); n = os.path.getsize(done); clean(before); return ms, f"{a.get_width()}x{a.get_height()}", n

def ours():
    """Every process of this hidden session but this script, and the processor time it has used."""
    out = {}
    for p in os.listdir("/proc"):
        try:
            if p.isdigit() and int(p) != os.getpid() and T.encode() in open(f"/proc/{p}/environ", "rb").read(): out[p] = spent([p])
        except OSError: pass
    return out
FREQ = glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq")
TOP = max((int(open(os.path.dirname(f) + "/cpuinfo_max_freq").read()) for f in FREQ), default=1)
def clock():
    """The processor's speed now, as a part of its top speed. Sleeping cores report less than they run at."""
    return max((int(open(f).read()) for f in FREQ), default=1) / TOP
def moving(tool=None):
    """What two seconds of moving the mouse over the open picker, or over nothing, cost the whole session, in
    percent of one core: as if the processor ran at top speed, as counted, and the speed it had. No video meanwhile."""
    move(600, 600); v, base = watch(tool.pick) if tool else (True, None)
    if not v: back(base, tool.leave); return None
    camera(False); time.sleep(0.5)
    a, t, speed = ours(), time.monotonic(), []
    for k in range(400):
        d = 5 if (k // 80) % 2 == 0 else -5
        rd("NotifyPointerMotionRelative", "(dd)", float(d), float(-d / 2))
        if k % 10 == 5: speed.append(clock())
        time.sleep(max(0, t + (k + 1) * 0.005 - time.monotonic()))
    s = time.monotonic() - t; b = ours(); raw = sum(n - a.get(p, 0) for p, n in b.items()) / 10 / s; q = statistics.mean(speed)
    camera(True)
    if tool: back(base, tool.leave)
    return raw * q, raw, q * TOP / 1e6
