#!/bin/sh
# Scrolling captures on sway: someone turns the wheel over a native Wayland window, and Bloodshot
# joins what it sees. Each picture must be exactly the page, as a screen tall enough shows it.
export HOME=/tmp/bs-home-s XDG_RUNTIME_DIR=/tmp/bs-run-s XDG_CONFIG_HOME= XDG_CACHE_HOME=
rm -rf "$HOME" "$XDG_RUNTIME_DIR"; mkdir -p "$HOME"; mkdir -m 700 "$XDG_RUNTIME_DIR"
here=$(cd "$(dirname "$0")" && pwd); BIN=${BIN:-/tmp/bloodshot}; OUT=${OUT:-/tmp/bs-out}; mkdir -p "$OUT"; FAILS=0
ok() { echo "ok   $1"; }; bad() { echo "FAIL $1"; FAILS=$((FAILS+1)); }
printf 'output HEADLESS-1 resolution 1280x800 bg #2B3A4A solid_color\nxwayland force\nseat * xcursor_theme clear 24\ndefault_border none\ndefault_floating_border none\nfor_window [app_id="foot"] floating enable, move absolute position 100 60\nexec env > %s/env\n' "$HOME" > "$HOME/sway"
# A real screen lays the pointer over the picture, but one without hardware draws it in. So it's a clear one.
mkdir -p "$HOME/icons/clear/cursors"; export XCURSOR_PATH="$HOME/icons" XCURSOR_THEME=clear
python3 -c 'import struct, sys; sys.stdout.buffer.write(b"Xcur" + struct.pack("<15I", 16, 0x10000, 1, 0xFFFD0002, 24, 28, 36, 0xFFFD0002, 24, 1, 1, 1, 0, 0, 0) + bytes(4))' > "$HOME/icons/clear/cursors/default"
for c in left_ptr text xterm crosshair pointer hand2; do ln -s default "$HOME/icons/clear/cursors/$c"; done
# Never the real desktop's bus.
export DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent DISPLAY= WAYLAND_DISPLAY= SWAYSOCK=
for t in sway grim foot less xclip xdotool convert dbus-launch; do command -v $t >/dev/null || { bad "$t is missing"; exit 1; }; done
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman sway -c "$HOME/sway" > "$HOME/sway.log" 2>&1 & SWAY=$!
i=0; while [ ! -s "$HOME/env" ] && [ $i -lt 60 ]; do sleep 0.1; i=$((i+1)); done; sleep 0.5
for v in DISPLAY WAYLAND_DISPLAY SWAYSOCK; do export "$v=$(sed -n "s/^$v=//p" "$HOME/env")"; done
mkfifo "$HOME/mouse"; python3 "$here/wheel.py" 1280 800 < "$HOME/mouse" & exec 3> "$HOME/mouse"
mouse() { printf '%s\n' "$@" >&3; }
i=1; while [ $i -le 120 ]; do echo "line $i $((i*7919)) $((i*i*31)) $((i*i*i%99991))"; i=$((i+1)); done > "$HOME/page.txt"
clip() { timeout 5 xclip -selection clipboard -t image/png -o > "$HOME/clip.png" 2>/dev/null; identify -format '%wx%h' "$HOME/clip.png" 2>/dev/null; }
# Waits for a window of ours, and sets X Y WIDTH HEIGHT to where it is.
window() { i=0; while [ $i -lt 60 ]; do w=$(xdotool search --onlyvisible --name "^$1\$" 2>/dev/null | head -1); [ -n "$w" ] && { eval "$(xdotool getwindowgeometry --shell "$w" | grep -E '^(X|Y|WIDTH|HEIGHT)=')"; return 0; }; sleep 0.1; i=$((i+1)); done; return 1; }
gone() { i=0; while [ $i -lt 50 ]; do [ -z "$(xdotool search --onlyvisible --name "^$1\$" 2>/dev/null)" ] && return 0; sleep 0.1; i=$((i+1)); done; return 1; }
drag() { mouse "move $1 $2"; sleep 0.1; mouse press "move $((($1+$3)/2)) $((($2+$4)/2))" "move $3 $4"; sleep 0.1; mouse release; }
# Opens the page in a window of this size.
page() { foot -o pad=0x0 -o font='DejaVu Sans Mono:size=10' -w "$1x$2" less --mouse --wheel-lines=3 "$HOME/page.txt" 2>/dev/null & PAGE=$!; sleep 0.8; }
shut() { kill $PAGE; wait $PAGE 2>/dev/null; sleep 0.2; }
# Starts a capture ("" or /reverse), picks an area, and waits until it may be scrolled.
start() { "$BIN" "grab/scrolling$1?then=copy"; window "Bloodshot capture" || bad "no picker"; sleep 0.2; drag $2 $3 $4 $5; window "Bloodshot scrolling" || bad "nothing says to scroll"; sleep 0.2; }
finish() { mouse "move $((X+WIDTH-25)) $((Y+HEIGHT/2))"; sleep 0.1; mouse press release; gone "Bloodshot scrolling" || bad "Done doesn't end it"; sleep 0.8; }
# Compares what was copied with a part of the whole page: name, then width, height and place there.
whole() {
  got=$(clip); cp "$HOME/clip.png" "$OUT/watch-$1.png"; convert "$HOME/whole-$2.png" -crop "$3x${got#*x}+$4+$5" +repage "$HOME/want.png"
  if [ "${got%x*}" = "$3" ] && [ "${got#*x}" -ge "$6" ] && [ "$(compare -metric AE "$HOME/clip.png" "$HOME/want.png" null: 2>&1)" = 0 ]; then ok "$7, $got"; else bad "$7: $got, $(compare -metric AE "$HOME/clip.png" "$HOME/want.png" null: 2>&1) pixels differ"; fi
}
# The whole page at once, in a window as tall as it takes.
for w in 800 1280; do
  swaymsg -q output HEADLESS-1 resolution 1280x2400; sleep 0.3; page $w 2300; swaymsg -q '[app_id="foot"] move absolute position 0 0'; sleep 0.4
  grim -g "0,0 ${w}x2300" "$HOME/whole-$w.png"; shut
