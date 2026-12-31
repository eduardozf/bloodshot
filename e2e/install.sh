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
mkdir -p "$HOME/plain/glib-2.0/schemas"
gone() {
  glib-compile-schemas "$HOME/plain/glib-2.0/schemas"
  gsettings set "$shell" screenshot "['<Super>j']"
  ./install.sh
  ./shortcuts.sh
  XDG_DATA_DIRS=$HOME/plain ./install.sh --remove
  test ! -e "$HOME/.local/bin/bloodshot"
  test ! -e "$HOME/.local/share/gnome-shell/extensions/bloodshot@bloodshot/extension.js"
  grep -qF '<Super>j' "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts/screenshot"
}
echo '<schemalist><schema id="org.other.desktop"/></schemalist>' > "$HOME/plain/glib-2.0/schemas/org.other.desktop.gschema.xml"
gone
# The Shell can go and leave the settings daemon's schemas behind.
./install.sh
./shortcuts.sh --remove
cp /usr/share/glib-2.0/schemas/org.gnome.settings-daemon.plugins.media-keys.gschema.xml "$HOME/plain/glib-2.0/schemas/"
gone
echo "ok   it can be removed after GNOME is gone, and keeps the backup"

# Any other trouble with the shortcuts must stop the removal, with the backup and the program
# still there: the Print key would do nothing. Fails the gsettings calls that match $1.
broken() {
  mkdir -p "$HOME/broken"
  printf '#!/bin/sh\ncase "$*" in %s) echo "gsettings is broken" >&2; exit 1 ;; esac\nexec /usr/bin/gsettings "$@"\n' "$1" > "$HOME/broken/gsettings"
  chmod +x "$HOME/broken/gsettings"
  if PATH="$HOME/broken:$PATH" ./install.sh --remove; then echo "FAIL removal hid a failure of $1" >&2; exit 1; fi
  test -x "$HOME/.local/bin/bloodshot"
  test -s "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts/screenshot"
}
for part in 'list-schemas' 'get*custom-keybindings' 'set*custom-keybindings*' 'get*keybindings\ screenshot'; do
  ./shortcuts.sh --remove
  gsettings set "$shell" screenshot "['<Super>j']"
  ./install.sh
  ./shortcuts.sh
  broken "$part"
done
# Without a session bus, dconf complains and stores nothing, but gsettings still reports success.
for part in custom-keybindings screenshot; do
  ./shortcuts.sh
  printf '#!/bin/sh\ncase "$*" in set*%s*) exit 0 ;; esac\nexec /usr/bin/gsettings "$@"\n' "$part" > "$HOME/broken/gsettings"
  if PATH="$HOME/broken:$PATH" ./install.sh --remove; then echo "FAIL removal believed a lost write to $part" >&2; exit 1; fi
  test -x "$HOME/.local/bin/bloodshot"
  test -s "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts/screenshot"
done
./shortcuts.sh
# Shortcuts from 0.1.0 have no backup to give them away.
mv "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts" "$HOME/backup"
printf '#!/bin/sh\nexit 1\n' > "$HOME/broken/gsettings"
mkdir -p "$HOME/.local/share/gnome-shell/extensions/bloodshot@bloodshot"
if PATH="$HOME/broken:$PATH" ./install.sh --remove; then echo "FAIL removal left shortcuts from 0.1.0" >&2; exit 1; fi
test -x "$HOME/.local/bin/bloodshot"
PATH="$HOME/broken:$PATH" ./install.sh --remove --force
test ! -e "$HOME/.local/bin/bloodshot"
mv "$HOME/backup" "$XDG_CONFIG_HOME/bloodshot/gnome-shortcuts"
./install.sh
./install.sh --remove
test ! -e "$HOME/.local/bin/bloodshot"
expect "$shell" screenshot "['<Super>j']"
echo "ok   removal stops while the shortcuts can't be given back"

# Reading the list of extensions fails: nobody else's may be switched off.
gsettings set org.gnome.shell enabled-extensions "['someone@else']"
./install.sh
mkdir -p "$HOME/.local/share/gnome-shell/extensions/bloodshot@bloodshot"
printf '#!/bin/sh\ncase "$*" in *get*enabled-extensions) exit 1 ;; esac\nexec /usr/bin/gsettings "$@"\n' > "$HOME/broken/gsettings"
if PATH="$HOME/broken:$PATH" ./install.sh --remove; then echo "FAIL removal hid an unreadable list of extensions" >&2; exit 1; fi
gsettings get org.gnome.shell enabled-extensions | grep -q "'someone@else'"
test -x "$HOME/.local/bin/bloodshot"
./install.sh --remove
expect org.gnome.shell enabled-extensions "['someone@else']"
echo "ok   other extensions stay on"

