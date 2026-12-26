#!/bin/sh
# Starts a throwaway X desktop for the end-to-end checks. Usage: N=20; . e2e/desktop.sh
N=${N:-9}
export DISPLAY=:$N HOME=/tmp/bs-home-$N XDG_CONFIG_HOME= XDG_CACHE_HOME= WAYLAND_DISPLAY=
# No session bus, so that nothing here can reach the real desktop's keyring or portal.
export DBUS_SESSION_BUS_ADDRESS=${OWN_BUS-unix:path=/nonexistent}
rm -rf "/tmp/bs-home-$N"; mkdir -p "$HOME"; export BLOODSHOT_FONT="${BLOODSHOT_FONT-$PWD/assets/fonts/Inter-Medium.ttf}"
if ! xdpyinfo >/dev/null 2>&1; then
  Xvfb ":$N" -screen 0 1280x800x24 -noreset >/dev/null 2>&1 &
  i=0; while ! xdpyinfo >/dev/null 2>&1 && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done
  openbox >/dev/null 2>&1 &
  # One desktop, or the wheel over the background would switch to an empty one. Openbox can lose a
  # window that opens while it's starting, so nothing goes on until it has done this.
  i=0; until [ "$(xdotool set_num_desktops 1 get_num_desktops 2>/dev/null)" = 1 ] || [ $i = 100 ]; do sleep 0.1; i=$((i+1)); done
fi
BIN=${BIN:-/tmp/bloodshot}
OUT=${OUT:-/tmp/bs-out}; mkdir -p "$OUT"
FAILS=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; FAILS=$((FAILS+1)); }
check() { name=$1; shift; if "$@" >/dev/null 2>&1; then ok "$name"; else bad "$name"; fi; }
wait_for() {
  for _ in $(seq 1 60); do
    if "$@"; then return 0; fi
    sleep 0.1
  done
  return 1
}
# Waits for a window with this title.
window() { i=0; while [ $i -lt 50 ]; do w=$(xdotool search --onlyvisible --name "^$1\$" 2>/dev/null | head -1); [ -n "$w" ] && { echo "$w"; return 0; }; sleep 0.1; i=$((i+1)); done; return 1; }
gone() { i=0; while [ $i -lt 50 ]; do [ -z "$(xdotool search --onlyvisible --name "^$1\$" 2>/dev/null)" ] && return 0; sleep 0.1; i=$((i+1)); done; return 1; }
drag() { xdotool mousemove $1 $2; sleep 0.05; xdotool mousedown 1; xdotool mousemove $(( ($1+$3)/2 )) $(( ($2+$4)/2 )); xdotool mousemove $3 $4; sleep 0.05; xdotool mouseup 1; sleep 0.1; }
click() { xdotool mousemove $1 $2; sleep 0.05; xdotool click ${3:-1}; sleep 0.1; }
snap() { import -window root "$OUT/$1.png"; }
size_of() { identify -format '%wx%h' "$1" 2>/dev/null; }
# Count differing pixels. ImageMagick's default correlation fails on solid colours.
same_picture() { compare -metric AE "$1" "$2" null: 2>/dev/null; }
# Sets X Y WIDTH HEIGHT to a window's own area, without the frame around it.
place() { eval "$(xwininfo -id "$1" | sed -n 's/.*Absolute upper-left X: */X=/p; s/.*Absolute upper-left Y: */Y=/p; s/^ *Width: /WIDTH=/p; s/^ *Height: /HEIGHT=/p')"; }