done
swaymsg -q output HEADLESS-1 resolution 1280x800; sleep 0.4
"$BIN" 2> "$HOME/log" & APP=$!; sleep 1.2

page 800 600; start "" 110 65 890 600; [ "$Y" -ge 600 ] && ok "the prompt is beside the area" || bad "the prompt is at $X,$Y"
mouse "move 400 300" "wheel 25 0.08"; sleep 2.6; finish; whole down 800 780 10 5 1500 "scrolling down joins the page"
shut

# Far too fast, then back, and on from there. The same command again ends it.
warns() { grim "$OUT/watch-$1.png"; [ "$(convert "$OUT/watch-$1.png" -format "%[pixel:p{$((X+WIDTH/2)),$Y}]" info:)" = "srgb(220,31,58)" ]; }
page 800 600; start "" 110 65 890 600; mouse "move 400 300" "wheel 4 0.08" "wheel -2 0.08" "wheel 4 0.08" "wheel 25"; sleep 1.8
warns lost && ok "it says when the page went too far" || bad "nothing says that it went too far"
mouse "wheel -24 0.05" "wheel 8 0.08"; sleep 2.8; warns found && bad "it doesn't find its place again" || ok "and finds its place again"
"$BIN" "grab/scrolling"; sleep 0.8; whole again 800 780 10 5 900 "the same command again ends it, and nothing is missing"
shut

# Everything there is, upwards from the end: the prompt has to lie over the page.
page 1280 800; swaymsg -q '[app_id="foot"] move absolute position 0 0'; mouse "move 400 300" "wheel 45 0.02"; sleep 1.2; start /reverse 0 0 1279 780; [ "$Y" -ge 700 ] && ok "with no room beside the area, the prompt lies over its start" || bad "the prompt is at $X,$Y"
mouse "move 400 300" "wheel -45 0.06"; sleep 3.4; finish; whole up 1280 1279 0 0 1800 "and still isn't in the picture"
shut

