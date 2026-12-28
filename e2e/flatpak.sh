#!/bin/sh
# Installs build/bloodshot.flatpak in a container and uses it in the hidden GNOME of e2e/gnome.sh,
# where every picture has to come through the portal. Needs Docker, and packaging/flatpak/build.sh
# first. What it prints is kept in build/flatpak-*.log, and its pictures go to OUT, if set.
#   e2e/flatpak.sh [ubuntu:24.04]
set -eu
cd "$(dirname "$0")/.."
base=${1:-ubuntu:24.04}; tag=$(echo "$base" | tr ':/' '--'); log=build/flatpak-$tag.log; name=bloodshot-flatpak-$$
[ -f build/bloodshot.flatpak ] || { echo "build/bloodshot.flatpak isn't there. packaging/flatpak/build.sh makes it." >&2; exit 2; }
runtime=$(sed -n "s/^runtime-version: '\(.*\)'$/\1/p" packaging/flatpak/*.yml)
docker build -q --build-arg "BASE=$base" -t "bloodshot-gnome:$tag" e2e/gnome-image >/dev/null
docker build -q --build-arg "BASE=bloodshot-gnome:$tag" --build-arg "RUNTIME=$runtime" -t "bloodshot-flatpak:$tag" e2e/flatpak-image >/dev/null
pack=$(mktemp)
trap 'rm -f "$pack"; docker rm -f "$name" >/dev/null 2>&1 || true' EXIT
trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
tar -cf "$pack" build/bloodshot.flatpak assets e2e shortcuts.sh
code=0
# Privileged, as in e2e/gnome_container.sh: Flatpak's sandbox and the portal's FUSE mount need it.
# NO_FRAMES, because bloodshot-frame isn't in the package: every picture comes from the portal.
docker run -i --name "$name" --privileged --init -e ASK=1 -e NO_FRAMES=1 -e LIMIT="${LIMIT:-150}" -e MONITORS=1 \
  -e BIN=/usr/local/bin/bloodshot -e OUT=/tmp/shots -e STEPS=/repo/e2e/flatpak.py "bloodshot-flatpak:$tag" \
  sh -c 'mkdir /repo && tar -x -C /repo && exec sh /repo/e2e/flatpak-image/inside.sh' < "$pack" > "$log" 2>&1 || code=1
[ -z "${OUT:-}" ] || { mkdir -p "$OUT" && docker cp -q "$name:/tmp/shots/." "$OUT"; } || code=1
# A session that never got going has no failures to count, either.
grep -qx 'failures: 0' "$log" && grep -q '^ok ' "$log" || code=1
echo "== flatpak on $base"; grep -E '^(ok|FAIL)' "$log" || true
[ $code = 0 ] || { echo "   it did not pass"; grep -vE '^(ok|>)|keysym' "$log" | tail -40; }
exit $code