# Bloodshot's own GNOME extension is for those who ask. The shell is only asked for its version here.
at=$HOME/.local/share/gnome-shell/extensions/bloodshot@bloodshot
mine=$HOME/.local/bin/bloodshot
mkdir "$HOME/shell"
gnome() { printf '#!/bin/sh\necho GNOME Shell %s\n' "$1" > "$HOME/shell/gnome-shell"; chmod +x "$HOME/shell/gnome-shell"; }
gnome 48.1
real=$PATH; PATH=$HOME/shell:$PATH
on="['someone@else', 'bloodshot@bloodshot']" off="['someone@else']" none="@as []"
extension() {
  expect org.gnome.shell enabled-extensions "$1"; expect org.gnome.shell disabled-extensions "$2"
  if [ -n "$3" ]; then cmp "$3/gnome/extension.js" "$at/extension.js"; cmp "$3/gnome/metadata.json" "$at/metadata.json"
  elif [ -e "$at" ]; then echo "FAIL the extension is there" >&2; exit 1; fi
}
# What it says has to begin like this whenever a new login is due, and only then: 0.4.0 looks for it.
login() { grep -q '^Log out and in once' "$HOME/said"; }
quiet() { if login; then echo "FAIL asked for a new login" >&2; exit 1; fi; }
cp -a . "$HOME/soon"
printf '#!/bin/sh\necho bloodshot 99.0.0\n' > "$HOME/soon/bin/bloodshot"
echo '// newer' >> "$HOME/soon/gnome/extension.js"
update() { "$HOME/soon/install.sh" --update 99.0.0 > "$HOME/said"; test "$("$mine" --version)" = "bloodshot 99.0.0"; }
again() { rm "$mine"; ./install.sh "$@" > "$HOME/said"; }

./install.sh --autostart > "$HOME/said"; extension "$off" "$none" ""; quiet
update; extension "$off" "$none" ""; quiet
again; extension "$off" "$none" ""; quiet
echo "ok   neither installing nor updating brings the extension"
again --extension; extension "$on" "$none" .; login
./install.sh --extension > "$HOME/said"; extension "$on" "$none" .; quiet
update; extension "$on" "$none" "$HOME/soon"; login
again --autostart; extension "$on" "$none" .; login
echo "ok   it comes when asked for, and stays on and up to date"
gsettings set org.gnome.shell enabled-extensions "$off"; gsettings set org.gnome.shell disabled-extensions "['bloodshot@bloodshot']"
update; extension "$off" "['bloodshot@bloodshot']" "$HOME/soon"; quiet
again; extension "$off" "['bloodshot@bloodshot']" .; quiet
gsettings set org.gnome.shell disabled-extensions "['someone@off', 'bloodshot@bloodshot']"
again --autostart --extension; extension "$on" "['someone@off']" .; gsettings reset org.gnome.shell disabled-extensions
echo "ok   switched off, it stays so until it's asked for again"
./install.sh --remove-extension; extension "$off" "$none" ""; "$mine" --version
./install.sh --remove-extension; extension "$off" "$none" ""
update; extension "$off" "$none" ""; quiet
again --extension; ./install.sh --remove; extension "$off" "$none" ""; test ! -e "$mine"
echo "ok   it can go by itself, and goes with Bloodshot"
if ./install.sh --extention 2> "$HOME/said"; then exit 1; fi; grep -q -e '--extension ' "$HOME/said"; test ! -e "$mine"
gnome 45.3; ./install.sh --extension --autostart > "$HOME/said"; grep -q "can't run on this desktop" "$HOME/said"
extension "$off" "$none" ""; quiet; test -e "$XDG_CONFIG_HOME/autostart/bloodshot.desktop"; "$mine" --version
# As if there were no shell at all, even where the system has one.
printf '#!/bin/sh\nexit 127\n' > "$HOME/shell/gnome-shell"; ./install.sh --extension > "$HOME/said"; grep -q "can't run on this desktop" "$HOME/said"; extension "$off" "$none" ""
gnome 48.1; gsettings set org.gnome.shell disable-user-extensions true
./install.sh --extension > "$HOME/said"; grep -q 'all extensions switched off' "$HOME/said"; extension "$on" "$none" .; quiet
gsettings reset org.gnome.shell disable-user-extensions; ./install.sh --remove
echo "ok   where it can't run, the rest is installed all the same"
# Settings that aren't kept don't pass for success, whether gsettings reports it or not: it ends the calls
# that match $2 with $1, and stores nothing. The rest is what to run, which has to fail.
lose() {
  printf '#!/bin/sh\ncase "$*" in %s) exit %s ;; esac\nexec /usr/bin/gsettings "$@"\n' "$2" "$1" > "$HOME/broken/gsettings"; shift 2
  if PATH="$HOME/broken:$PATH" ./install.sh "$@" > "$HOME/said" 2>&1; then echo "FAIL $* hid a lost write" >&2; exit 1; fi; quiet
}
for code in 0 1; do
  gsettings set org.gnome.shell enabled-extensions "$off"
  lose $code 'set*enabled-extensions*' --extension; grep -q "couldn't be switched on" "$HOME/said"; extension "$off" "$none" .; "$mine" --version
  gsettings set org.gnome.shell disabled-extensions "['bloodshot@bloodshot']"
  lose $code 'set*disabled-extensions*' --extension; extension "$on" "['bloodshot@bloodshot']" .
  gsettings reset org.gnome.shell disabled-extensions
  lose $code 'set*enabled-extensions*' --remove-extension; extension "$on" "$none" .
  lose $code 'set*enabled-extensions*' --remove; extension "$on" "$none" .; "$mine" --version
