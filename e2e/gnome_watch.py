# Scrolling captures: a wheel is turned over a native window, and Bloodshot joins what it sees. Each
# row of the page has colours of its own, so a picture tells exactly which rows it has.
exec(open(os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), "gnome_copy.py")).read().split("conf = ")[0])
ROWS = """
WIDE, TALL = 1920, 4000
def row(y):
    v = (y * 2654435761) & 0xFFFFFF; a = bytes((v >> 16, v >> 8 & 255, v & 255)); return (a * 40 + bytes(255 - c for c in a) * 40) * (WIDE // 80)
"""
PAGE = ROWS + """
import gi, signal; gi.require_version('Gtk', '4.0')
from gi.repository import Gtk, GdkPixbuf, GLib
a = Gtk.Application(application_id='bs.page')
def go(a):
    p = GdkPixbuf.Pixbuf.new_from_bytes(GLib.Bytes.new(b''.join(row(y) for y in range(TALL))), GdkPixbuf.Colorspace.RGB, False, 8, WIDE, TALL, WIDE * 3)
    s = Gtk.ScrolledWindow(); i = Gtk.Picture.new_for_pixbuf(p); i.set_can_shrink(False); s.set_child(i)
    w = Gtk.ApplicationWindow(application=a, title='page', decorated=False, default_width=900, default_height=700); w.set_child(s); w.maximize(); w.present()
    v = s.get_vadjustment(); v.connect('value-changed', lambda v: print('at', v.get_value(), flush=True))
    v.connect('changed', lambda v: print('tall', v.get_page_size(), flush=True))
    # Someone throws the wheel: the page is elsewhere at once.
    GLib.unix_signal_add(0, signal.SIGUSR1, lambda: (v.set_value(v.get_value() + 2500), True)[1])
a.connect('activate', go); a.run()
"""
exec(ROWS)
def joined(p, x, w, name):
    """Which rows of the page a picture has, first and last, if they follow each other."""
    if not p: return None
    p.savev(f"{OUT}/{name}.png", "png", [], [])
    known = {row(y)[x * 3:(x + w) * 3]: y for y in range(TALL)}
    b, r, n = p.get_pixels(), p.get_rowstride(), p.get_n_channels()
    def line(v): l = b[v * r:v * r + w * n]; return l if n == 3 else bytes(c for i, c in enumerate(l) if i % 4 < 3)
    out = [known.get(line(v)) for v in range(p.get_height())]
    return (out[0], out[-1]) if None not in out and out == list(range(out[0], out[0] + len(out))) else f"broken: {size(p)} {[i for i, y in enumerate(out) if y is None or i and y != (out[i - 1] or 0) + 1][:6]} {out[:3]} {out[-3:]}"
def prompt(): return find("Bloodshot scrolling")
def asked(what):
    r = until(prompt, 8); ok(r, f"{what}: it says to scroll"); time.sleep(0.3); return r
def slowly(n, gap=0.07):
    for _ in range(abs(n)): wheel(1 if n > 0 else -1); time.sleep(gap)
