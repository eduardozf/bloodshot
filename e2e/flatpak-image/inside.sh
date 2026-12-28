#!/bin/sh
# Installs the bundle and goes on as e2e/gnome-image/inside.sh does.
set -eu
id=io.github.eduardozf.bloodshot
flatpak install --system --noninteractive --no-related -y --bundle /repo/build/bloodshot.flatpak
# Where a desktop would find it by itself, once Flatpak's folder is among those it looks through.
ln -s "/var/lib/flatpak/exports/share/applications/$id.desktop" /usr/share/applications/
printf '#!/bin/sh\nexec flatpak run %s "$@"\n' "$id" > /usr/local/bin/bloodshot; chmod +x /usr/local/bin/bloodshot
# The portal names its files by where the session is, and Flatpak always shows them under /run/user.
at=/run/user/$(id -u tester); mkdir -p /run/user; install -d -m 700 -o tester -g tester "$at"
exec env AT=/home/tester RUN="$at" sh /repo/e2e/gnome-image/inside.sh
