"""A mouse for sway without one: moves, clicks and turns the wheel as told on stdin, through
wlroots' virtual pointer, so that native windows get it like any other.
  move X Y | press | release | wheel STEPS [SECONDS BETWEEN]   negative steps turn it upwards"""
import os, socket, struct, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
W, H = int(sys.argv[1]), int(sys.argv[2])
def send(obj, op, *words):
    body = b"".join(w if isinstance(w, bytes) else struct.pack("=i", w) if w < 0 else struct.pack("=I", w) for w in words)
    s.sendall(struct.pack("=III", obj, (len(body) + 8) << 16 | op, 0)[:8] + body)
def text(t): b = t.encode() + b"\0"; return struct.pack("=I", len(b)) + b + b"\0" * (-len(b) % 4)
REGISTRY, SYNC, MANAGER, MOUSE = 2, 3, 4, 5
send(1, 1, REGISTRY); send(1, 0, SYNC)
buf, name, done = b"", None, False
while not done:
    buf += s.recv(65536)
    while len(buf) >= 8:
        obj, head = struct.unpack("=II", buf[:8]); n = head >> 16
        if len(buf) < n: break
        body, buf = buf[8:n], buf[n:]
        if obj == REGISTRY and head & 0xFFFF == 0 and b"zwlr_virtual_pointer_manager_v1\0" in body: name = struct.unpack("=I", body[:4])[0]
        done = done or obj == SYNC
if name is None: sys.exit("this compositor has no virtual pointers")
send(REGISTRY, 0, name, text("zwlr_virtual_pointer_manager_v1"), 1, MANAGER); send(MANAGER, 0, 0, MOUSE)
now = lambda: int(time.monotonic() * 1000) & 0xFFFFFFFF
for line in sys.stdin:
    what, *n = line.split()
    if what == "move": send(MOUSE, 1, now(), int(n[0]), int(n[1]), W, H)
    if what in ("press", "release"): send(MOUSE, 2, now(), 0x110, int(what == "press"))
    if what == "wheel":
        steps = int(n[0]); way = 1 if steps > 0 else -1
        for _ in range(abs(steps)):
            send(MOUSE, 5, 0); send(MOUSE, 7, now(), 0, way * 15 * 256, way); send(MOUSE, 4); time.sleep(float(n[1]) if len(n) > 1 else 0)
    send(MOUSE, 4); time.sleep(0.02)
