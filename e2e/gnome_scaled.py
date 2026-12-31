# Scrolling captures on scaled screens, and one whose video breaks off. The page is gnome_watch.py's.
exec(open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), "gnome_watch.py")).read().split("# Down, up, too far")[0])

# On a scaled screen GNOME and X may each count its pixels their own way. The pointer goes by large ones.
DC, STATE = "org.gnome.Mutter.DisplayConfig", "/org/gnome/Mutter/DisplayConfig"
def scaled(by):
    """Sets every screen to this scale, if GNOME offers it. Answers how many of X's pixels the pointer has in one of its own."""
    global LOW, apart
    serial, screens, _, kind = call(DC, STATE, DC, "GetCurrentState").unpack(); apart = round(1920 / by) if kind.get("layout-mode") == 1 else 1920
    if not all(any(abs(k - by) < 0.01 for k in m[1][0][5]) for m in screens): return None
    near = [min(m[1][0][5], key=lambda k: abs(k - by)) for m in screens]
    call(DC, STATE, DC, "ApplyMonitorsConfig", GLib.Variant("(uua(iiduba(ssa{sv}))a{sv})", (serial, 1, [(i * apart, 0, near[i], 0, i == 0, [(m[0][0], m[1][0][0], {})]) for i, m in enumerate(screens)], {}))); time.sleep(2)
    LOW = round(1080 / by) - 1; said = subprocess.run(["xwininfo", "-root"], capture_output=True, text=True).stdout
    return int(said.split("Width:")[1].split()[0]) * by / 1920 / len(screens)
def move(x, y): glide(0, 1300); glide(0, -200); glide(-4200, 0); glide(0, 1300); time.sleep(0.03); glide(x + 0.3, y - LOW + 0.3); time.sleep(0.08)
def rows(p, x, y, w, h):
    b, r, n = p.get_pixels(), p.get_rowstride(), p.get_n_channels()
    return [bytes(c for i, c in enumerate(b[v * r + x * n:v * r + (x + w) * n]) if n == 3 or i % 4 < 3) for v in range(y, y + h)]
def finish(): x, y, w, h = prompt(); click((x + w - 30) / each, (y + h / 2) / each)
each = scaled(1.25)
if each:
    # Their width and height are rounded apart from each other, which shows most in narrow, tall ones.
    for w in 50, 102:
        open_picker("grab/scrolling?then=save"); drag(150, 100, w, 700); r = asked(f"{w} by 700 at 125%")
        for _ in range(3): page.send_signal(12); time.sleep(0.3)
        p = r and taken(finish); p and p.savev(f"{OUT}/watch-{w}.png", "png", [], [])
        ok(p and abs(p.get_width() - w * 1.25) <= 1 and abs(p.get_height() - 875 - 150) <= 1, "a narrow, tall area is joined on a screen at 125%", (size(p), each, apart, r))
else: print("no screen at 125% here")
each = scaled(2); move(400, 300); wheel(-60); time.sleep(0.5)
click(900, 500); before = look("watch-7"); open_picker("grab/scrolling?then=save"); drag(150, 100, 500, 250); r = asked("at 200%"); move(400, 300); slowly(5); time.sleep(0.4); after = look("watch-8")
p = taken(finish); p and p.savev(f"{OUT}/watch-9.png", "png", [], [])
ok(p and p.get_width() == 1000 and p.get_height() > 700, "a scaled screen is joined with all its pixels", (size(p), size(before), each, apart, r))
Y = 200 if apart == 960 else 201  # where every pixel counts, the pointer comes up from an odd one
ok(p and rows(p, 0, 0, 1000, 500) == rows(before, 300, Y, 1000, 500) and rows(p, 0, p.get_height() - 500, 1000, 500) == rows(after, 300, Y, 1000, 500), "from the area that was picked")

# At last without PipeWire, which there's no coming back from.
wheel(-60); time.sleep(0.5); open_picker("grab/scrolling?then=save"); drag(150, 100, 500, 250); asked("until the video breaks off"); move(400, 300); slowly(5); time.sleep(0.4); had = look("watch-10")
def cut_off(): video.terminate(); time.sleep(1); slowly(3)
p = taken(cut_off); p and p.savev(f"{OUT}/watch-11.png", "png", [], [])
ok(until(lambda: not prompt(), 3), "the prompt goes when nothing can be seen any more", prompt())
ok(p and p.get_height() > 700 and rows(p, 0, p.get_height() - 500, 1000, 500) == rows(had, 300, Y, 1000, 500), "and what there was until then is kept", size(p))
ok(app.poll() is None, "it's still running"); print(heard("bloodshot"))
