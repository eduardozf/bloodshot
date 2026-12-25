# Copying closes the capture, unless the setting says otherwise.
exec(open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), "gnome_speed.py")).read().split('window("bs.red"')[0])
def find(title):
    """A shown window's facts; the helper windows that share its name are tiny or hidden."""
    for l in subprocess.run(["xwininfo", "-root", "-tree"], capture_output=True, text=True).stdout.splitlines():
        if f'"{title}": ("bloodshot"' not in l: continue
        said = subprocess.run(["xwininfo", "-id", l.split()[0]], capture_output=True, text=True).stdout
        v = dict(q.strip().split(":", 1) for q in said.splitlines() if ":" in q)
        if "IsViewable" in said and int(v["Width"]) > 200: return [int(v[k]) for k in ("Absolute upper-left X", "Absolute upper-left Y", "Width", "Height")]
def up(title): return find(title) is not None
def place(title): return find(title)
def click(x, y): move(x, y); button(True); button(False); time.sleep(0.3)
conf = lambda k: next((l.split(" = ")[1].strip() for l in open(f"{HOME}/.config/bloodshot/config") if l.startswith(k + " ")), None)
C, V, X, A = 46, 47, 45, 30
os.makedirs(f"{HOME}/.config/bloodshot", exist_ok=True)
open(f"{HOME}/.config/bloodshot/config", "w").write("ocr-language = eng+por\n")  # an older file, without the new setting
window("bs.red", "#d02020"); time.sleep(1.5)
app = start([BIN], "bloodshot.log"); time.sleep(1.2)
click(250, 150); key(X); time.sleep(0.4)
def capture(): run("grab/repeat?then=edit"); r = until(lambda: up("Bloodshot"), 5); time.sleep(0.6); return r
run("grab/area?then=edit"); time.sleep(0.8); drag(300, 150, 500, 300)
ok(until(lambda: up("Bloodshot"), 5), "the editor opens"); time.sleep(0.6)
key(CTRL, C); ok(until(lambda: not up("Bloodshot"), 2), "Ctrl+C closes it"); time.sleep(0.3); look("copy-1")
ok(until(lambda: heard("bs.red").rstrip().endswith("active True"), 2), "the app underneath gets the keyboard back"); key(V)
ok(until(lambda: "picture 500 300" in heard("bs.red"), 4), "and the picture can be pasted there", heard("bs.red")[-80:])
run("show"); ok(until(lambda: up("Bloodshot"), 3), "Show last capture brings it back"); time.sleep(0.6)
x, y, w, h = place("Bloodshot"); click(x + 50, y + 23)
ok(until(lambda: not up("Bloodshot"), 2), "so does the Copy button close it")
capture(); x, y, w, h = place("Bloodshot"); key(A); drag(x + w // 2 - 80, y + h // 2 - 50, 140, 80); time.sleep(0.2); key(CTRL, C); time.sleep(0.7)
ok(up("Bloodshot"), "copying one annotation leaves it open"); look("copy-2"); run("grab/repeat?then=thumbnail"); time.sleep(1.5); a = look("copy-3")
shown = lambda p: sum(pixel(p, 1675, 1015)) < 130  # the preview's dark frame, bottom right
click(1675, 1041); time.sleep(0.5); b = look("copy-5"); ok(shown(a) and not shown(b), "copying from the small preview closes that too", (pixel(a, 1675, 1015), pixel(b, 1675, 1015)))

run("settings"); time.sleep(0.9); x, y, w, h = place("Bloodshot settings"); click(x + 548, y + 186); time.sleep(0.4)
n = len(played()); ok(n >= 3 and all("52964 " in l and "--volume" not in l and "media.role=event" in l for l in played()), "every capture so far made its sound, at the volume that is set", played()[:1])
click(x + 548, y + 306); time.sleep(0.4); move(x + 300, y + 540); look("copy-4")
ok(conf("close-after-copy") == "no", "the switch in Settings turns it off", conf("close-after-copy")); key(ESC); time.sleep(0.4)
capture(); key(CTRL, C); time.sleep(0.8); ok(up("Bloodshot"), "then the editor stays open")
ok(conf("capture-sound") == "no" and len(played()) == n, "without the sound, a capture is silent", (conf("capture-sound"), len(played()), n))
run("settings"); time.sleep(0.9); x, y, w, h = place("Bloodshot settings"); click(x + 548, y + 306); time.sleep(0.4); ok(conf("capture-sound") == "yes" and len(played()) == n + 1, "turning it on plays it once"); key(ESC)
ok(app.poll() is None, "it's still running"); print(heard("bloodshot"))
