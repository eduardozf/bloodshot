#!/bin/sh
# What a package can't do for you, since these are your own settings.
#   bloodshot-setup              GNOME's Print key
#   bloodshot-setup --autostart  also start Bloodshot when you log in
#   bloodshot-setup --extension  also switch on the optional GNOME extension, see the README
#   bloodshot-setup --remove-extension  switch off only that extension
#   bloodshot-setup --remove     undo all of it, before you remove the package
set -eu
cd "$(dirname "$(readlink -f "$0")")"
config=${XDG_CONFIG_HOME:-$HOME/.config}
auto=$config/autostart/bloodshot.desktop
mark='# Made by bloodshot-setup, which only removes it as long as it is unchanged:'
sum() { sha256sum | cut -d' ' -f1; }
# Whether the autostart entry is still as it was made here.
made() { [ -f "$auto" ] && [ "$(head -n 1 "$auto")" = "$mark $(tail -n +2 "$auto" | sum)" ]; }
ext=bloodshot@bloodshot; shell=org.gnome.shell
case $* in
  "" | --autostart | --extension | "--autostart --extension" | "--extension --autostart" | --remove | --remove-extension) ;;
  *) sed -n '2,7s/^# //p' setup.sh >&2; exit 2 ;;
esac
autostart="" wanted=""
for option; do case $option in --autostart) autostart=1 ;; --extension) wanted=1 ;; esac; done

# Both use the same shortcuts and the same extension, so one would take them from the other.
if [ -e "$HOME/.local/bin/bloodshot" ] || [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$ext" ]; then
  echo "Bloodshot is also installed in ~/.local, with settings of its own. Nothing was changed." >&2
  echo "Take that one out first: run ./install.sh --remove where you installed it from." >&2
  exit 1
fi

# A failure to read stops here, as writing back what wasn't read would lose it.
gnome=
if command -v gsettings >/dev/null; then
  schemas=$(gsettings list-schemas)
  if printf '%s\n' "$schemas" | grep -qx $shell; then gnome=1; enabled=$(gsettings get $shell enabled-extensions); disabled=$(gsettings get $shell disabled-extensions); off=$(gsettings get $shell disable-user-extensions); fi
elif [ -d "$config/bloodshot/gnome-shortcuts" ] || command -v gnome-shell >/dev/null; then
  echo "GNOME's settings need gsettings, which is in libglib2.0-bin on Debian and Ubuntu. Nothing was changed." >&2
  exit 1
fi
# A list as gsettings prints it, one entry a line, and back again.
entries() { printf '%s\n' "$1" | sed "s/^@as //; s/^\[//; s/\]\$//; s/\(['\"]\), \(['\"]\)/\1\n\2/g"; }
list() { printf '[%s]\n' "$(printf '%s\n' "$@" | grep . | sed ':a; N; $!ba; s/\n/, /g')"; }
# Stores one of GNOME's lists of extensions: what was on it, in order, without ours, and then the one given.
store() {
  key=$1 was=$2; shift 2
  new=$(list "$(entries "$was" | grep -vFx "'$ext'")" "$@")
  gsettings set $shell "$key" "$new"
  # It can report success although nothing was stored.
  now=$(gsettings get $shell "$key")
  [ "${now#@as }" = "$new" ] || { echo "GNOME didn't take the change to its extensions." >&2; exit 1; }
}

switch_off() { case $enabled in *"'$ext'"*) store enabled-extensions "$enabled" ;; esac; }

if [ "${1:-}" = --remove-extension ]; then
  [ -z "$gnome" ] || switch_off
  echo "The GNOME extension is off. Bloodshot works without it. Its files belong to the package, and do nothing by themselves."
  exit 0
fi

if [ "${1:-}" = --remove ]; then
  if [ -n "$gnome" ]; then
    ./shortcuts.sh --remove
    switch_off
  fi
  if made; then rm "$auto"
  elif [ -e "$auto" ]; then echo "$auto is your own, or you've changed it, so it stays."; fi
  exit 0
fi

if [ -n "$gnome" ]; then
  BIN=/usr/bin/bloodshot UNDO=bloodshot-setup ./shortcuts.sh
  if [ -n "$wanted" ]; then
    # The extension only loads on the versions it knows.
    version=$(gnome-shell --version 2>/dev/null | sed 's/[^0-9]*\([0-9]*\).*/\1/')
    if [ -n "$version" ] && grep -q "\"shell-version\".*\"$version\"" "../gnome-shell/extensions/$ext/metadata.json"; then
      case $disabled in *"'$ext'"*) store disabled-extensions "$disabled" ;; esac
      store enabled-extensions "$enabled" "'$ext'"
      if [ "$off" = true ]; then echo "GNOME has all extensions switched off, and so this one won't run. The switch is in the Extensions app."
      else echo "If you installed Bloodshot after logging in, log out and in once: GNOME only then picks up its extension."; fi
      wanted=""
    fi
  fi
else echo "Add a shortcut that runs \"bloodshot area\" in your desktop's keyboard settings."; fi
[ -z "$wanted" ] || echo "Bloodshot's GNOME extension can't run on this desktop, so it isn't switched on. Everything else works without it."

if [ -n "$autostart" ]; then
  if [ -e "$auto" ] && ! made; then echo "$auto is your own, or you've changed it, so it stays."
  else
    entry=$(sed 's/ %u$//' ../applications/bloodshot.desktop)
    mkdir -p "$(dirname "$auto")"; printf '%s\n' "$mark $(printf '%s\n' "$entry" | sum)" "$entry" > "$auto"
  fi
fi
