#!/bin/sh
# Makes the Debian and Ubuntu package from an unpacked release. Usage: packaging/deb.sh RELEASE VERSION OUT.deb
set -eu
root=$(mktemp -d); trap 'rm -rf "$root"' EXIT; chmod 755 "$root"; umask 022
"$1/packaging/tree.sh" "$root"
install -m 755 "$1/packaging/install-update.sh" "$root/usr/share/bloodshot/install-update"
doc=$root/usr/share/doc/bloodshot; mkdir -p "$doc" "$root/DEBIAN"
(cd "$root/usr/share/licenses/bloodshot" && tail -n +1 LICENSE Inter-LICENSE.txt blood-*) > "$doc/copyright"
rm -r "$root/usr/share/licenses"
cat > "$root/DEBIAN/control" <<C
Package: bloodshot
Version: $2
Architecture: amd64
Maintainer: eduardozf <42107537+eduardozf@users.noreply.github.com>
Installed-Size: $(du -sk "$root/usr" | cut -f1)
Depends: libc6 (>= 2.35), libx11-6, libxrandr2, libxtst6, libdbus-1-3
Recommends: libpipewire-0.3-0t64 | libpipewire-0.3-0, tesseract-ocr, zbar-tools, curl, zenity, pulseaudio-utils, fontconfig
Section: graphics
Priority: optional
Homepage: https://github.com/eduardozf/bloodshot
Description: Capture, mark up and share screenshots
 A screenshot tool made for GNOME on Wayland, which also works on X11 and on
 Sway-like desktops. Run bloodshot-setup once to put it on the Print key.
C
cat > "$root/DEBIAN/prerm" <<'C'
#!/bin/sh
[ "$1" != remove ] || echo "If Print captured with Bloodshot, run bloodshot-setup --remove before this, or reset Print in Settings > Keyboard."
C
chmod 755 "$root/DEBIAN/prerm"
# Debian can't read Ubuntu's default compression everywhere.
dpkg-deb --build -Zxz --root-owner-group "$root" "$3" >/dev/null
