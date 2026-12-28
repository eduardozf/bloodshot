#!/bin/sh
# A real Wayland session: sway without a screen, first through grim, then through a stand-in portal.
export HOME=/tmp/bs-home-w XDG_RUNTIME_DIR=/tmp/bs-run-w XDG_CONFIG_HOME= XDG_CACHE_HOME=
rm -rf "$HOME" "$XDG_RUNTIME_DIR"; mkdir -p "$HOME"; mkdir -m 700 "$XDG_RUNTIME_DIR"
BIN=${BIN:-/tmp/bloodshot}; OUT=${OUT:-/tmp/bs-out}; mkdir -p "$OUT"; FAILS=0
ok() { echo "ok   $1"; }; bad() { echo "FAIL $1"; FAILS=$((FAILS+1)); }
printf 'output HEADLESS-1 resolution 1280x800 bg #2B3A4A solid_color\nxwayland force\nfor_window [app_id="foot"] floating enable, move position 100 100\nexec env > %s/env\n' "$HOME" > "$HOME/sway"
# Never the real desktop's bus: its portal would hand over a picture of the real screen.
export DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent DISPLAY= WAYLAND_DISPLAY=
for t in sway grim foot xclip xdotool dbus-launch; do command -v $t >/dev/null || { bad "$t is missing"; exit 1; }; done
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman sway -c "$HOME/sway" > "$HOME/sway.log" 2>&1 & SWAY=$!
i=0; while [ ! -s "$HOME/env" ] && [ $i -lt 60 ]; do sleep 0.1; i=$((i+1)); done; sleep 0.5
export DISPLAY=$(sed -n 's/^DISPLAY=//p' "$HOME/env") WAYLAND_DISPLAY=$(sed -n 's/^WAYLAND_DISPLAY=//p' "$HOME/env")
foot -W 40x10 sh -c 'echo Native Wayland window; sleep 60' 2>/dev/null & sleep 1.5
clip() { timeout 5 xclip -selection clipboard -t image/png -o > "$HOME/clip.png" 2>/dev/null; identify -format '%wx%h' "$HOME/clip.png" 2>/dev/null; }
"$BIN" 2> "$HOME/log" & APP=$!; sleep 1.5
"$BIN" "grab/fullscreen?then=copy"; sleep 2; S=$(clip); cp "$HOME/clip.png" "$OUT/wl-1.png" 2>/dev/null
[ "$S" = 1280x800 ] && ok "grim: the screen is captured" || bad "grim: $S $(cat "$HOME/log")"
C=$(convert "$OUT/wl-1.png" -unique-colors -format '%w' info: 2>/dev/null); [ "${C:-0}" -gt 3 ] && ok "native Wayland windows are in it ($C colours)" || bad "only $C colours"
"$BIN" "grab/area?then=copy"; sleep 2; grim "$OUT/wl-2.png"
xdotool mousemove 100 100; sleep 0.1; xdotool mousedown 1 mousemove 200 200 mousemove 400 300; sleep 0.1; xdotool mouseup 1; sleep 0.8
[ "$(clip)" = 300x200 ] && ok "the picker works through XWayland" || bad "area: $(clip)"
"$BIN" quit; sleep 0.5
# In a Flatpak a session started from a console doesn't say Wayland, and its socket is out of reach. The X server still tells.
D=$(FLATPAK_ID=a.b.c XDG_SESSION_TYPE=tty WAYLAND_DISPLAY= "$BIN" --diagnose)
echo "$D" | grep -q 'Wayland with XWayland' && ok "a Flatpak in a session started from a console is told it's Wayland" || bad "diagnose: $D"
# Again without grim, against a portal that answers the way GNOME's and KDE's do.
mkdir "$HOME/bin"; for t in fc-match; do ln -s "$(command -v $t)" "$HOME/bin/$t"; done
cp "$OUT/wl-1.png" "$HOME/portal shot.png"
eval "$(dbus-launch --sh-syntax)"
cat > "$HOME/portal.py" <<'P'
import sys, dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); bus = dbus.SessionBus()
name = dbus.service.BusName('org.freedesktop.portal.Desktop', bus)
class P(dbus.service.Object):
    @dbus.service.method('org.freedesktop.portal.Screenshot', in_signature='sa{sv}', out_signature='o', sender_keyword='who')
    def Screenshot(self, parent, options, who=None):
        path = '/org/freedesktop/portal/desktop/request/' + who[1:].replace('.', '_') + '/' + options['handle_token']
        def answer():
            m = dbus.lowlevel.SignalMessage(path, 'org.freedesktop.portal.Request', 'Response')
            m.append(dbus.UInt32(0), dbus.Dictionary({'uri': sys.argv[1]}, signature='sv'), signature='ua{sv}'); bus.send_message(m)
        GLib.timeout_add(200, answer); return dbus.ObjectPath(path)
P(bus, '/org/freedesktop/portal/desktop'); GLib.MainLoop().run()
P
python3 "$HOME/portal.py" "file://$HOME/portal%20shot.png" 2> "$HOME/portal.log" & PORTAL=$!; sleep 0.8
PATH="$HOME/bin" "$BIN" 2> "$HOME/log" & sleep 1.2
"$BIN" "grab/fullscreen?then=copy"; sleep 1.5
[ "$(clip)" = 1280x800 ] && ok "portal: the screen is captured" || bad "portal: $(clip) $(cat "$HOME/log" "$HOME/portal.log")"
[ -e "$HOME/portal shot.png" ] && bad "the portal's file is left behind" || ok "and its temporary file is removed"
kill $PORTAL; "$BIN" "grab/fullscreen?then=copy"; sleep 1; "$BIN" quit; sleep 0.5; [ -z "$(pgrep -f "^$BIN 2")" ] && ok "a missing portal doesn't hang it" || bad "hang"
kill $SWAY $DBUS_SESSION_BUS_PID
exit $FAILS
