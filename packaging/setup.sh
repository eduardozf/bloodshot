#!/bin/sh
# What a package can't do for you, since these are your own settings.
#   bloodshot-setup              GNOME's Print key and the extension that freezes the screen
#   bloodshot-setup --autostart  also start Bloodshot when you log in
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
case ${1:-} in "" | --autostart | --remove) ;; *) sed -n '2,5s/^# //p' setup.sh >&2; exit 2 ;; esac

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
# Puts the extensions that are switched on back in order, without ours, and then the one given.
switch() {
  new=$(list "$(entries "$enabled" | grep -vFx "'$ext'")" "$@")
  gsettings set $shell enabled-extensions "$new"
  # It can report success although nothing was stored.
  now=$(gsettings get $shell enabled-extensions)
  [ "${now#@as }" = "$new" ] || { echo "GNOME didn't take the change to its extensions." >&2; exit 1; }
}

if [ "${1:-}" = --remove ]; then
  if [ -n "$gnome" ]; then
    ./shortcuts.sh --remove
    case $enabled in *"'$ext'"*) switch ;; esac
  fi
  if made; then rm "$auto"
  elif [ -e "$auto" ]; then echo "$auto is your own, or you've changed it, so it stays."; fi
  exit 0
fi

if [ -n "$gnome" ]; then
  BIN=/usr/bin/bloodshot ./shortcuts.sh >/dev/null
  echo "Print captures an area and Shift+Print the screen. Undo with: bloodshot-setup --remove"
  # The extension only loads on the versions it knows.
  version=$(gnome-shell --version 2>/dev/null | sed 's/[^0-9]*\([0-9]*\).*/\1/')
  if [ -n "$version" ] && grep -q "\"shell-version\".*\"$version\"" "../gnome-shell/extensions/$ext/metadata.json"; then
    case $disabled in
      *"'$ext'"*) echo "You've switched off the extension that freezes the screen for a capture. To switch it on: gnome-extensions enable $ext" ;;
      *)
        switch "'$ext'"
        if [ "$off" = true ]; then echo "GNOME has all extensions switched off, so the one that freezes the screen for a capture won't run. The switch is in the Extensions app."
        else echo "Log out and in once: GNOME only then picks up the extension that freezes the screen for a capture."; fi ;;
    esac
  fi
else echo "Add a shortcut that runs \"bloodshot area\" in your desktop's keyboard settings."; fi

if [ "${1:-}" = --autostart ]; then
  if [ -e "$auto" ] && ! made; then echo "$auto is your own, or you've changed it, so it stays."
  else
    entry=$(sed 's/ %u$//' ../applications/bloodshot.desktop)
    mkdir -p "$(dirname "$auto")"; printf '%s\n' "$mark $(printf '%s\n' "$entry" | sum)" "$entry" > "$auto"
  fi
fi
