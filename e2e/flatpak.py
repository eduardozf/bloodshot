# The Flatpak in GNOME: every picture comes through the portal, and files only go where it was let in.
ID, TAB, ENTER, O, W = "io.github.eduardozf.bloodshot", 15, 28, 24, 17
# The user's folder for pictures needn't be called that.
DIR = f"{HOME}/Imagens/Bloodshot"; os.makedirs(f"{HOME}/Imagens"); os.makedirs(f"{HOME}/.config", exist_ok=True)
open(f"{HOME}/.config/user-dirs.dirs", "w").write('XDG_PICTURES_DIR="$HOME/Imagens"\n')
STORE = "org.freedesktop.impl.portal.PermissionStore"
def answer(): return call(STORE, "/org/freedesktop/impl/portal/PermissionStore", STORE, "Lookup", GLib.Variant("(ss)", ("screenshot", "screenshot")))[0].get(ID)
def set_answer(v): call(STORE, "/org/freedesktop/impl/portal/PermissionStore", STORE, "SetPermission", GLib.Variant("(sbssas)", ("screenshot", True, "screenshot", ID, [v])))
def said(*cmd, **k): return subprocess.run(cmd, capture_output=True, text=True, timeout=20, **k).stdout
def words(): return subprocess.run(["timeout", "3", "xclip", "-selection", "clipboard", "-o"], capture_output=True).stdout.decode(errors="replace").strip()
def conf(k): return next((l.split(" = ")[1].strip() for l in open(f"{HOME}/.var/app/{ID}/config/bloodshot/config") if l.startswith(k + " ")), None)
def up(title): return f'"{title}": (' in said("xwininfo", "-root", "-tree")
def leftovers(): return glob.glob(f"{HOME}/**/Screenshot*.png", recursive=True)

# What it asks for, and nothing more.
want = ["[Context]", "filesystems=xdg-pictures:create;", "shared=network;ipc;", "sockets=x11;"]
got = sorted(l for l in said("flatpak", "info", "--show-permissions", ID).splitlines() if l)
ok(got == want, "it asks for four permissions", got)

allow(names=[""])  # for this script's own pictures, which have no name
def shown(): p = look("fp-0"); return p and same(pixel(p, 300, 300), (208, 32, 32))
window("bs.red", "#d02020"); until(shown, 20); time.sleep(0.5); move(600, 400); button(True); button(False); time.sleep(0.4)
base = look("fp-0")
app = start([BIN], "bloodshot.log"); ok(until(lambda: ID in said("flatpak", "ps", "--columns=application"), 10), "it runs in a sandbox"); time.sleep(1.5)
ok(answer() is None, "nothing was allowed yet", answer())
def first():
    run("grab/fullscreen?then=save"); time.sleep(3); key(TAB); time.sleep(0.2); key(ENTER)
p = taken(first, 8); ok(size(p) == (1920, 1080), "GNOME asks once, and the screen is captured", size(p))
ok(answer() == ["yes"], "the answer is kept under the Flatpak's name", answer())
ok(p and same(pixel(p, 300, 300), pixel(base, 300, 300)) and same(pixel(p, 960, 540), pixel(base, 960, 540)), "a Wayland window is in the picture, and the question isn't", p and (pixel(p, 300, 300), pixel(p, 960, 540)))
ok(os.path.isdir(DIR) and len(os.listdir(DIR)) == 1 and not leftovers(), "it's in the user's own pictures folder, and the portal's file is gone", (shots(), leftovers()))

# GNOME's own shortcut, with the command the settings name.
gset(f"{MEDIA}.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/bloodshot-area/", "command", f"flatpak run {ID} grab/area?then=save")
time.sleep(0.5); key(PRINT); ok(until(picker, 8), "Print opens the picker"); time.sleep(0.6)
p = taken(lambda: drag(300, 150, 300, 200)); ok(size(p) == (300, 200) and same(pixel(p, 150, 100), pixel(base, 450, 250)), "and an area is captured", size(p))
ok(not leftovers(), "with nothing left behind", leftovers())

# The tools that came along.
subprocess.run(["convert", "-size", "700x300", "xc:white", "-font", f"{HOME}/.local/share/bloodshot/Inter-Medium.ttf", "-pointsize", "32", "-annotate", "+60+150", "The invoice is due on Friday", f"{DIR}/words.png"], check=True)
subprocess.run(["qrencode", "-s", "6", "-o", f"{DIR}/code.png", "https://example.com/hello?x=1"], check=True)
def read(name, want):
    if up("Bloodshot"): key(CTRL, W); until(lambda: not up("Bloodshot"), 5)
    run(f"{DIR}/{name}"); until(lambda: up("Bloodshot"), 10); time.sleep(0.8); key(CTRL, O)
    good = until(lambda: words() == want, 10)
    if not good: look("fp-" + name.split(".")[0])
    return good
