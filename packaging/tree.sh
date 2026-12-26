#!/bin/sh
# Puts Bloodshot where a package has it, below DESTDIR/usr. Works in a release and in a checkout
# that's been built. Usage: packaging/tree.sh DESTDIR
set -eu
to=$(mkdir -p "$1/usr" && cd "$1/usr" && pwd); cd "$(dirname "$0")/.."
built=bin; [ -x bin/bloodshot ] || built=build
share=$to/share; ext=$share/gnome-shell/extensions/bloodshot@bloodshot
install -d "$to/bin" "$share/bloodshot" "$share/applications" "$share/icons/hicolor/scalable/apps" "$share/licenses/bloodshot" "$ext"
install -m 755 $built/bloodshot $built/bloodshot-frame "$to/bin/"
install -m 755 shortcuts.sh packaging/setup.sh "$share/bloodshot/"
ln -sf ../share/bloodshot/setup.sh "$to/bin/bloodshot-setup"
install -m 644 assets/fonts/Inter-Medium.ttf "$share/bloodshot/"
install -m 644 assets/bloodshot.desktop "$share/applications/"
install -m 644 assets/bloodshot.svg "$share/icons/hicolor/scalable/apps/"
install -m 644 gnome/extension.js gnome/metadata.json "$ext/"
install -m 644 LICENSE assets/fonts/Inter-LICENSE.txt licenses/* "$share/licenses/bloodshot/"
