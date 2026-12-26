#!/bin/sh
# Makes Bloodshot GNOME's screenshot program.
#   ./shortcuts.sh           Print captures an area, Shift+Print the screen
#   ./shortcuts.sh --remove  gives the keys back to GNOME
# Alt+Print stays GNOME's: Wayland only lets the desktop itself see other programs' windows.
set -eu
bin=${BIN:-$HOME/.local/bin/bloodshot}
shell=org.gnome.shell.keybindings
media=org.gnome.settings-daemon.plugins.media-keys
base=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings
saved=${XDG_CONFIG_HOME:-$HOME/.config}/bloodshot/gnome-shortcuts
command -v gsettings >/dev/null && gsettings writable $shell screenshot >/dev/null 2>&1 || { echo "This sets GNOME's keys. On another desktop, add shortcuts that run: $bin area" >&2; exit 1; }

# Our entries leave the list; anyone else's stay, in order.
keys=$(gsettings get $media custom-keybindings)
ours="^$base/bloodshot-(area|screen)/$"
paths=$(printf '%s\n' "$keys" | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n')
others=$(printf '%s\n' "$paths" | grep -Ev "$ours" | grep . || true)
registered() { printf '%s\n' "$paths" | grep -Eq "$ours"; }
list() { printf '%s\n' "$@" | grep . | sed "s/.*/'&'/" | paste -sd, - | sed 's/.*/[&]/'; }

if [ "${1:-}" = --remove ]; then
  [ -d "$saved" ] || registered || exit 0
  # Shortcuts from 0.1.0 have no backup. The folder says there's work left, should this be interrupted.
  mkdir -p "$saved"
  # gsettings can report success although nothing was stored, so every value is read back before
  # its backup goes.
  stuck() { echo "GNOME didn't take its screenshot shortcuts back. Their backup is still in $saved." >&2; exit 1; }
  if registered; then
    left=$(list $others); gsettings set $media custom-keybindings "${left:-[]}"
    now=$(gsettings get $media custom-keybindings)
    case $now in *"$base/bloodshot-area/"* | *"$base/bloodshot-screen/"*) stuck ;; esac
  fi
  for n in area screen; do gsettings reset-recursively "$media.custom-keybinding:$base/bloodshot-$n/"; done
  # A new binding set after installation belongs to the user.
  for key in show-screenshot-ui screenshot; do
    now=$(gsettings get $shell "$key")
    [ "$now" = '@as []' ] || continue
    if [ -s "$saved/$key" ]; then
      want=$(cat "$saved/$key"); gsettings set $shell "$key" "$want"
    else
      want=$(GSETTINGS_BACKEND=memory gsettings get $shell "$key"); gsettings reset $shell "$key"
    fi
    now=$(gsettings get $shell "$key")
    [ "$now" = "$want" ] || stuck
  done
  rm -f "$saved/show-screenshot-ui" "$saved/screenshot"
  rmdir "$saved" 2>/dev/null || true
  echo "Print and Shift+Print belong to GNOME again."
  exit 0
fi

# Every value is read back here too. A failure on the way ends the script.
plain() { printf '%s\n' "$1" | tr -d "'\" " | sed 's/^@as//'; }
put() {
  gsettings set "$1" "$2" "$3"
  now=$(gsettings get "$1" "$2")
  [ "$(plain "$now")" = "$(plain "$3")" ] || { echo "GNOME didn't store $2." >&2; return 1; }
}
add() {
  at="$media.custom-keybinding:$base/bloodshot-$1/"
  if printf '%s\n' "$paths" | grep -Fxq "$base/bloodshot-$1/"; then
    # Yours to change, unless the program it runs has gone.
    now=$(gsettings get "$at" command); now=$(printf '%s\n' "$now" | tr -d "'\"")
    if ! command -v "${now%% *}" >/dev/null; then put "$at" command "$bin $3"; fi
    return 0
  fi
  put "$at" name "$2"; put "$at" command "$bin $3"; put "$at" binding "$4"
}
# Remember each binding once. An empty file means to use GNOME's default.
# On upgrades from versions without backups, the original values are gone.
if ! registered; then
  # With only half of this done, Print would do nothing.
  trap 'code=$?; trap - EXIT; if [ $code != 0 ]; then "$0" --remove || true; fi; exit $code' EXIT
  mkdir -p "$saved"
  for key in show-screenshot-ui screenshot; do
    [ ! -f "$saved/$key" ] || continue
    value=$(gsettings get $shell "$key")
    if [ "$value" = "$(GSETTINGS_BACKEND=memory gsettings get $shell "$key")" ]; then value=; fi
    printf '%s' "$value" > "$saved/$key"
    put $shell "$key" "[]"
  done
fi
add area "Bloodshot: capture area" area Print
add screen "Bloodshot: capture screen" fullscreen "<Shift>Print"
put $media custom-keybindings "$(list $others $base/bloodshot-area/ $base/bloodshot-screen/)"
echo "Print captures an area and Shift+Print the screen. Undo with: $0 --remove"
