X = 45
def cancelled():
    """No picker is up: a drag captures nothing."""
    return taken(lambda: drag(2000, 100, 300, 200), 1.2) is None

window("bs.red", "#d02020"); time.sleep(1.5)
app = start([BIN], "bloodshot.log"); time.sleep(1.5)
key(ESC); key(ESC)  # out of the overview, where X programs can't see the pointer
until(lambda: "active True" in heard("bs.red"), 10); time.sleep(0.5)
move(2900, 500); time.sleep(0.2)
base = look("g0"); ok(size(base) == (3840, 1080), "two screens", size(base))
ok(pixel(base, 700, 400) != pixel(base, 2620, 400), "with the red window on the left one")
p = taken(lambda: run("grab/fullscreen?then=save")); ok(size(p) == (1920, 1080), "one screen is captured", size(p))
right = p and pixel(p, 700, 400); ok(p and same(right, pixel(base, 2620, 400)), "the one with the pointer (right)", right)
move(900, 700); time.sleep(0.2)
p = taken(lambda: run("grab/fullscreen?then=save")); ok(p and same(pixel(p, 700, 400), pixel(base, 700, 400)), "the one with the pointer (left)", p and pixel(p, 700, 400))

V = 47
move(600, 400); button(True); button(False); time.sleep(0.3)
key(X); time.sleep(0.5)  # the first key only makes GNOME notice the keyboard
for n, cmd, want in ((1, "grab/fullscreen?then=copy", "picture 1920 1080"),):
    run(cmd); time.sleep(1.5)
    # GNOME 51 only gives a window its first keyboard with a click.
    def paste(): button(True); button(False); key(X); key(V); time.sleep(0.3); return want in heard("bs.red")
    ok(until(paste, 4), "a native app can paste a capture", heard("bs.red"))
before = heard("bs.red")
open_picker("grab/area?then=save"); look("g2")
key(X); key(ESC); time.sleep(0.4)
ok(cancelled(), "Escape cancels the picker")
ok("key" not in heard("bs.red")[len(before):], "keys don't reach the app underneath", heard("bs.red")[len(before):])
ok(until(lambda: heard("bs.red").strip().endswith("active True"), 2), "the app gets the keyboard back", heard("bs.red")[-60:])
key(X); ok(until(lambda: heard("bs.red").endswith("key x\n"), 2), "and hears keys again", heard("bs.red")[-60:])
open_picker("grab/area?then=save")
p = taken(lambda: drag(2000, 100, 300, 200)); ok(size(p) == (300, 200), "an area can be dragged", size(p))
open_picker("grab/window?then=save"); look("g4")
p = taken(lambda: drag(300, 150, 200, 120)); ok(size(p) == (200, 120), "without a window to find, an area is drawn", size(p))

open_picker("grab/area?then=edit"); drag(300, 150, 500, 300); time.sleep(1.5); look("g5")
key(CTRL, 17); time.sleep(0.5)
subprocess.run([BIN], timeout=5); time.sleep(0.8); look("g6"); key(ESC); time.sleep(0.4); look("g7")
ink = lambda p, x, y: sum(pixel(p, x, y)) < 130
move(1500, 900); subprocess.run([BIN], timeout=5); time.sleep(0.8); a = look("g8"); ok(ink(a, 1500, 1000 - 200), "the menu opens at the pointer")
move(700, 300); button(True); button(False); time.sleep(0.5); a = look("g9"); ok(not ink(a, 1500, 1000 - 200), "a click elsewhere closes it")
for x, y in ((400, 950), (2500, 950)):  # the empty desktop, on either screen
    move(1500, 900); subprocess.run([BIN], timeout=5); time.sleep(0.8); up = ink(look("g9b"), 1500, 800); time.sleep(0.4)
    move(x, y); button(True); button(False); time.sleep(0.5); ok(up and not ink(look("g9b"), 1500, 800), "so does one on the desktop", (x, y, up)); time.sleep(0.4)

ok("bloodshot" in get(MEDIA, "custom-keybindings") and "/org/mine/" in get(MEDIA, "custom-keybindings"), "other custom shortcuts are kept", get(MEDIA, "custom-keybindings"))
before = shots(); key(PRINT); time.sleep(1.5); look("g10")
drag(2100, 100, 300, 200); time.sleep(1.2); a = look("g11"); ok(a and same(pixel(a, 2150, 150), pixel(base, 2150, 150)), "Print, drag: done", (pixel(a, 2150, 150), pixel(base, 2150, 150)))
move(2900, 500); key(SHIFT, PRINT); time.sleep(1.8); look("g12")
subprocess.run([KEYS, "--remove"], check=True)
ok(get(MEDIA, "custom-keybindings") == "['/org/mine/']" and "Print" in get("org.gnome.shell.keybindings", "show-screenshot-ui") and "Print" in get("org.gnome.shell.keybindings", "screenshot"), "--remove puts GNOME's keys back", get(MEDIA, "custom-keybindings"))
run("quit"); ok(until(lambda: app.poll() is not None, 3), "it quits"); app = start([BIN], "bloodshot.log"); time.sleep(1)
run("settings"); time.sleep(1); look("g13"); key(ESC)
ok(app.poll() is None, "it's still running"); print(open(f"{T}/bloodshot.log").read())
