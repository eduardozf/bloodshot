#!/bin/sh
# What a package can't do for you, since these are your own settings.
#   bloodshot-setup              GNOME's Print key and the extension that freezes the screen
#   bloodshot-setup --autostart  also start Bloodshot when you log in
#   bloodshot-setup --remove     undo all of it, before you remove the package
set -eu
cd "$(dirname "$(readlink -f "$0")")"
config=${XDG_CONFIG_HOME:-$HOME/.config}
auto=$config/autostart/bloodshot.desktop
mark='# Made by bloodshot-setup, and removed by bloodshot-setup --remove.'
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
  if printf '%s\n' "$schemas" | grep -qx $shell; then gnome=1; enabled=$(gsettings get $shell enabled-extensions); fi
elif [ -d "$config/bloodshot/gnome-shortcuts" ] || command -v gnome-shell >/dev/null; then
  echo "GNOME's settings need gsettings, which is in libglib2.0-bin on Debian and Ubuntu. Nothing was changed." >&2
  exit 1
fi
# Puts the extensions that are switched on back in order, without ours, and then the one given.
switch() {
  new=$({ printf '%s\n' "$enabled" | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n' | grep -vx "$ext"; printf '%s\n' "$@"; } | grep . | sed "s/.*/'&'/" | paste -sd, - | sed 's/,/, /g')
  if [ -n "$new" ]; then new="[$new]"; else new='@as []'; fi
  gsettings set $shell enabled-extensions "$new"
  # It can report success although nothing was stored.
  [ "$(gsettings get $shell enabled-extensions)" = "$new" ] || { echo "GNOME didn't take the change to its extensions." >&2; exit 1; }
}

if [ "${1:-}" = --remove ]; then
  if [ -n "$gnome" ]; then
    ./shortcuts.sh --remove
    case $enabled in *"'$ext'"*) switch ;; esac
  fi
  if [ -f "$auto" ] && grep -Fqx "$mark" "$auto"; then rm "$auto"; fi
  exit 0
fi

if [ -n "$gnome" ]; then
  BIN=/usr/bin/bloodshot ./shortcuts.sh >/dev/null
  echo "Print captures an area and Shift+Print the screen. Undo with: bloodshot-setup --remove"
  # The extension only loads on the versions it knows.
  version=$(gnome-shell --version 2>/dev/null | sed 's/[^0-9]*\([0-9]*\).*/\1/')
  if [ -n "$version" ] && grep -q "\"shell-version\".*\"$version\"" "../gnome-shell/extensions/$ext/metadata.json"; then
    switch "$ext"
    echo "Log out and in once: GNOME only then picks up the extension that freezes the screen for a capture."
  fi
else echo "Add a shortcut that runs \"bloodshot area\" in your desktop's keyboard settings."; fi

if [ "${1:-}" = --autostart ]; then
  if [ -e "$auto" ] && ! grep -Fqx "$mark" "$auto"; then echo "You already have $auto, so that one stays."
  else mkdir -p "$(dirname "$auto")"; { echo "$mark"; sed 's/ %u$//' ../applications/bloodshot.desktop; } > "$auto"; fi
fi
