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

# Whether a command, as gsettings prints it, runs Bloodshot. One that doesn't is the user's own.
ours() {
  [ "$1" != "''" ] || return 0
  word=${1#?}; word=${word%?}
  case $word in
    "$HOME/.local/bin/bloodshot "*) return 0 ;;
    \"*) word=${word#?}; word=${word%%\"*} ;;
    \'*) word=${word#?}; word=${word%%\'*} ;;
    *) word=${word%% *} ;;
  esac
  [ "${word##*/}" = bloodshot ]
}
# The keys that have a shortcut, as gsettings prints them, one a line, and those that run something else.
custom= used= taken=
while IFS= read -r path; do
  path=${path#?}; path=${path%?}
  case $path in /*/) ;; *) continue ;; esac
  key=$(gsettings get "$media.custom-keybinding:$path" binding)
  [ "$key" != "''" ] || key=
  used="$used$key
"
  for n in area screen; do
    if [ "$path" = "$base/bloodshot-$n/" ]; then
      now=$(gsettings get "$(at $n)" command)
      if ours "$now"; then continue 2; fi
      custom="$custom $n "
    fi
  done
  taken="$taken$key
"
done <<E
$paths
E
is_custom() { case $custom in *" $1 "*) return 0 ;; esac; return 1; }
without() { printf '%s\n' "$1" | grep -Fxv "'$base/bloodshot-$2/'" || true; }

# Gives GNOME one of its bindings back, from the backup.
give_back() {
  key=$(theirs "$1")
  # A new binding set after installation belongs to the user, and so does one that has no backup.
  [ -f "$saved/$key" ] || return 0
  now=$(gsettings get $shell "$key")
  if [ "$now" = '@as []' ]; then
    want=$(cat "$saved/$key"); [ -n "$want" ] || want=$(GSETTINGS_BACKEND=memory gsettings get $shell "$key")
    # Two programs on one key would get in each other's way.
    for k in $(printf '%s' "$taken" | tr -d ' '); do
      if printf '%s\n' "$want" | grep -Fiq "$k"; then echo "A shortcut of yours is on $k, so GNOME's own stays off. It's kept in $saved/$key."; return 0; fi
    done
    if [ -s "$saved/$key" ]; then gsettings set $shell "$key" "$want"; else gsettings reset $shell "$key"; fi
    now=$(gsettings get $shell "$key")
    [ "$now" = "$want" ] || { echo "GNOME didn't take its screenshot shortcuts back. Their backup is still in $saved." >&2; exit 1; }
  fi
  rm -f "${saved:?}/${key:?}"
}

if [ "${1:-}" = --remove ]; then
  [ -d "$saved" ] || has area || has screen || exit 0
  mkdir -p "$saved"
  # Shortcuts from 0.1.0 have no backup, so theirs is GNOME's default. The files say there's work
  # left, should this be interrupted.
  left=$paths
  for n in area screen; do
    if has $n && ! is_custom $n; then
      [ -f "$saved/$(theirs $n)" ] || : > "$saved/$(theirs $n)"
      left=$(without "$left" $n)
    fi
  done
  if [ "$left" != "$paths" ]; then put $media custom-keybindings "$(list "$left")" || { echo "The backup of GNOME's is still in $saved." >&2; exit 1; }; fi
  for n in area screen; do
    if is_custom $n; then echo "The shortcut for $n runs a command of yours, so it stays."
    else gsettings reset-recursively "$(at $n)"; fi
    give_back $n
  done
  rmdir "$saved" 2>/dev/null || true
  [ -d "$saved" ] || echo "GNOME has its screenshot shortcuts back."
  exit 0
fi

key_of() { if [ "$1" = area ]; then echo Print; else echo "<Shift>Print"; fi; }
does() { if [ "$1" = area ]; then echo area; else echo fullscreen; fi; }
# Whether a key we would take has a shortcut already.
busy() { printf '%s' "$used" | tr -d ' ' | grep -Fixq "'$(key_of "$1")'"; }
add() {
  want="$bin $(does "$1")"
  if has "$1"; then
    # Yours to change, unless it's still for an installation of ours that has gone.
    now=$(gsettings get "$(at "$1")" command)
    for old in "$HOME/.local/bin/bloodshot" /usr/bin/bloodshot; do
      if [ "$now" = "'$old $(does "$1")'" ] && [ ! -e "$old" ] && [ "$old" != "$bin" ]; then
        moved="$moved $1"; from=$old; put "$(at "$1")" command "$want"
      fi
    done
    return 0
  fi
  put "$(at "$1")" name "$2"; put "$(at "$1")" command "$want"; put "$(at "$1")" binding "$(key_of "$1")"
}
# Only takes back what this run did. With half of it done, Print would do nothing.
undo() {
  echo "The shortcuts couldn't be set up, so what was changed is changed back." >&2
  for n in $moved; do put "$(at $n)" command "$from $(does $n)" || true; done
  [ -n "$new" ] || return 0
  now=$(gsettings get $media custom-keybindings) || {
    echo "GNOME's shortcuts can't be read, so its own for screenshots may still be off. Their backup is in $saved. To give them back: ${UNDO:-$0} --remove" >&2
    return 0
  }
  left=$(entries "$now")
  for n in $new; do left=$(without "$left" $n); done
  put $media custom-keybindings "$(list "$left")" || true
  for n in $new; do
    gsettings reset-recursively "$(at $n)" || true
    key=$(theirs $n); eval "was=\$was_$n"
    case $was in
      kept) ;;
      default)
        gsettings reset $shell "$key"; default=$(GSETTINGS_BACKEND=memory gsettings get $shell "$key") &&
        now=$(gsettings get $shell "$key") && [ "$now" = "$default" ] && rm -f "${saved:?}/${key:?}" ;;
      *) put $shell "$key" "$was" && rm -f "${saved:?}/${key:?}" ;;
    esac || echo "GNOME didn't take $key back. Its backup is in $saved." >&2
  done
  rmdir "$saved" 2>/dev/null || [ ! -d "$saved" ] || echo "GNOME's earlier shortcuts are still in $saved. To give them back: ${UNDO:-$0} --remove" >&2
}
# Remember what GNOME has before it goes. An empty file means its default. If there's nothing to
# remember, but a backup, that's from a setup that didn't get further. On upgrades from versions
# without backups, the original values are gone.
new= moved= from= was_area=kept was_screen=kept
for n in area screen; do has $n || busy $n || new="$new $n"; done
trap 'code=$?; trap - EXIT; [ $code = 0 ] || undo; exit $code' EXIT
if [ -n "$new" ]; then
  mkdir -p "$saved"
  for n in $new; do
    key=$(theirs $n); value=$(gsettings get $shell "$key"); default=$(GSETTINGS_BACKEND=memory gsettings get $shell "$key")
    if [ "$value" = '@as []' ] && [ -f "$saved/$key" ]; then continue; fi
    if [ "$value" = "$default" ]; then value=; fi
    printf '%s' "$value" > "$saved/$key"; value=${value#@as }
    if [ $n = area ]; then was_area=${value:-default}; else was_screen=${value:-default}; fi
  done
  for n in $new; do put $shell "$(theirs $n)" "[]"; done
fi
for n in area screen; do
  if has $n || ! busy $n; then add $n "Bloodshot: capture $n"; fi
done
if [ -n "$new" ]; then
  left=$paths
  for n in $new; do left=$(printf '%s\n' "$left" "'$base/bloodshot-$n/'"); done
  put $media custom-keybindings "$(list "$left")"
fi
for n in area screen; do
  if ! has $n && busy $n; then
    echo "$(key_of $n | tr -d '<' | tr '>' +) is on another shortcut of yours, and stays there. To have a key for this too, add a shortcut that runs: $bin $(does $n)"
    continue
  fi
  key=$(gsettings get "$(at $n)" binding); key=$(printf '%s\n' "$key" | tr -d "'<" | tr '>' +); key=${key:-A shortcut without a key}
  now=$(gsettings get "$(at $n)" command); now=${now#?}; now=${now%?}
  if [ "$now" != "$bin $(does $n)" ]; then echo "$key still runs ${now:-nothing}"
  elif [ $n = area ]; then echo "$key captures an area."
  else echo "$key captures the screen."; fi
done
echo "Undo with: ${UNDO:-$0} --remove"
