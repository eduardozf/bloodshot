#!/bin/sh
# The part of e2e/packages.sh that runs in each container, as root.
set -eux
ok() { echo; echo "ok   $1"; }  # apt may have left a line unfinished
useradd -m tester
if command -v apt-get >/dev/null; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q; apt-get install -qy --no-install-recommends ./bloodshot_amd64.deb
  bloodshot --version | grep -Fx "bloodshot $(dpkg-query -W -f '${Version}' bloodshot)"
  files=$(dpkg -L bloodshot); remove="apt-get purge -qy bloodshot"
  apt-get install -qy --no-install-recommends gnome-shell-common gnome-settings-daemon-common libglib2.0-bin dbus xvfb xauth desktop-file-utils
else
  pacman -Syu --noconfirm --needed fakeroot debugedit binutils dbus glib2 dconf libx11 libxrandr libxtst xorg-server-xvfb xorg-xauth desktop-file-utils
  # Only for their settings, so without the desktop they need.
  pacman -S --noconfirm -dd gnome-shell gnome-settings-daemon gsettings-desktop-schemas
  # The archive is next to the PKGBUILD already, as if it had been downloaded.
  . ./PKGBUILD; install -d -o tester aur; install -o tester PKGBUILD aur/; install -o tester bloodshot-linux-x86_64.tar.gz "aur/bloodshot-$pkgver.tar.gz"
  (cd aur && runuser -u tester -- makepkg --nodeps)
  pacman -U --noconfirm aur/bloodshot-bin-*.pkg.tar.zst
  bloodshot --version | grep -Fx "bloodshot $pkgver"
  files=$(pacman -Qlq bloodshot-bin); remove="pacman -R --noconfirm bloodshot-bin"
fi
ok "it installs, and says its version"
code=0; bloodshot-frame || code=$?; [ $code = 2 ] || [ $code = 127 ]
desktop-file-validate /usr/share/applications/bloodshot.desktop
code=0; runuser -u tester -- xvfb-run -a timeout 3 bloodshot || code=$?; [ $code = 124 ]
ok "it starts"

# A stand-in for the shell, which is only asked for its version.
printf '#!/bin/sh\necho GNOME Shell 48.1\n' > /usr/local/bin/gnome-shell; chmod +x /usr/local/bin/gnome-shell
cat > /in/user.sh <<'U'
set -eux
export GSETTINGS_BACKEND=keyfile
shell=org.gnome.shell; keys=org.gnome.settings-daemon.plugins.media-keys
state() { gsettings get $shell enabled-extensions; gsettings get $keys custom-keybindings; gsettings get $shell.keybindings screenshot; gsettings get $shell.keybindings show-screenshot-ui; }
gsettings set $shell enabled-extensions "['mine@me']"
before=$(state)
bloodshot-setup --autostart; bloodshot-setup
[ "$(gsettings get $shell enabled-extensions)" = "['mine@me', 'bloodshot@bloodshot']" ]
[ "$(gsettings get $keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/bloodshot-area/ command)" = "'/usr/bin/bloodshot area'" ]
[ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "@as []" ]
grep -x 'Exec=bloodshot' ~/.config/autostart/bloodshot.desktop
bloodshot-setup --remove; bloodshot-setup --remove
[ "$(state)" = "$before" ]; [ ! -e ~/.config/autostart/bloodshot.desktop ]
if bloodshot-setup --nonsense; then exit 1; fi
U
runuser -u tester -- env HOME=/home/tester dbus-run-session -- sh /in/user.sh
ok "bloodshot-setup sets up GNOME, and undoes it"
$remove
for f in $files; do case $f in */) ;; *bloodshot*) [ ! -e "$f" ] || { echo "left behind: $f"; exit 1; } ;; esac; done
ok "and nothing is left when it's removed"
echo "all done"