# Cancel keeps nothing, and leaves room for other captures.
page 800 600; before=$(clip; cksum < "$HOME/clip.png"); start "" 110 65 890 600; mouse "wheel 3 0.05" "move $((X+WIDTH-100)) $((Y+HEIGHT/2))"; sleep 0.4; mouse press release
gone "Bloodshot scrolling" && [ "$(clip; cksum < "$HOME/clip.png")" = "$before" ] && ok "Cancel keeps nothing" || bad "Cancel left $(clip)"
"$BIN" "grab/fullscreen?then=copy"; sleep 1.5; [ "$(clip)" = 1280x800 ] && ok "other captures work afterwards" || bad "then a capture gives $(clip)"
shut

# A scaled screen is captured with all its pixels. The mouse still counts those, and X only half as many.
"$BIN" quit; swaymsg -q output HEADLESS-1 resolution 1280x2400 scale 2; sleep 0.4; page 640 1150; swaymsg -q '[app_id="foot"] move absolute position 0 0'; sleep 0.4
grim -g "0,0 640x1150" "$HOME/whole-sharp.png"; shut; swaymsg -q output HEADLESS-1 resolution 1280x800; sleep 0.4
"$BIN" 2>> "$HOME/log" & sleep 1.6
page 640 300; swaymsg -q '[app_id="foot"] move absolute position 0 0'; sleep 0.2; start "" 10 10 1270 540
mouse "move 400 300" "wheel 10 0.08"; sleep 1.4; X=$((X*2)) Y=$((Y*2)) WIDTH=$((WIDTH*2)) HEIGHT=$((HEIGHT*2)); finish; whole scaled sharp 1260 10 10 900 "a scaled screen is joined with all its pixels"
shut; swaymsg -q output HEADLESS-1 scale 1; sleep 0.4

# Without grim, the portal's pictures of the whole screen do.
"$BIN" quit; sleep 0.4; mkdir "$HOME/bin"; ln -s "$(command -v fc-match)" "$HOME/bin/fc-match"; eval "$(dbus-launch --sh-syntax)"
cat > "$HOME/portal.py" <<'P'
import os, subprocess, sys, dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); bus = dbus.SessionBus()
name = dbus.service.BusName('org.freedesktop.portal.Desktop', bus)
class P(dbus.service.Object):
    n = 0
    @dbus.service.method('org.freedesktop.portal.Screenshot', in_signature='sa{sv}', out_signature='o', sender_keyword='who')
    def Screenshot(self, parent, options, who=None):
        path = '/org/freedesktop/portal/desktop/request/' + who[1:].replace('.', '_') + '/' + options['handle_token']
        P.n += 1; file = f'{sys.argv[1]}/portal-{P.n}.png'
        def answer():
            subprocess.run(['grim', '-l', '1', file]); m = dbus.lowlevel.SignalMessage(path, 'org.freedesktop.portal.Request', 'Response')
            m.append(dbus.UInt32(0), dbus.Dictionary({'uri': 'file://' + file}, signature='sv'), signature='ua{sv}'); bus.send_message(m)
        GLib.timeout_add(20, answer); return dbus.ObjectPath(path)
P(bus, '/org/freedesktop/portal/desktop'); GLib.MainLoop().run()
P
python3 "$HOME/portal.py" "$HOME" 2> "$HOME/portal.log" & PORTAL=$!; sleep 0.8; PATH="$HOME/bin" "$BIN" 2> "$HOME/log" & sleep 1.2
page 800 600; start "" 110 65 890 600; mouse "move 400 300" "wheel 8 0.4"; sleep 3.8; finish; whole portal 800 780 10 5 700 "the portal's pictures are joined, too"
ls "$HOME"/portal-*.png >/dev/null 2>&1 && bad "the portal's files are left behind" || ok "and none of its files stay"
"$BIN" quit; sleep 0.3; [ $FAILS = 0 ] || cat "$HOME/log" "$HOME/portal.log"
kill $PORTAL $SWAY $DBUS_SESSION_BUS_PID 2>/dev/null; exit $FAILS
