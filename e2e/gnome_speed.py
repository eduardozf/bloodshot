# How fast the picker opens, and what moving the mouse over it costs.
import ctypes
X11 = ctypes.CDLL("libX11.so.6"); X11.XOpenDisplay.restype = ctypes.c_void_p
X11.XRootWindow.restype = ctypes.c_ulong; X11.XRootWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]
X11.XQueryTree.argtypes = [ctypes.c_void_p, ctypes.c_ulong] + [ctypes.c_void_p] * 4
X11.XFetchName.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p]
X11.XGetWindowAttributes.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p]
X11.XFree.argtypes = [ctypes.c_void_p]
calm = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p)(lambda d, e: 0); X11.XSetErrorHandler(calm)  # windows come and go
xd = X11.XOpenDisplay(None); xroot = X11.XRootWindow(xd, 0)
def picker_up():
    a, b, kids, n = ctypes.c_ulong(), ctypes.c_ulong(), ctypes.POINTER(ctypes.c_ulong)(), ctypes.c_uint()
    X11.XQueryTree(xd, xroot, ctypes.byref(a), ctypes.byref(b), ctypes.byref(kids), ctypes.byref(n))
    up = False
    for i in range(n.value):
        name = ctypes.c_char_p()
        if X11.XFetchName(xd, kids[i], ctypes.byref(name)) and name.value == b"Bloodshot capture":
            at = ctypes.create_string_buffer(136); X11.XGetWindowAttributes(xd, kids[i], at)
            up = int.from_bytes(at[92:96], "little") == 2 and int.from_bytes(at[0:4], "little", signed=True) == 0  # else it's parked
    if n.value: X11.XFree(kids)
    return up
def cpu(pid):
    v = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split(); return (int(v[11]) + int(v[12])) * 10
def pid_of(word):
    """This session's own process: suites may run side by side."""
    for p in subprocess.run(["pgrep", "-f", word], capture_output=True, text=True).stdout.split():
        try:
            if T.encode() in open(f"/proc/{p}/environ", "rb").read(): return int(p)
        except OSError: pass
def wait_for(f, s=5):
    t = time.time()
    while time.time() - t < s:
        if f(): return (time.time() - t) * 1000
        time.sleep(0.002)
    return s * 1000

window("bs.red", "#d02020"); time.sleep(1.5)
STORE = "org.freedesktop.impl.portal.PermissionStore"  # already allowed, as after the first capture ever
call(STORE, "/org/freedesktop/impl/portal/PermissionStore", STORE, "SetPermission", GLib.Variant("(sbssas)", ("screenshot", True, "screenshot", "bloodshot", ["yes"])))
app = start([BIN], "bloodshot.log"); time.sleep(1.5)
move(600, 400); button(True); button(False)  # out of the overview GNOME starts in
time.sleep(0.3); key(45); time.sleep(0.3)
opened, closed = [], []
for n in range(6):
    subprocess.Popen([BIN, "grab/area?then=save"])
    opened.append(wait_for(picker_up)); time.sleep(0.3)
    if n == 1: look("speed-open")
    if n < 5: key(ESC); closed.append(wait_for(lambda: not picker_up(), 1.5)); time.sleep(0.4)
print("opens in ms", [round(v) for v in opened], "closes in ms", [round(v) for v in closed], flush=True)
ok(max(closed) < 300, "Escape always closes it", closed)
opened.sort()
who = {"bloodshot": app.pid, "Xwayland": pid_of("Xwayland.*mutter-Xwaylandauth"), "gnome-shell": kids[0].pid}
def travel(what):
    before = {k: cpu(p) for k, p in who.items()}; t = time.time(); N = 500
    for i in range(N):
        d = 6 if (i // 100) % 2 == 0 else -6
        rd("NotifyPointerMotionRelative", "(dd)", float(d), float(d / 2)); time.sleep(max(0, t + (i + 1) * 0.004 - time.time()))
    # Whatever is still being drawn after the last move is lag.
    end = time.time(); last = cpu(app.pid); quiet = end
    while time.time() - quiet < 0.15 and time.time() - end < 5:
        v = cpu(app.pid)
        if v != last: last, quiet = v, time.time()
        time.sleep(0.01)
    used = {k: cpu(p) - before[k] for k, p in who.items()}
    print(what, "lag ms", round((quiet - end) * 1000), "cpu ms per second", {k: round(v / (quiet - t)) for k, v in used.items()}, flush=True)
    return used["bloodshot"] / (quiet - t), (quiet - end) * 1000
button(True); button(False); key(ESC); wait_for(lambda: not picker_up()); travel("no picker"); subprocess.Popen([BIN, "grab/area?then=save"]); wait_for(picker_up); time.sleep(0.4)
work, lag = travel("moving  ")
button(True); travel("dragging"); t0 = time.time(); before = shots(); button(False)
print("saved ms after release", round(wait_for(lambda: shots() - before)), flush=True)
# Without the extension it waits for a picture of the whole desktop first.
ok(opened[-1] < 150 if os.environ.get("STILL") else sorted(opened)[len(opened) // 2] < 250, "the picker opens at once", opened)
ok(work < 300 and lag < 60, "moving the mouse is light work", (work, lag))
