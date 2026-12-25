# Without the GNOME extension the screen freezes all the same: the picker lies over a picture taken
# without a flash the moment the shortcut was pressed.
under = window("bs.red", "#d02020"); time.sleep(1.5)
app = start([BIN], "bloodshot.log"); time.sleep(1.5)
def picker(): return ("+0+0" in subprocess.run("xwininfo -root -tree | grep 'Bloodshot capture'", shell=True, capture_output=True, text=True).stdout)
RED = (0xD0, 0x20, 0x20); move(700, 300); button(True); button(False); time.sleep(0.4)
base = look("freeze-0"); time.sleep(0.6)
where = [(u, v) for v in range(60, 1000, 20) for u in range(20, 1900, 20) if same(pixel(base, u, v), RED)]; cx, cy = where[len(where) // 2]; print("red at", cx, cy)
t = []
for i in range(4):
    began = time.time(); run("grab/area?then=save"); ok(until(picker, 4), "the picker opens"); t.append(int((time.time() - began) * 1000)); time.sleep(0.3)
    if i == 0: look("freeze-1"); time.sleep(0.6)
    if i == 3: under.terminate(); time.sleep(0.8)
    p = taken(lambda: drag(cx - 60, cy - 60, 120, 120))
    ok(size(p) == (120, 120) and all(same(pixel(p, u, v), RED) for u in range(0, 120, 7) for v in range(0, 120, 7)), "an exact picture" + (" of a window that's gone by now" if i == 3 else ""), size(p)); time.sleep(0.2)
print("picker after", t, "ms")
# The top bar is the real one, not the camera's, which has GNOME's recording sign in it. (The sign
# of this test's own mouse is always there, so a clock that changes meanwhile tells them apart.)
run("grab/area?then=save"); until(picker, 4); time.sleep(0.4); gset("org.gnome.desktop.interface", "clock-show-seconds", "true"); time.sleep(0.3); gset("org.gnome.desktop.interface", "clock-show-weekday", "true"); time.sleep(0.3)
p = taken(lambda: drag(760, 2, 400, 200)); time.sleep(0.4); now = look("freeze-2"); time.sleep(0.4); p and p.savev(f"{OUT}/freeze-3.png", "png", [], [])
def ink(q, x, y): us = [u for u in range(400) for v in range(24) if pixel(q, x + u, y + v)[0] > 120]; return (min(us), max(us)) if us else None
# The extension holds the whole screen still, so there it's the clock from before.
a, b = p and ink(p, 0, 0), ink(base if os.environ.get("STILL") else now, 760, 2); ok(size(p) == (400, 200) and a and abs(a[0] - b[0]) < 5 and abs(a[1] - b[1]) < 5, "the top bar is the real one", (size(p), a, b, ink(base, 760, 2)))
run("grab/area?then=save"); until(picker, 4); time.sleep(0.4); p = taken(lambda: drag(1800, 300, 300, 200)); ok(size(p) == (300, 200), "across both screens", size(p))
# Z only zooms now, and Escape gives the screen back.
run("grab/area?then=save"); until(picker, 4); time.sleep(0.3); key(44); time.sleep(0.3); ok(picker(), "Z leaves the picker where it is"); key(ESC); ok(until(lambda: not picker(), 2), "Escape closes it")
ok(app.poll() is None, "it's still running"); print(open(f"{T}/bloodshot.log").read())
