#!/bin/sh
# What a package can't do for you, since these are your own settings.
#   bloodshot-setup              GNOME's Print key and the extension that freezes the screen
#   bloodshot-setup --autostart  also start Bloodshot when you log in
#   bloodshot-setup --remove     undo all of it, before you remove the package
set -eu
cd "$(dirname "$(readlink -f "$0")")"
auto=${XDG_CONFIG_HOME:-$HOME/.config}/autostart/bloodshot.desktop
ext=bloodshot@bloodshot; shell=org.gnome.shell
gnome() { gsettings list-schemas 2>/dev/null | grep -qx $shell; }
# GNOME's list of extensions that are switched on, without ours. Anyone else's stay, in order.
others() { gsettings get $shell enabled-extensions | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n' | grep -vx "$ext" | grep . || true; }
switch() {
  new=$({ others; printf '%s\n' "$@"; } | grep . | sed "s/.*/'&'/" | paste -sd, -)
  gsettings set $shell enabled-extensions "[$new]"
}

case ${1:-} in
  --remove)
    if gnome; then ./shortcuts.sh --remove; switch
    elif [ -d "${XDG_CONFIG_HOME:-$HOME/.config}/bloodshot/gnome-shortcuts" ]; then echo "Without a working gsettings, the Print key can't be given back to GNOME." >&2; exit 1; fi
    rm -f "$auto"; exit 0 ;;
  --autostart)
    mkdir -p "$(dirname "$auto")"
    sed 's/ %u$//' ../applications/bloodshot.desktop > "$auto" ;;
  "") ;;
  *) sed -n '2,5s/^# //p' setup.sh >&2; exit 2 ;;
esac
if gnome; then
  BIN=/usr/bin/bloodshot ./shortcuts.sh >/dev/null
  echo "Print captures an area and Shift+Print the screen. Undo with: bloodshot-setup --remove"
  # The extension only loads on the versions it knows.
  version=$(gnome-shell --version 2>/dev/null | sed 's/[^0-9]*\([0-9]*\).*/\1/')
  if [ -n "$version" ] && grep -q "\"shell-version\".*\"$version\"" "../gnome-shell/extensions/$ext/metadata.json"; then
    switch "$ext"
    echo "Log out and in once: GNOME only then picks up the extension that freezes the screen for a capture."
  fi
else echo "Add a shortcut that runs \"bloodshot area\" in your desktop's keyboard settings."; fi
