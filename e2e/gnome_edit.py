# Drawing redraws only what changed. Whatever a drag leaves on screen must be what a full redraw shows.
window("bs.red", "#3050a0"); time.sleep(1.5)
app = start([BIN], "bloodshot.log"); time.sleep(1.5)
move(600, 400); button(True); button(False); time.sleep(0.3); key(45); time.sleep(0.3)
run("grab/fullscreen?then=edit"); time.sleep(1.5)
def differ(p, q):
    a, b = p.get_pixels(), q.get_pixels(); w, h, n, r = p.get_width(), p.get_height(), p.get_n_channels(), p.get_rowstride()
    return [(x, y) for y in range(40, h - 180, 2) for x in range(0, w, 2) if max(abs(a[y * r + x * n + k] - b[y * r + x * n + k]) for k in range(3)) > 8]
for name, code in (("box", 19), ("arrow", 30), ("pen", 25), ("oval", 24), ("step", 49), ("highlighter", 35)):
    move(700, 350); key(code); time.sleep(0.15); button(True)
    for k in range(30): nudge([16, -9, 12][k % 3], [9, 11, -8][k % 3])
    for k in range(12): nudge(-14, -7)
    time.sleep(0.2); mid = look(f"edit-{name}"); time.sleep(0.4); button(False); time.sleep(0.15); key(ESC) if name == "step" else None
    after = look(f"edit-{name}-after"); time.sleep(0.4)
    d = differ(mid, after)
    ok(len(d) < 900, f"{name}: dragged and finished look alike", (len(d), d[:3], d[-3:]))
ok(app.poll() is None, "it's still running")
