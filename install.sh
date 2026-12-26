#!/bin/sh
# Installs Bloodshot for this user, and builds it first unless this is a release with bin/ in it.
#   ./install.sh               install into ~/.local
#   ./install.sh --autostart   also start it when you log in
#   ./install.sh --remove      take it all out again (settings and pictures stay)
#   ./install.sh --remove --force   even if GNOME's shortcuts can't be given back
set -eu
cd "$(dirname "$0")"
data=${XDG_DATA_HOME:-$HOME/.local/share}
config=${XDG_CONFIG_HOME:-$HOME/.config}
auto=$config/autostart/bloodshot.desktop
mime=$config/mimeapps.list
bin=$HOME/.local/bin/bloodshot
frame=$HOME/.local/bin/bloodshot-frame
entry=$data/applications/bloodshot.desktop
icon=$data/icons/hicolor/scalable/apps/bloodshot.svg
fonts=$data/bloodshot
ext=bloodshot@bloodshot
shell=org.gnome.shell

# A list of icons made before this one was there hides it, and programs then show a blank one.
icons() { [ ! -f "$data/icons/hicolor/icon-theme.cache" ] || gtk-update-icon-cache -f -t -q "$data/icons/hicolor" 2>/dev/null || true; }
# GNOME's list of extensions that are switched on, without ours. Anyone else's stay, in order.
others() { printf '%s\n' "$enabled" | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n' | grep -vx "$ext" | grep . || true; }
list() { printf '%s\n' "$@" | grep . | sed "s/.*/'&'/" | paste -sd, - | sed 's/.*/[&]/'; }

if [ "${1:-}" = --remove ]; then
  # The shortcuts go first, and any trouble with them stops here: with the program gone, the Print
  # key would do nothing. Only someone who has left GNOME, settings and all, can do without.
  saved=$config/bloodshot/gnome-shortcuts; media=org.gnome.settings-daemon.plugins.media-keys
  if schemas=$(gsettings list-schemas 2>/dev/null); then
    has() { printf '%s\n' "$schemas" | grep -qx "$1"; }
    if has $media && has $shell.keybindings; then
      keys=$(gsettings get $media custom-keybindings)
      if [ -d "$saved" ] || printf '%s' "$keys" | grep -q /bloodshot-; then ./shortcuts.sh --remove; fi
    elif [ -d "$saved" ]; then echo "GNOME isn't here any more. The backup of its screenshot shortcuts stays in $saved."; fi
    if has $shell; then
      enabled=$(gsettings get $shell enabled-extensions)
      case $enabled in *"'$ext'"*) left=$(list $(others)); gsettings set $shell enabled-extensions "${left:-[]}" ;; esac
    fi
  elif [ "${2:-}" != --force ] && { [ -d "$saved" ] || [ -d "$data/gnome-shell/extensions/$ext" ] || command -v gnome-shell >/dev/null; }; then
    echo "Without a working gsettings, the Print key can't be given back to GNOME. Nothing was removed." >&2
    echo "It's in libglib2.0-bin on Debian and Ubuntu. To remove Bloodshot all the same: $0 --remove --force" >&2
    exit 1
  fi
  rm -f "$bin" "$frame" "$entry" "$icon" "$auto" "$fonts/Inter-Medium.ttf" "$fonts/Inter-LICENSE.txt"
  # Older installers also set an explicit default. Leave any replacement alone.
  if [ -f "$mime" ] && grep -Eq '^x-scheme-handler/bloodshot=bloodshot\.desktop;?$' "$mime"; then
    sed -i --follow-symlinks '/^\[Default Applications\]/,/^\[/ { /^x-scheme-handler\/bloodshot=bloodshot\.desktop;\?$/d; }' "$mime"
  fi
  update-desktop-database "$(dirname "$entry")" 2>/dev/null || true
  rmdir "$fonts" 2>/dev/null || true
  icons
  if [ -d "$data/gnome-shell/extensions/$ext" ]; then
    rm -f "$data/gnome-shell/extensions/$ext/extension.js" "$data/gnome-shell/extensions/$ext/metadata.json"
    rmdir "$data/gnome-shell/extensions/$ext" 2>/dev/null || true
  fi
  echo "Removed. Your settings are still in ~/.config/bloodshot."
  exit 0
