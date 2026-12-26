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
custom= taken=
for n in area screen; do
  if has $n; then
    now=$(gsettings get "$(at $n)" command); key=$(gsettings get "$(at $n)" binding)
    if ! ours "$now"; then custom="$custom $n "; taken="$taken$key
"; fi
  fi
done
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
  rm -f "$saved/$key"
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
# Only takes back what this run did. With half of it done, Print would do nothing.
undo() {
  echo "The shortcuts couldn't be set up, so what was changed is changed back." >&2
  now=$(gsettings get $media custom-keybindings); left=$(entries "$now")
  for n in $new; do left=$(without "$left" $n); done
  put $media custom-keybindings "$(list "$left")" || true
  for n in $new; do
    gsettings reset-recursively "$(at $n)" || true
    key=$(theirs $n); eval "was=\$was_$n"
    case $was in
      kept) ;;
      default) gsettings reset $shell "$key" && rm -f "$saved/$key" ;;
      *) put $shell "$key" "$was" && rm -f "$saved/$key" ;;
    esac || echo "GNOME didn't take $key back. Its backup is in $saved." >&2
  done
  rmdir "$saved" 2>/dev/null || [ ! -d "$saved" ] || echo "GNOME's earlier shortcuts are still in $saved. To give them back: ${UNDO:-$0} --remove" >&2
}
# Remember what GNOME has before it goes. An empty file means its default. If there's nothing to
# remember, but a backup, that's from a setup that didn't get further. On upgrades from versions
# without backups, the original values are gone.
new= was_area=kept was_screen=kept
for n in area screen; do has $n || new="$new $n"; done
if [ -n "$new" ]; then
  trap 'code=$?; trap - EXIT; [ $code = 0 ] || undo; exit $code' EXIT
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
add area "Bloodshot: capture area" area Print
add screen "Bloodshot: capture screen" fullscreen "<Shift>Print"
if [ -n "$new" ]; then
  left=$paths
  for n in $new; do left=$(printf '%s\n' "$left" "'$base/bloodshot-$n/'"); done
  put $media custom-keybindings "$(list "$left")"
fi
for n in area screen; do
  key=$(gsettings get "$(at $n)" binding); key=$(printf '%s\n' "$key" | tr -d "'<" | tr '>' +)
  if is_custom $n; then echo "${key:-A shortcut without a key} runs a command of yours, and stays that way."
  elif [ $n = area ]; then echo "${key:-A shortcut without a key} captures an area."
  else echo "${key:-A shortcut without a key} captures the screen."; fi
done
echo "Undo with: ${UNDO:-$0} --remove"
