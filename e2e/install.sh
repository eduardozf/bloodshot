#!/bin/sh
# Run against the built package, with a private home, settings store and bus.
# Requires GNOME's shell and settings-daemon schemas, but no running desktop.
set -eu
package=${1:-$(dirname "$0")/../build/bloodshot-linux-x86_64}
cd "$package"
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
env -i HOME="$home" PATH=/usr/bin:/bin XDG_CONFIG_HOME="$home/config" \
  GSETTINGS_BACKEND=keyfile GIO_USE_VFS=local dbus-run-session -- sh -eu <<'TEST'
shell=org.gnome.shell.keybindings
media=org.gnome.settings-daemon.plugins.media-keys
mime=$XDG_CONFIG_HOME/mimeapps.list
scheme=x-scheme-handler/bloodshot
expect() {
  got=$(gsettings get "$1" "$2")
  [ "$got" = "$3" ] || { echo "FAIL $2: expected $3, got $got" >&2; exit 1; }
}

# Two installations must leave the original values intact, even if a key
# has several bindings, and must never remove a similarly named shortcut.
ui="['<Super>k', '<Alt>k']"
screen="['<Super>j']"
others="['/org/mine/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/bloodshot-extra/']"
gsettings set "$shell" show-screenshot-ui "$ui"
gsettings set "$shell" screenshot "$screen"
gsettings set "$media" custom-keybindings "$others"
printf '[Default Applications]\n%s=other.desktop\n' "$scheme" > "$mime"
for i in 1 2; do
  ./install.sh --autostart
  "$HOME/.local/bin/bloodshot" --version
  ./shortcuts.sh
  expect "$shell" show-screenshot-ui '@as []'
  expect "$shell" screenshot '@as []'
  gsettings get "$media" custom-keybindings | grep -q '/bloodshot-area/'
  grep -qxF "$scheme=other.desktop" "$mime"
done
./install.sh --remove
test ! -e "$HOME/.local/bin/bloodshot"
expect "$shell" show-screenshot-ui "$ui"
expect "$shell" screenshot "$screen"
expect "$media" custom-keybindings "$others"
grep -qxF "$scheme=other.desktop" "$mime"
echo "ok   custom bindings and URL handler survive reinstall and removal"

# A disabled shortcut is intentional. A shortcut changed after setup wins.
gsettings set "$shell" show-screenshot-ui '[]'
./install.sh
./shortcuts.sh
gsettings set "$shell" screenshot "['<Super>m']"
./shortcuts.sh
./install.sh --remove
expect "$shell" show-screenshot-ui '@as []'
expect "$shell" screenshot "['<Super>m']"
echo "ok   disabled and newly assigned bindings survive removal"

gsettings reset "$shell" show-screenshot-ui
gsettings reset "$shell" screenshot
ui=$(gsettings get "$shell" show-screenshot-ui)
screen=$(gsettings get "$shell" screenshot)
rm -f "$mime"
./install.sh
./shortcuts.sh
[ "$(xdg-mime query default "$scheme")" = bloodshot.desktop ]
# Simulate the explicit default written by earlier releases.
printf '[Default Applications]\n%s=bloodshot.desktop\ntext/plain=editor.desktop\n' "$scheme" > "$mime"
./install.sh --remove
expect "$shell" show-screenshot-ui "$ui"
expect "$shell" screenshot "$screen"
grep -qxF 'text/plain=editor.desktop' "$mime"
if grep -q bloodshot "$mime" || [ "$(xdg-mime query default "$scheme")" = bloodshot.desktop ]; then
  echo "FAIL stale URL handler" >&2
  exit 1
fi
echo "ok   GNOME defaults restored and Bloodshot links unregistered"

# Upgrades from 0.1.0 find disabled native bindings and no backups.
./shortcuts.sh
rm -r "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts"
./shortcuts.sh
./shortcuts.sh --remove
expect "$shell" show-screenshot-ui "$ui"
expect "$shell" screenshot "$screen"
echo "ok   upgrades from 0.1.0 return the keys to GNOME"

# Without GNOME's schemas, as after moving to another desktop.
gsettings set "$shell" screenshot "['<Super>j']"
./install.sh
./shortcuts.sh
XDG_DATA_DIRS=/nowhere ./install.sh --remove
test ! -e "$HOME/.local/bin/bloodshot"
test ! -e "$HOME/.local/share/gnome-shell/extensions/bloodshot@bloodshot/extension.js"
grep -qF '<Super>j' "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts/screenshot"
echo "ok   it can be removed after GNOME is gone, and keeps the backup"

# Any other trouble with the shortcuts must stop the removal: the Print key would do nothing.
./install.sh
mkdir "$HOME/broken"
printf '#!/bin/sh\n[ "$1" != set ] || { echo "The key is not writable" >&2; exit 1; }\nexec /usr/bin/gsettings "$@"\n' > "$HOME/broken/gsettings"
chmod +x "$HOME/broken/gsettings"
if PATH="$HOME/broken:$PATH" ./install.sh --remove; then echo "FAIL removal hid a failure" >&2; exit 1; fi
test -x "$HOME/.local/bin/bloodshot"
./install.sh --remove
test ! -e "$HOME/.local/bin/bloodshot"
echo "ok   removal stops if the shortcuts can't be given back"
TEST