done
lose 1 list-schemas --remove-extension; extension "$on" "$none" .
./install.sh --remove; extension "$off" "$none" ""
echo "ok   it stays until GNOME has really switched it off, and says when it couldn't be switched on"
PATH=$real

# Simulate a desktop entry failure during staging, then a failed final rename after the
# other files changed. Both must preserve the installed files and allow a new attempt.
./install.sh
entry=$HOME/.local/share/applications/bloodshot.desktop
frame=$HOME/.local/bin/bloodshot-frame
before=$(sha256sum "$mine" "$frame" "$entry")
cp -a . "$HOME/next"
cd "$HOME/next"
printf '#!/bin/sh\necho bloodshot 99.0.0\n' > bin/bloodshot
echo changed > bin/bloodshot-frame
mv "$entry" "$entry.saved"; mkdir "$entry"
if ./install.sh --update 99.0.0; then exit 1; fi
rmdir "$entry"; mv "$entry.saved" "$entry"
test "$before" = "$(sha256sum "$mine" "$frame" "$entry")"
mkdir "$HOME/fail"
cat > "$HOME/fail/mv" <<'SH'
#!/bin/sh
case "$*" in *"/new $HOME/.local/bin/bloodshot") exit 1 ;; esac
exec /usr/bin/mv "$@"
SH
chmod +x "$HOME/fail/mv"
if PATH="$HOME/fail:$PATH" ./install.sh --update 99.0.0; then exit 1; fi
test "$before" = "$(sha256sum "$mine" "$frame" "$entry")"
test -z "$(find "$HOME/.local" -name '.bloodshot-*' -print -quit)"
echo "ok   failed staging and publication preserve the old installation"

# A process killed while installing cannot leave every later installer locked out.
mkdir -p "$HOME/.local/bin/.bloodshot-install/99999999"
if ./install.sh --update 98.0.0; then exit 1; fi
test ! -e "$HOME/.local/bin/.bloodshot-install"
test "$before" = "$(sha256sum "$mine" "$frame" "$entry")"
echo "ok   a stale installation lock is reclaimed"

# Hold a manual install just before its version check. A stale update must wait and
# see the new version under the same lock, even though it was offered much earlier.
cp -a . "$HOME/newer"
cat > "$HOME/newer/bin/bloodshot" <<'SH'
#!/bin/sh
touch "$HOME/checking"
for i in $(seq 1 200); do [ ! -f "$HOME/resume" ] || break; sleep 0.05; done
[ -f "$HOME/resume" ] || exit 1
echo bloodshot 100.0.0
SH
"$HOME/newer/install.sh" & newer=$!
for i in $(seq 1 100); do [ ! -e "$HOME/checking" ] || break; sleep 0.05; done
test -e "$HOME/checking"
./install.sh --update 99.0.0 > "$HOME/result" & stale=$!
touch "$HOME/resume"
wait "$newer"; wait "$stale"
grep -Fx 'current 100.0.0' "$HOME/result"
test "$("$mine" --version)" = "bloodshot 100.0.0"
if ./install.sh; then exit 1; fi
echo "ok   concurrent and manual installs cannot roll back the newer program"
TEST
