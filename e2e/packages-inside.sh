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
  # A newer one, installed the way Bloodshot does it, from a stand-in for GitHub. Only a release of
  # ours that's whole will do, and none that's older.
  mkdir newer release; dpkg-deb -R bloodshot_amd64.deb newer/d; update=/usr/share/bloodshot/install-update
  sed -i 's/^Version: .*/Version: 99.0.0/' newer/d/DEBIAN/control; dpkg-deb -b newer/d release/bloodshot_amd64.deb
  file=bloodshot_amd64.deb
  approve() { (cd release; { echo "bloodshot v$1"; wc -c < "$file"; sha256sum "$file"; } > "$file.sig"); }
  # Keep the packaged verifier for the invalid signature check. The simulated
  # releases below use a stand-in until apt replaces it with the new package.
  printf '#!/bin/sh\nfor url; do :; done; echo "$url" >> /in/asked; while [ "$1" != --output ]; do shift; done; cp "/in/release/${url##*/}" "$2"\n' > /usr/bin/curl; chmod +x /usr/bin/curl
  is() { [ "$(dpkg-query -W -f '${Version}' bloodshot)" = "$1" ]; }
  now=$(dpkg-query -W -f '${Version}' bloodshot)
  refused() { if $update "$2" 2> said; then exit 1; fi; [ -z "$1" ] || grep -Fx "$1" said; is "$now"; }
  for v in "" 1 1.2 1.2.3.4 01.2.3 1.2.0000001 1..3 1.2.3/../x ../99.0.0 .. "99.0.0 x" /in/release/bloodshot_amd64.deb; do refused "that isn't a version" "$v"; done; [ ! -e asked ]
  refused "" 99.0.0
  approve 99.0.0; refused "the release signature is missing or invalid" 99.0.0
  install -m 755 update-verifier.sh /usr/bin/bloodshot
  : > asked
  approve 98.0.0; refused "the release signature is missing or invalid" 99.0.0
  refused "the download is another version or architecture" 98.0.0
  : > asked
  approve 99.0.0
  sed -i 's/^Architecture: .*/Architecture: arm64/' newer/d/DEBIAN/control
  dpkg-deb -b newer/d release/bloodshot_amd64.deb
  (cd release; sha256sum "$file" > "$file.sha256"); refused "the release signature is missing or invalid" 99.0.0
  approve 99.0.0; refused "the download is another version or architecture" 99.0.0
  : > asked
  sed -i 's/^Architecture: .*/Architecture: amd64/' newer/d/DEBIAN/control
  dpkg-deb -b newer/d release/bloodshot_amd64.deb; approve 99.0.0
  $update 99.0.0; now=99.0.0; is $now
  cp /usr/bin/bloodshot installed
  install -m 755 update-verifier.sh /usr/bin/bloodshot
  refused "this version or a newer one is already installed" 99.0.0
  sed -i 's/^Version: .*/Version: 0.0.1/' newer/d/DEBIAN/control; dpkg-deb -b newer/d release/bloodshot_amd64.deb; approve 0.0.1
  refused "this version or a newer one is already installed" 0.0.1
  grep -Fx https://github.com/eduardozf/bloodshot/releases/download/v99.0.0/bloodshot_amd64.deb asked; rm /usr/bin/curl
  install -m 755 installed /usr/bin/bloodshot
  if ls -d /tmp/bloodshot-update.*; then exit 1; fi
  ok "root installs a newer release, and nothing else"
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
# The package only recommends PipeWire on Debian, whose newer versions have another name for it.
if command -v apt-get >/dev/null; then apt-get install -qy --no-install-recommends libpipewire-0.3-0t64 || apt-get install -qy --no-install-recommends libpipewire-0.3-0; fi
code=0; bloodshot-frame || code=$?; [ $code = 2 ]
desktop-file-validate /usr/share/applications/bloodshot.desktop
code=0; runuser -u tester -- xvfb-run -a timeout 3 bloodshot || code=$?; [ $code = 124 ]
ok "it starts"

# A stand-in for the shell, which is only asked for its version.
printf '#!/bin/sh\necho GNOME Shell 48.1\n' > /usr/local/bin/gnome-shell; chmod +x /usr/local/bin/gnome-shell
cat > /in/user.sh <<'U'
set -eux
export GSETTINGS_BACKEND=keyfile
shell=org.gnome.shell; media=org.gnome.settings-daemon.plugins.media-keys; auto=~/.config/autostart/bloodshot.desktop
at=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings
state() { gsettings get $shell enabled-extensions; gsettings get $media custom-keybindings; gsettings get $shell.keybindings screenshot; gsettings get $shell.keybindings show-screenshot-ui; cat $auto 2>/dev/null || true; }
same() { [ "$(state)" = "$before" ]; }
refuses() { if PATH="$1" bloodshot-setup "$2"; then exit 1; fi; same; }

