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

# A list as gsettings prints it, one entry a line and just as it was written, and back again.
entries() { printf '%s\n' "$1" | sed "s/^@as //; s/^\[//; s/\]\$//; s/\(['\"]\), \(['\"]\)/\1\n\2/g"; }
list() { printf '[%s]\n' "$(printf '%s\n' "$@" | grep . | sed ':a; N; $!ba; s/\n/, /g')"; }
keys=$(gsettings get $media custom-keybindings)
paths=$(entries "$keys")

# There are two shortcuts, and each takes the place of one of GNOME's.
at() { echo "$media.custom-keybinding:$base/bloodshot-$1/"; }
has() { printf '%s\n' "$paths" | grep -Fxq "'$base/bloodshot-$1/'"; }
theirs() { if [ "$1" = area ]; then echo show-screenshot-ui; else echo screenshot; fi; }
# gsettings can report success although nothing was stored, so every value is read back.
put() {
  gsettings set "$1" "$2" "$3"
  now=$(gsettings get "$1" "$2")
  case $now in
    \'* | \"*) now=${now#?}; now=${now%?} ;;
    *) now=${now#@as } ;;
  esac
  [ "$now" = "$3" ] || { echo "GNOME didn't store $2." >&2; return 1; }
}

if [ "${1:-}" = --remove ]; then
  [ -d "$saved" ] || has area || has screen || exit 0
  # A shortcut that has come to run another program is the user's, and so is its key.
  mine= key_too=
  for n in area screen; do
    if has $n; then
      now=$(gsettings get "$(at $n)" command); key=$(gsettings get "$(at $n)" binding)
      case $now in "''" | "'$HOME/.local/bin/bloodshot "*) continue ;; esac
      if printf '%s\n' "$now" | grep -Eq "^'([^ ']*/)?bloodshot[ ']"; then continue; fi
      mine="$mine $n "
      case $key in "'Print'" | "'<Shift>Print'") key_too="$key_too $n " ;; esac
    fi
  done
  mkdir -p "$saved"
  # Shortcuts from 0.1.0 have no backup, so theirs is GNOME's default. The files say there's work
  # left, should this be interrupted.
  for n in area screen; do if has $n && [ ! -f "$saved/$(theirs $n)" ]; then : > "$saved/$(theirs $n)"; fi; done
  stuck() { echo "GNOME didn't take its screenshot shortcuts back. Their backup is still in $saved." >&2; exit 1; }
  left=$paths
  for n in area screen; do case $mine in *" $n "*) ;; *) left=$(printf '%s\n' "$left" | grep -Fxv "'$base/bloodshot-$n/'" || true) ;; esac; done
  if [ "$left" != "$paths" ]; then put $media custom-keybindings "$(list "$left")" || stuck; fi
  for n in area screen; do
    case $mine in *" $n "*) ;; *) gsettings reset-recursively "$(at $n)" ;; esac
    key=$(theirs $n)
    case $key_too in *" $n "*) echo "You've given $n's shortcut a command of its own, so it stays. GNOME's is kept in $saved/$key."; continue ;; esac
    # A new binding set after installation belongs to the user, and so does one that has no backup.
    [ -f "$saved/$key" ] || continue
    now=$(gsettings get $shell "$key")
    if [ "$now" = '@as []' ]; then
      if [ -s "$saved/$key" ]; then
        want=$(cat "$saved/$key"); gsettings set $shell "$key" "$want"
      else
        want=$(GSETTINGS_BACKEND=memory gsettings get $shell "$key"); gsettings reset $shell "$key"
      fi
      now=$(gsettings get $shell "$key")
      [ "$now" = "$want" ] || stuck
    fi
    rm -f "$saved/$key"
  done
  rmdir "$saved" 2>/dev/null || true
  [ -n "$key_too" ] || echo "Print and Shift+Print belong to GNOME again."
  exit 0
fi

add() {
  if has "$1"; then
    # Yours to change, unless it's still for an installation of ours that has gone.
    now=$(gsettings get "$(at "$1")" command)
    for old in "$HOME/.local/bin/bloodshot" /usr/bin/bloodshot; do
      if [ "$now" = "'$old $3'" ] && [ ! -e "$old" ]; then put "$(at "$1")" command "$bin $3"; fi
    done
    return 0
  fi
  put "$(at "$1")" name "$2"; put "$(at "$1")" command "$bin $3"; put "$(at "$1")" binding "$4"
}
# Remember what GNOME has before it goes. An empty file means its default. If there's nothing to
# remember, but a backup, that's from a setup that didn't get further. On upgrades from versions
# without backups, the original values are gone.
new=
for n in area screen; do has $n || new="$new $n"; done
if [ -n "$new" ]; then
  # With only half of this done, Print would do nothing.
  trap 'code=$?; trap - EXIT; if [ $code != 0 ]; then "$0" --remove || true; fi; exit $code' EXIT
  mkdir -p "$saved"
  for n in $new; do
    key=$(theirs $n); value=$(gsettings get $shell "$key"); default=$(GSETTINGS_BACKEND=memory gsettings get $shell "$key")
    if [ "$value" = '@as []' ] && [ -f "$saved/$key" ]; then continue; fi
    if [ "$value" = "$default" ]; then value=; fi
    printf '%s' "$value" > "$saved/$key"
  done
  for n in $new; do put $shell "$(theirs $n)" "[]"; done
fi
add area "Bloodshot: capture area" area Print
add screen "Bloodshot: capture screen" fullscreen "<Shift>Print"
left=$paths
for n in $new; do left=$(list "$left" "'$base/bloodshot-$n/'"); left=$(entries "$left"); done
if [ "$left" != "$paths" ]; then put $media custom-keybindings "$(list "$left")"; fi
echo "Print captures an area and Shift+Print the screen. Undo with: $0 --remove"
