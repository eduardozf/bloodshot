#!/bin/sh
# A real GNOME session nobody can see: its own home, bus and two virtual screens.
# Needs gnome-shell 46+, xdg-desktop-portal-gnome, python3-gi and GTK 4.
#   BIN=~/.local/bin/bloodshot e2e/gnome.sh
here=$(cd "$(dirname "$0")" && pwd)
# A Flatpak only finds the portal's files if the session is where a real one would be: AT and RUN say where.
T=$(mktemp -d "${AT:-/tmp}/bs-gnome.XXXXXX"); run=${RUN:-$T/run}; mkdir -p -m 700 "$run"; mkdir -p "$T/home/Pictures" "$T/bin"
mkdir -p "$T/home/.local/share"; cp -r "$here/../assets/fonts" "$T/home/.local/share/bloodshot"
# Nobody should hear a hidden session: this only notes what would have been played.
printf '#!/bin/sh\nfor f; do :; done\necho "$(wc -c < "$f") $*" >> "%s/played"\n' "$T" > "$T/bin/paplay"; chmod +x "$T/bin/paplay"
BIN=${BIN:-$HOME/.local/bin/bloodshot}; OUT=${OUT:-/tmp/bs-gnome-out}; mkdir -p "$OUT"
env -i HOME="$T/home" XDG_RUNTIME_DIR="$run" PATH="$T/bin:/usr/bin:/bin" LANG=C.UTF-8 BIN="$BIN" OUT="$OUT" T="$T" STEPS="${STEPS:-}" ASK="${ASK:-}" TOOLS="${TOOLS:-}" ROUNDS="${ROUNDS:-10}" ONLY="${ONLY:-}" MONITORS="${MONITORS:-2}" OWN_KEYS="${OWN_KEYS:-}" NO_FRAMES="${NO_FRAMES:-}" STILL="${STILL:-}" \
  XDG_CURRENT_DESKTOP=GNOME XDG_SESSION_TYPE=wayland GSETTINGS_BACKEND=keyfile \
  timeout -k 5 "${LIMIT:-100}" dbus-run-session -- python3 "$here/gnome.py" "$@" 2> "$OUT/noise.log"
code=$?
for m in doc gvfs; do fusermount3 -u -z "$run/$m" 2>/dev/null || true; done
rm -rf "$T"
exit $code
