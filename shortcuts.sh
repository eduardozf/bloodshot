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
command -v gsettings >/dev/null && gsettings writable $shell screenshot >/dev/null 2>&1 || { echo "This sets GNOME's keys. On another desktop, add shortcuts that run: $bin area" >&2; exit 1; }

# Our entries leave the list; anyone else's stay, in order.
others=$(gsettings get $media custom-keybindings | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n' | grep -v "^$base/bloodshot-" | grep . || true)
list() { printf '%s\n' "$@" | grep . | sed "s/.*/'&'/" | paste -sd, - | sed 's/.*/[&]/'; }

if [ "${1:-}" = --remove ]; then
  left=$(list $others); gsettings set $media custom-keybindings "${left:-[]}"
  for n in area screen; do gsettings reset-recursively "$media.custom-keybinding:$base/bloodshot-$n/"; done
  gsettings reset $shell show-screenshot-ui
  gsettings reset $shell screenshot
  echo "Print and Shift+Print belong to GNOME again."
  exit 0
fi

add() {
  at="$media.custom-keybinding:$base/bloodshot-$1/"
  gsettings set "$at" name "$2"; gsettings set "$at" command "$bin $3"; gsettings set "$at" binding "$4"
}
gsettings set $shell show-screenshot-ui "[]"
gsettings set $shell screenshot "[]"
add area "Bloodshot: capture area" area Print
add screen "Bloodshot: capture screen" fullscreen "<Shift>Print"
gsettings set $media custom-keybindings "$(list $others $base/bloodshot-area/ $base/bloodshot-screen/)"
echo "Print captures an area and Shift+Print the screen. Undo with: $0 --remove"
