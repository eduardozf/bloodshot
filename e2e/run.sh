#!/bin/sh
# Runs the end-to-end checks side by side, each on its own virtual display. Needs Xvfb, xauth, openbox,
# xdotool, setxkbmap, xclip, ImageMagick, xterm, DejaVu Sans, tesseract, zbar-tools, qrencode, picom, stalonetray, sway,
# grim, foot, less, python3-xlib, python3-dbus, python3-gi
# and gnome-keyring. Usage: BIN=/path/to/bloodshot e2e/run.sh
here=$(cd "$(dirname "$0")" && pwd); logs=$(mktemp -d); export BIN="${BIN:-$here/../build/bloodshot}" OUT="${OUT:-/tmp/bs-out}"
parts=${*:-capture read share keyring editor export windows update drag wayland watch keys fuzz text}
for p in $parts; do (timeout 85 sh "$here/$p.sh" > "$logs/$p" 2>&1; echo $? > "$logs/$p.code") & done; wait
code=0
for p in $parts; do echo "== $p"; grep -E '^(ok|FAIL)' "$logs/$p"; [ "$(cat "$logs/$p.code")" = 0 ] || { code=1; echo "   $p did not pass"; grep -v "^ok" "$logs/$p" | tail -20; }; done
rm -rf "$logs"; exit $code