fi

if [ -x bin/bloodshot ]; then
  built=bin
  lost=$(ldd bin/bloodshot | sed -n 's/^[[:space:]]*\(.*\) => not found.*/\1/p')
  if [ -n "$lost" ]; then
    echo "These libraries are missing:" $lost >&2
    echo "On Debian or Ubuntu: sudo apt install libx11-6 libxrandr2 libxtst6 libdbus-1-3" >&2
    exit 1
  fi
else
  built=build
  command -v blood >/dev/null || { echo "Blood isn't installed. Get 0.0.22 from https://github.com/anomalyco/blood/releases" >&2; exit 1; }
  for lib in X11 Xrandr Xtst dbus-1; do
    if command -v ldconfig >/dev/null && ! ldconfig -p | grep -q "lib$lib\.so "; then
      echo "The development files for lib$lib are missing. On Debian or Ubuntu:" >&2
      echo "  sudo apt install libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev" >&2
      exit 1
    fi
  done
  mkdir -p build
  blood pkg fetch
  # Use the same loader requirements as the downloadable package.
  export BLOOD_NO_RELR=1
  blood build bloodshot.main --release -o build/bloodshot
  # Only makes areas quicker on GNOME; without it they come from the portal.
  sh frames/build.sh || { rm -f build/bloodshot-frame; echo "Going on without bloodshot-frame. Areas are captured a little slower on GNOME."; }
fi

mkdir -p "$fonts" "$(dirname "$bin")" "$(dirname "$entry")" "$(dirname "$icon")"
install -m 755 $built/bloodshot "$bin"
if [ -x $built/bloodshot-frame ]; then install -m 755 $built/bloodshot-frame "$frame"; else rm -f "$frame"; fi
install -m 644 assets/bloodshot.svg "$icon"
install -m 644 assets/fonts/Inter-Medium.ttf assets/fonts/Inter-LICENSE.txt "$fonts/"
icons
# The full path works even where ~/.local/bin isn't on the desktop's PATH.
sed "s|^Exec=bloodshot|Exec=\"$bin\"|" assets/bloodshot.desktop > "$entry"
if [ "${1:-}" = --autostart ]; then
  mkdir -p "$(dirname "$auto")"
  sed 's/ %u$//' "$entry" > "$auto"
fi
# The desktop file advertises our links. Only set an explicit default on
# systems without a desktop database, and never replace a user's choice.
if ! update-desktop-database "$(dirname "$entry")" 2>/dev/null && ! grep -q '^x-scheme-handler/bloodshot=' "$mime" 2>/dev/null; then
  command -v xdg-mime >/dev/null && xdg-mime default bloodshot.desktop x-scheme-handler/bloodshot || true
fi

# Lets GNOME freeze the screen for a capture, and pass on the shortcuts while a menu is open.
new=
version=$(gnome-shell --version 2>/dev/null | sed 's/[^0-9]*\([0-9]*\).*/\1/')
if [ -n "$version" ] && grep -q "\"shell-version\".*\"$version\"" gnome/metadata.json; then
  at=$data/gnome-shell/extensions/$ext
  [ -d "$at" ] && cmp -s gnome/extension.js "$at/extension.js" || new=1
  mkdir -p "$at"; install -m 644 gnome/extension.js gnome/metadata.json "$at/"
  enabled=$(gsettings get $shell enabled-extensions)
  gsettings set $shell enabled-extensions "$(list $(others) $ext)"
fi

echo "Installed. Start it from your app menu, or run: $bin"
case ${XDG_CURRENT_DESKTOP:-} in *GNOME*) echo "To put it on the Print key: ./shortcuts.sh" ;; esac
missing=""
for t in tesseract:tesseract-ocr zbarimg:zbar-tools curl:curl zenity:zenity paplay:pulseaudio-utils; do command -v "${t%%:*}" >/dev/null || missing="$missing ${t##*:}"; done
[ -z "$missing" ] || echo "Optional extras you don't have (reading text and codes, uploading, file dialogs, the capture sound):$missing"
[ -z "$new" ] || echo "Log out and in once: GNOME only then picks up the extension that freezes the screen for a capture."