def done(): x, y, w, h = prompt(); time.sleep(0.4); click(x + w - 30, y + h // 2)
key(ESC); key(ESC); time.sleep(0.4); page = start(["python3", "-c", PAGE], "page.log"); time.sleep(2.5)
app = start([BIN], "bloodshot.log"); time.sleep(1.5); click(900, 900)
TOP = 1080 - int(float(heard("page").split("tall ")[-1].split()[0]))  # the top bar; the page begins under it
ONE = os.environ.get("MONITORS") == "1"

open_picker("grab/scrolling?then=save"); drag(300, 200, 800, 600); r = asked("down"); look("watch-0")
ok(r and r[1] >= 800, "the prompt is beside the area", r); move(700, 500); slowly(15)
p = taken(done); got = joined(p, 300, 800, "watch-1"); ok(got and got[0] == 200 - TOP and got[1] > 1500, "scrolling down joins the page", got); far = got[1] if got and got[0] == 200 - TOP else 0
ok(until(lambda: not prompt(), 3), "and the prompt goes"); ok("at " in heard("page"), "the page itself was scrolled")

open_picker("grab/scrolling/reverse?then=save"); drag(300, 200, 800, 600); asked("up"); move(700, 500); slowly(-22)
p = taken(done); got = joined(p, 300, 800, "watch-2"); ok(got == (200 - TOP, far), "scrolling up joins it, too", (got, far))

open_picker("grab/scrolling?then=save"); drag(300, 200, 800, 600); asked("too fast"); move(700, 500); slowly(3); time.sleep(0.3); page.send_signal(10); time.sleep(1)
x, y, w, h = prompt(); a = look("watch-3"); ok(same(pixel(a, x + w // 2, y), (0xDC, 0x1F, 0x3A)), "it says when the page went too far", pixel(a, x + w // 2, y))
slowly(-24); slowly(8); time.sleep(0.3); a = look("watch-4"); ok(not same(pixel(a, x + w // 2, y), (0xDC, 0x1F, 0x3A)), "and finds its place again", pixel(a, x + w // 2, y))
p = taken(lambda: run("grab/scrolling")); got = joined(p, 300, 800, "watch-5"); ok(got and got[0] == 200 - TOP and got[1] > 1100, "the same command again ends it, and nothing is missing", got)

move(700, 500); wheel(-60); time.sleep(0.5)
open_picker("grab/scrolling?then=save"); drag(1, 40, 1800, 1030); r = asked("a whole screen"); ok(r and (r[1] < 60 if ONE else r[0] >= 1920), "with no room beside the area, the prompt lies over its start, or on the other screen", r)
move(700, 500); slowly(12); p = taken(done); got = joined(p, 1, 1800, "watch-6"); ok(got and got[0] == 40 - TOP and got[1] > 1800, "and isn't in the picture either way", got)

open_picker("grab/scrolling?then=save"); drag(300, 200, 800, 600); asked("cancel"); x, y, w, h = prompt()
ok(taken(lambda: click(x + w - 100, y + h // 2), 1.5) is None and not prompt(), "Cancel keeps nothing")
p = taken(lambda: (open_picker("grab/area?then=save"), drag(300, 200, 100, 80))); ok(size(p) == (100, 80), "other captures work afterwards", size(p))

# On a screen at 200% GNOME and X may each count its pixels their own way. The pointer goes by large ones.
DC, STATE = "org.gnome.Mutter.DisplayConfig", "/org/gnome/Mutter/DisplayConfig"
serial, screens, _, kind = call(DC, STATE, DC, "GetCurrentState").unpack(); apart = 960 if kind.get("layout-mode") == 1 else 1920
call(DC, STATE, DC, "ApplyMonitorsConfig", GLib.Variant("(uua(iiduba(ssa{sv}))a{sv})", (serial, 1, [(i * apart, 0, 2.0, 0, i == 0, [(m[0][0], m[1][0][0], {})]) for i, m in enumerate(screens)], {}))); time.sleep(2)
def move(x, y): glide(0, 1300); glide(0, -200); glide(-4200, 0); glide(0, 1300); time.sleep(0.03); glide(x + 0.3, y - 539 + 0.3); time.sleep(0.08)
def rows(p, x, y, w, h):
    b, r, n = p.get_pixels(), p.get_rowstride(), p.get_n_channels()
    return [bytes(c for i, c in enumerate(b[v * r + x * n:v * r + (x + w) * n]) if n == 3 or i % 4 < 3) for v in range(y, y + h)]
said = subprocess.run(["xwininfo", "-root"], capture_output=True, text=True).stdout; each = int(said.split("Width:")[1].split()[0]) / 960 / len(screens)
click(900, 500); before = look("watch-7"); open_picker("grab/scrolling?then=save"); drag(150, 100, 500, 250); r = asked("at 200%"); move(400, 300); slowly(5); time.sleep(0.4); after = look("watch-8")
def finish(): x, y, w, h = prompt(); click((x + w - 30) / each, (y + h / 2) / each)
p = taken(finish); p and p.savev(f"{OUT}/watch-9.png", "png", [], [])
ok(p and p.get_width() == 1000 and p.get_height() > 700, "a scaled screen is joined with all its pixels", (size(p), size(before), each, apart, r))
Y = 200 if apart == 960 else 201  # where every pixel counts, the pointer comes up from an odd one
ok(p and rows(p, 0, 0, 1000, 500) == rows(before, 300, Y, 1000, 500) and rows(p, 0, p.get_height() - 500, 1000, 500) == rows(after, 300, Y, 1000, 500), "from the area that was picked")
ok(app.poll() is None, "it's still running"); print(heard("bloodshot"))
