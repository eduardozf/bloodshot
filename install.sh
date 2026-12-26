#!/bin/sh
# Installs Bloodshot for this user, and builds it first unless this is a release with bin/ in it.
#   ./install.sh               install into ~/.local
#   ./install.sh --autostart   also start it when you log in
#   ./install.sh --remove      take it all out again (settings and pictures stay)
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
others() { gsettings get $shell enabled-extensions | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n' | grep -vx "$ext" | grep . || true; }
# Whether GNOME's settings exist at all. Someone who has left GNOME can still remove the rest.
gnome() { gsettings writable $shell enabled-extensions >/dev/null 2>&1; }
list() { printf '%s\n' "$@" | grep . | sed "s/.*/'&'/" | paste -sd, - | sed 's/.*/[&]/'; }

if [ "${1:-}" = --remove ]; then
  # Or the Print key would be left doing nothing.
  if [ -d "$config/bloodshot/gnome-shortcuts" ] || gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings 2>/dev/null | grep -q /bloodshot-; then
    if gnome; then ./shortcuts.sh --remove
    else echo "GNOME isn't installed any more. The backup of its screenshot shortcuts stays in $config/bloodshot/gnome-shortcuts."; fi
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
    if gnome; then left=$(list $(others)); gsettings set $shell enabled-extensions "${left:-[]}"; fi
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
if command -v gnome-shell >/dev/null && gnome-shell --version | grep -q "Shell 46"; then
  at=$data/gnome-shell/extensions/$ext
  [ -d "$at" ] && cmp -s gnome/extension.js "$at/extension.js" || new=1
  mkdir -p "$at"; install -m 644 gnome/extension.js gnome/metadata.json "$at/"
  gsettings set $shell enabled-extensions "$(list $(others) $ext)"
fi

echo "Installed. Start it from your app menu, or run: $bin"
case ${XDG_CURRENT_DESKTOP:-} in *GNOME*) echo "To put it on the Print key: ./shortcuts.sh" ;; esac
missing=""
for t in tesseract:tesseract-ocr zbarimg:zbar-tools curl:curl zenity:zenity paplay:pulseaudio-utils; do command -v "${t%%:*}" >/dev/null || missing="$missing ${t##*:}"; done
[ -z "$missing" ] || echo "Optional extras you don't have (reading text and codes, uploading, file dialogs, the capture sound):$missing"
[ -z "$new" ] || echo "Log out and in once: GNOME only then picks up the extension that freezes the screen for a capture."
