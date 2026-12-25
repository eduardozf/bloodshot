# The first capture ever, under Bloodshot's own name: GNOME asks, and only lets the program in
# front do so. Run with ASK=1 STEPS=$PWD/e2e/gnome_ask.py.
TAB, ENTER = 15, 28
STORE = "org.freedesktop.impl.portal.PermissionStore"
def answer(): return call(STORE, "/org/freedesktop/impl/portal/PermissionStore", STORE, "Lookup", GLib.Variant("(ss)", ("screenshot", "screenshot")))[0].get("bloodshot")
def set_answer(v): call(STORE, "/org/freedesktop/impl/portal/PermissionStore", STORE, "SetPermission", GLib.Variant("(sbssas)", ("screenshot", True, "screenshot", "bloodshot", [v])))
def named():
    """Starts it the way GNOME does, in a scope that gives it its name."""
    real = {"XDG_RUNTIME_DIR": f"/run/user/{os.getuid()}", "DBUS_SESSION_BUS_ADDRESS": f"unix:path=/run/user/{os.getuid()}/bus"}
    back = [f"{k}={os.environ[k]}" for k in real]
    p = subprocess.Popen(["systemd-run", "--user", "--scope", "--quiet", f"--unit=app-gnome-bloodshot-9{os.getpid()}.scope", "env", *back, BIN], env={**os.environ, **real}, stdout=open(f"{T}/bloodshot.log", "w"), stderr=subprocess.STDOUT)
    kids.append(p); return p
allow(names=[""])  # for this script's own pictures, which have no name
gset("org.gnome.desktop.interface", "enable-animations", "true")
window("bs.red", "#d02020"); time.sleep(1.5)
app = named(); time.sleep(1.5)
move(600, 400); button(True); button(False); time.sleep(0.5)
base = look("ask-0")
ok(answer() is None, "no answer yet", answer())
key(PRINT); time.sleep(2.2); look("ask-1")
key(TAB); time.sleep(0.2); key(ENTER)
ok(until(lambda: answer() == ["yes"], 4), "Print makes GNOME ask, and the answer is kept", answer())
time.sleep(1.8); look("ask-2")
p = taken(lambda: drag(2000, 100, 300, 200), 1.5); print("print opens the editor, so nothing saved:", size(p)); time.sleep(0.5)
look("ask-3"); key(CTRL, 17); time.sleep(0.5)
p = taken(lambda: run("grab/fullscreen?then=save"), 4); ok(size(p) == (1920, 1080), "it doesn't ask twice", size(p))
set_answer("no"); time.sleep(0.3); t = time.time()
run("grab/fullscreen?then=save"); time.sleep(2); look("ask-4")
key(ENTER); ok(until(lambda: answer() == ["no"], 3), "after a no it asks again, and takes no for an answer", answer())
time.sleep(1.2); look("ask-5")
p = taken(lambda: (run("grab/fullscreen?then=save"), time.sleep(2), key(TAB), time.sleep(0.2), key(ENTER)), 6)
ok(size(p) == (1920, 1080), "and yes the next time captures at once", size(p))
if p: p.savev(f"{OUT}/ask-6.png", "png", [], [])
ok(same(pixel(p, 960, 540), pixel(base, 960, 540)) if p else False, "without the question in the picture", p and pixel(p, 960, 540))

# Leave taken away while it runs: the picker is up at once, so the question comes after the drag.
time.sleep(0.5); set_answer("no"); time.sleep(0.2)
def late():
    run("grab/area?then=save"); time.sleep(0.5); drag(2000, 100, 300, 200); time.sleep(2); look("ask-7"); key(TAB); time.sleep(0.2); key(ENTER)
p = taken(late, 5); ok(size(p) == (300, 200) and answer() == ["yes"], "asked after the drag, the area is still captured", (size(p), answer()))
# And with a no to that question too, nothing is captured by any way.
time.sleep(0.5); set_answer("no"); time.sleep(0.2)
def never():
    run("grab/area?then=save"); time.sleep(0.5); drag(2000, 100, 300, 200); time.sleep(2); key(ENTER)
p = taken(never, 3); ok(p is None and answer() == ["no"], "a no leaves nothing captured", (size(p), answer()))
