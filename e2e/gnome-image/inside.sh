#!/bin/sh
# Runs e2e/gnome.sh inside the container, as an ordinary user. GNOME wants a system bus with logind
# on it, which a container doesn't have, and e2e/video.sh wants a /dev/snd to hide.
set -eu
mkdir -p /dev/snd /run/udev /run/dbus /run/systemd/seats; mkdir -p -m 1777 /tmp/.X11-unix
dbus-daemon --system --fork
python3 -m dbusmock --system --template logind >/dev/null 2>&1 &
i=0
until dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.NameHasOwner string:org.freedesktop.login1 | grep -q true; do
  i=$((i+1)); [ $i -lt 50 ] || { echo "no logind" >&2; exit 1; }
  sleep 0.1
done
exec runuser -u tester -- sh /repo/e2e/gnome.sh