ok(read("words.png", "The invoice is due on Friday"), "Tesseract reads text", words())
ok(read("code.png", "https://example.com/hello?x=1"), "ZBar reads a QR code", words())
ok("curl" in said("flatpak", "run", "--command=curl", ID, "--version"), "curl is there for uploads")
langs = said("flatpak", "run", "--command=tesseract", ID, "--list-langs").split()
ok({"eng", "deu", "fra", "ita", "por", "spa", "rus", "jpn", "kor", "chi_sim"} <= set(langs), "Tesseract has its languages", langs)

# Anywhere else, the user says where in the desktop's own dialog. The home folder isn't in the sandbox.
def click(x, y): move(x, y); button(True); button(False); time.sleep(0.8)
key(CTRL, SHIFT, S); time.sleep(4); click(65, 102); look("fp-1"); click(*((834, 548) if owned("org.gnome.Nautilus") else (828, 55)))
new = until(lambda: glob.glob(f"{HOME}/Capture*.png"), 6); ok(new and until(lambda: size(GdkPixbuf.Pixbuf.new_from_file(new[0])) == (198, 198), 2), "Save As reaches a folder the sandbox doesn't", (new, shots())); look("fp-2")
key(CTRL, W); time.sleep(0.5)

# The dialog asks before it replaces a file, since Bloodshot doesn't ask again.
run(f"{DIR}/code.png"); until(lambda: up("Bloodshot"), 10); time.sleep(0.8)
key(CTRL, SHIFT, S); time.sleep(4); [key(k) for k in (17, 24, 19, 32, 31)]; time.sleep(0.3); click(*((834, 548) if owned("org.gnome.Nautilus") else (828, 55)))
look("fp-6"); ok(size(GdkPixbuf.Pixbuf.new_from_file(f"{DIR}/words.png")) == (700, 300), "a file that's there isn't replaced without a question")
key(ESC); time.sleep(0.5); key(ESC); time.sleep(0.5); key(CTRL, W); time.sleep(0.5)

# A folder that isn't the sandbox's to write to must not look like one that is.
run("quit"); until(lambda: app.poll() is not None, 5)
c = f"{HOME}/.var/app/{ID}/config/bloodshot/config"; t = open(c).read(); n = conf("count")
open(c, "w").write("\n".join(f"folder = {HOME}/Elsewhere" if l.startswith("folder ") else l for l in t.splitlines()) + "\n")
app = start(["env", "XDG_SESSION_TYPE=tty", BIN], "bloodshot2.log"); time.sleep(2)
p = taken(lambda: run("grab/fullscreen?then=save"), 5); ok(p is None and conf("count") == n and not os.path.exists(f"{HOME}/Elsewhere"), "a folder out of reach isn't reported as saved to", (size(p), conf("count"), n)); look("fp-3")
run("quit"); until(lambda: app.poll() is not None, 5); open(c, "w").write(t)
# A session begun from a console doesn't say that it's Wayland. X does.
app = start(["env", "XDG_SESSION_TYPE=tty", BIN], "bloodshot3.log"); time.sleep(2)
p = taken(lambda: run("grab/fullscreen?then=save")); ok(p and same(pixel(p, 300, 300), pixel(base, 300, 300)), "in a session that doesn't say what it is, too", p and pixel(p, 300, 300))
set_answer("no"); time.sleep(0.3)
before = shots(); run("grab/fullscreen?then=save"); ok(until(lambda: up("Bloodshot message"), 5), "after a no, it says so"); look("fp-4")
time.sleep(2); ok(shots() == before and not leftovers(), "and nothing is captured", (shots() - before, leftovers()))
run("settings"); time.sleep(1); look("fp-5")
d = said("env", "XDG_SESSION_TYPE=tty", BIN, "--diagnose"); print(d)
ok(all(w in d for w in ("package       Flatpak", "Wayland with XWayland", "offers screenshots", "tesseract, zbarimg, curl, zenity")), "--diagnose tells a Flatpak apart", d)
ok(app.poll() is None, "it's still running"); print(heard("bloodshot"), heard("bloodshot2"), heard("bloodshot3"))
