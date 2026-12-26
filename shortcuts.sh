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
ours="^'$base/bloodshot-(area|screen)/'$"
# A list as gsettings prints it, one entry a line and just as it was written, and back again.
entries() { printf '%s\n' "$1" | sed "s/^@as //; s/^\[//; s/\]\$//; s/\(['\"]\), \(['\"]\)/\1\n\2/g"; }
list() { printf '[%s]\n' "$(printf '%s\n' "$@" | grep . | sed ':a; N; $!ba; s/\n/, /g')"; }
paths=$(entries "$keys")
others=$(printf '%s\n' "$paths" | grep -Ev "$ours" || true)
registered() { printf '%s\n' "$paths" | grep -Eq "$ours"; }

if [ "${1:-}" = --remove ]; then
  [ -d "$saved" ] || registered || exit 0
  mkdir -p "$saved"
  # Shortcuts from 0.1.0 have no backup, so theirs is GNOME's default. The files say there's work
  # left, should this be interrupted.
  for key in show-screenshot-ui screenshot; do if registered && [ ! -f "$saved/$key" ]; then : > "$saved/$key"; fi; done
  # gsettings can report success although nothing was stored, so every value is read back before
  # its backup goes.
  stuck() { echo "GNOME didn't take its screenshot shortcuts back. Their backup is still in $saved." >&2; exit 1; }
  if registered; then
    gsettings set $media custom-keybindings "$(list "$others")"
    now=$(gsettings get $media custom-keybindings)
    case $now in *"$base/bloodshot-area/"* | *"$base/bloodshot-screen/"*) stuck ;; esac
  fi
  for n in area screen; do gsettings reset-recursively "$media.custom-keybinding:$base/bloodshot-$n/"; done
  # A new binding set after installation belongs to the user, and so does one that has no backup.
  for key in show-screenshot-ui screenshot; do
    [ -f "$saved/$key" ] || continue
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
put() {
  gsettings set "$1" "$2" "$3"
  now=$(gsettings get "$1" "$2")
  case $now in
    \'* | \"*) now=${now#?}; now=${now%?} ;;
    *) now=${now#@as } ;;
  esac
  [ "$now" = "$3" ] || { echo "GNOME didn't store $2." >&2; return 1; }
}
add() {
  at="$media.custom-keybinding:$base/bloodshot-$1/"
  if printf '%s\n' "$paths" | grep -Fxq "'$base/bloodshot-$1/'"; then
    # Yours to change, unless it's still for an installation of ours that has gone.
    now=$(gsettings get "$at" command)
    for old in "$HOME/.local/bin/bloodshot" /usr/bin/bloodshot; do
      if [ "$now" = "'$old $3'" ] && [ ! -e "$old" ]; then put "$at" command "$bin $3"; fi
    done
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
  done
  for key in show-screenshot-ui screenshot; do put $shell "$key" "[]"; done
fi
add area "Bloodshot: capture area" area Print
add screen "Bloodshot: capture screen" fullscreen "<Shift>Print"
put $media custom-keybindings "$(list "$others" "'$base/bloodshot-area/'" "'$base/bloodshot-screen/'")"
echo "Print captures an area and Shift+Print the screen. Undo with: $0 --remove"