# Someone's own shortcut and extensions, which all of this has to leave alone.
gsettings set $shell enabled-extensions "['mine@me', 'other@me']"
gsettings set $media custom-keybindings "['$at/mine/', '/org/my shortcut/']"
gsettings set $media.custom-keybinding:$at/mine/ command 'my program'
before=$(state)
bloodshot-setup --remove; same
bloodshot-setup --autostart; bloodshot-setup
[ "$(gsettings get $shell enabled-extensions)" = "['mine@me', 'other@me']" ]
bloodshot-setup --extension --autostart; bloodshot-setup
[ "$(gsettings get $shell enabled-extensions)" = "['mine@me', 'other@me', 'bloodshot@bloodshot']" ]
[ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-area/', '$at/bloodshot-screen/']" ]
[ "$(gsettings get $media.custom-keybinding:$at/bloodshot-area/ command)" = "'/usr/bin/bloodshot area'" ]
[ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "@as []" ]
grep -x 'Exec=bloodshot' $auto; desktop-file-validate $auto

# With gsettings gone or failing, nothing changes.
mkdir ~/bin; real=$(command -v gsettings); before=$(state)
fake() { printf '#!/bin/sh\ncase "$*" in %s) exit 1 ;; esac\nexec %s "$@"\n' "$1" "$real" > ~/bin/gsettings; chmod +x ~/bin/gsettings; }
for broken in '"get org.gnome.shell enabled-extensions"' '"list-schemas"' '"get "*custom-keybindings'; do
  fake "$broken"; refuses ~/bin:$PATH --remove; refuses ~/bin:$PATH --autostart
done
mkdir ~/none; for t in /usr/bin/*; do ln -s "$t" ~/none/; done; rm ~/none/gsettings
refuses ~/none --remove
bloodshot-setup --remove; bloodshot-setup --remove
gsettings get $shell enabled-extensions | grep -Fx "['mine@me', 'other@me']"; [ ! -e $auto ]

# Shortcuts that don't work out are undone, whether gsettings says so or loses them quietly. One
# of GNOME's that you've switched off stays off.
gsettings set $shell.keybindings screenshot '[]'; before=$(state)
fake '"get org.gnome.shell.keybindings screenshot"'
if PATH=~/bin:$PATH bloodshot-setup; then exit 1; fi; same; bloodshot-setup --remove; same
for broken in '"set "*bloodshot-area*' '"set "*custom-keybindings*' '"set "*show-screenshot-ui*'; do
  fake "$broken"; refuses ~/bin:$PATH --autostart
  sed -i 's/exit 1 ;;/exit 0 ;;/' ~/bin/gsettings; refuses ~/bin:$PATH --autostart
done
[ ! -e $auto ]; [ ! -e ~/.config/bloodshot/gnome-shortcuts ]

# A command someone gave our shortcut stays, also when it can't be read.
bloodshot-setup; area=$media.custom-keybinding:$at/bloodshot-area/
gsettings set $area command '/usr/bin/true custom'; before=$(state)
bloodshot-setup; same; fake '"get "*"bloodshot-area/ command"'; refuses ~/bin:$PATH --autostart
[ "$(gsettings get $area command)" = "'/usr/bin/true custom'" ]
gsettings set $area command "'\"/my folder/my tool\" custom'"; before=$(gsettings get $area command)
bloodshot-setup; [ "$(gsettings get $area command)" = "$before" ]
# It also stays when ours go, with its key, and setting up again doesn't mix them up.
for again in 1 2; do
  bloodshot-setup --remove; bloodshot-setup --remove
  [ "$(gsettings get $area command)" = "$before" ]; [ "$(gsettings get $area binding)" = "'Print'" ]
  [ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-area/']" ]
  [ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "@as []" ]
  bloodshot-setup; [ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-area/', '$at/bloodshot-screen/']" ]
done
# On another key it isn't in the way of GNOME's. Other options for Bloodshot are still ours.
gsettings set $area binding '<Super>p'; bloodshot-setup --remove
[ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]; [ "$(gsettings get $area command)" = "$before" ]
gsettings set $area binding Print; gsettings set $area command "'\"/usr/bin/bloodshot\" \"grab/area?then=copy\"'"; bloodshot-setup --remove
[ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/']" ]
# What was switched off before stays off, however often it's removed.
gsettings set $shell.keybindings show-screenshot-ui '[]'; bloodshot-setup
gsettings set $area command firefox; gsettings set $area binding '<Super>p'; bloodshot-setup | grep -x 'Super+p still runs firefox'
bloodshot-setup --remove; bloodshot-setup --remove; [ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "@as []" ]
# A key is GNOME's again unless a shortcut that stays is on that very key.
gsettings reset $shell.keybindings show-screenshot-ui; gsettings reset $shell.keybindings screenshot; bloodshot-setup
gsettings set $shell.keybindings show-screenshot-ui '[]'; printf '' > ~/.config/bloodshot/gnome-shortcuts/show-screenshot-ui
gsettings set $area binding '<Shift>Print'; bloodshot-setup --remove
[ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]; [ "$(gsettings get $shell.keybindings screenshot)" = "@as []" ]
# A setup that fails only takes back its own part. The other shortcut and its options stay.
gsettings set $area binding '<Super>w'; gsettings set $area command '/usr/bin/bloodshot window'; before=$(state)
fake '"set "*bloodshot-screen*'; refuses ~/bin:$PATH --autostart; [ "$(gsettings get $area command)" = "'/usr/bin/bloodshot window'" ]
bloodshot-setup | grep -x 'Super+w still runs /usr/bin/bloodshot window'
bloodshot-setup --remove; [ ! -e ~/.config/bloodshot/gnome-shortcuts ]
# Our shortcuts taken out by hand, and a new one for GNOME's: that's the one to give back.
gsettings reset $shell.keybindings screenshot; bloodshot-setup
gsettings set $media custom-keybindings "['$at/mine/', '/org/my shortcut/']"; gsettings set $shell.keybindings screenshot "['<Super>m']"
bloodshot-setup; bloodshot-setup --remove; [ "$(gsettings get $shell.keybindings screenshot)" = "['<Super>m']" ]
[ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]; [ ! -e ~/.config/bloodshot/gnome-shortcuts ]
gsettings reset $shell.keybindings screenshot
# Without a way back to GNOME's own keys, their backup stays.
fake '"set "*bloodshot-screen*'; sed -i 's/ exit 1 ;; esac/ exit 1 ;; "reset "*show-screenshot-ui) exit 0 ;; esac/' ~/bin/gsettings
if PATH=~/bin:$PATH bloodshot-setup; then exit 1; fi; [ -e ~/.config/bloodshot/gnome-shortcuts/show-screenshot-ui ]
bloodshot-setup --remove; [ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]; [ ! -e ~/.config/bloodshot/gnome-shortcuts ]
# Nor does it go when GNOME's settings can't be read any more, and you're told how to go on.
for part in "get $shell.keybindings show-screenshot-ui" "get $media custom-keybindings"; do
  printf '#!/bin/sh\ncase "$*" in "set "*custom-keybindings*) touch ~/late; exit 1 ;; "reset "*) exit 0 ;; "%s") [ ! -e ~/late ] || exit 1 ;; esac\nexec %s "$@"\n' "$part" "$real" > ~/bin/gsettings
  if PATH=~/bin:$PATH bloodshot-setup 2> ~/said; then exit 1; fi; grep 'To give them back: bloodshot-setup --remove' ~/said
  rm ~/late; [ -e ~/.config/bloodshot/gnome-shortcuts/show-screenshot-ui ]
  bloodshot-setup --remove; [ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]; [ ! -e ~/.config/bloodshot/gnome-shortcuts ]
done
# A key that runs another program is left to it, and so is what GNOME has there.
mine=$media.custom-keybinding:$at/mine/; gsettings set $mine binding '<shift>Print'; before=$(gsettings get $shell.keybindings screenshot)
bloodshot-setup | grep '^Shift+Print is on another shortcut of yours'; bloodshot-setup
[ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-area/']" ]
[ "$(gsettings get $shell.keybindings screenshot)" = "$before" ]; [ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "@as []" ]
bloodshot-setup --remove; [ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]
gsettings set $mine binding Print; bloodshot-setup; [ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-screen/']" ]
[ "$(gsettings get $shell.keybindings show-screenshot-ui)" = "['Print']" ]; bloodshot-setup --remove; gsettings reset $mine binding
# Even if that's our other shortcut.
bloodshot-setup; gsettings set $area binding '<Shift>Print'; gsettings set $media custom-keybindings "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-area/']"
bloodshot-setup | grep '^Shift+Print is on another'; [ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/', '$at/bloodshot-area/']" ]; bloodshot-setup --remove

# An autostart entry of your own stays, and so does ours once you've changed it.
bloodshot-setup --autostart; bloodshot-setup --autostart; sed -i 's/^Exec=.*/Exec=bloodshot area/' $auto; before=$(cat $auto)
bloodshot-setup --autostart; bloodshot-setup --remove; [ "$(cat $auto)" = "$before" ]; rm $auto
printf '[Desktop Entry]\nType=Application\nName=Mine\nExec=bloodshot area\n' > $auto; before=$(state)
bloodshot-setup --autostart; grep -x Name=Mine $auto; bloodshot-setup --remove; same

# An installation in ~/.local keeps its settings. Its shortcuts are taken over once it has gone.
mkdir -p ~/.local/bin; install -m 755 /usr/bin/bloodshot ~/.local/bin/; /usr/share/bloodshot/shortcuts.sh; before=$(state)
refuses "$PATH" --remove; refuses "$PATH" --autostart
gsettings get $media.custom-keybinding:$at/bloodshot-area/ command | grep -Fx "'$HOME/.local/bin/bloodshot area'"
rm ~/.local/bin/bloodshot; fake '"set "*command*'; sed -i 's/exit 1 ;;/exit 0 ;;/' ~/bin/gsettings; refuses ~/bin:$PATH --autostart
fake '"set "*bloodshot-screen*'; refuses ~/bin:$PATH --autostart
gsettings get $media.custom-keybinding:$at/bloodshot-area/ command | grep -Fx "'$HOME/.local/bin/bloodshot area'"
bloodshot-setup
# A command that's stored without its space isn't the same command.
bloodshot-setup --remove; before=$(state)
printf '#!/bin/sh\ncase "$*" in "set "*" command "*) exec %s set "$2" "$3" "$(echo "$4" | tr -d " ")" ;; esac\nexec %s "$@"\n' "$real" "$real" > ~/bin/gsettings
refuses ~/bin:$PATH --autostart; bloodshot-setup
gsettings get $media.custom-keybinding:$at/bloodshot-area/ command | grep -Fx "'/usr/bin/bloodshot area'"
bloodshot-setup --remove
[ "$(gsettings get $media custom-keybindings)" = "['$at/mine/', '/org/my shortcut/']" ]; [ "$(gsettings get $media.custom-keybinding:$at/mine/ command)" = "'my program'" ]
# The extension only comes on when it's asked for, and can go without the rest.
lists() { gsettings get $shell enabled-extensions; gsettings get $shell disabled-extensions; }
are() { [ "$(lists)" = "$1
$2" ]; }
on="['mine@me', 'other@me', 'bloodshot@bloodshot']" off="['mine@me', 'other@me']"
test -f /usr/share/gnome-shell/extensions/bloodshot@bloodshot/extension.js; are "$off" '@as []'
bloodshot-setup > ~/said; are "$off" '@as []'; if grep -i extension ~/said; then exit 1; fi
bloodshot-setup --extension | grep 'log out and in once'; are "$on" '@as []'; bloodshot-setup --autostart; are "$on" '@as []'
bloodshot-setup --remove-extension; are "$off" '@as []'; [ -e $auto ]; gsettings get $media custom-keybindings | grep bloodshot-area
bloodshot-setup --remove-extension; are "$off" '@as []'; bloodshot-setup --remove
# One you've switched off stays off until then.
gsettings set $shell disabled-extensions "['third@me', 'bloodshot@bloodshot']"; bloodshot-setup; are "$off" "['third@me', 'bloodshot@bloodshot']"
bloodshot-setup --extension; are "$on" "['third@me']"; bloodshot-setup --remove; are "$off" "['third@me']"; gsettings reset $shell disabled-extensions
gsettings set $shell disable-user-extensions true
bloodshot-setup --extension | grep 'all extensions switched off'; [ "$(gsettings get $shell disable-user-extensions)" = true ]; bloodshot-setup --remove; gsettings reset $shell disable-user-extensions
# Lost or failing writes don't pass for success, and an older GNOME gets the rest.
bloodshot-setup; before=$(state); fake '"set org.gnome.shell enabled-extensions"*'; refuses ~/bin:$PATH --extension
sed -i 's/exit 1 ;;/exit 0 ;;/' ~/bin/gsettings; refuses ~/bin:$PATH --extension; bloodshot-setup --remove
printf '#!/bin/sh\necho GNOME Shell 45.3\n' > ~/bin/gnome-shell; chmod +x ~/bin/gnome-shell; rm ~/bin/gsettings
PATH=~/bin:$PATH bloodshot-setup --extension | grep "can't run on this desktop"; are "$off" '@as []'; gsettings get $media custom-keybindings | grep bloodshot-area; bloodshot-setup --remove
if bloodshot-setup --nonsense; then exit 1; fi
echo "user done"
U
runuser -u tester -- env HOME=/home/tester dbus-run-session -- sh /in/user.sh | tee /in/user.log; grep -qx "user done" /in/user.log
ok "bloodshot-setup sets up GNOME and undoes it, and leaves alone what isn't its own"
$remove
for f in $files; do case $f in */) ;; *bloodshot*) [ ! -e "$f" ] || { echo "left behind: $f"; exit 1; } ;; esac; done
ok "and nothing is left when it's removed"
echo "all done"
