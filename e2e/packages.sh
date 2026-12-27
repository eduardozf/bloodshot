#!/bin/sh
# Installs, sets up and removes the packages in build/ on the oldest and a new Ubuntu, and on Arch.
# Needs Docker. Usage: e2e/packages.sh [ubuntu:22.04 archlinux ...]
set -eu
cd "$(dirname "$0")/.."
[ $# -gt 0 ] || set -- ubuntu:22.04 ubuntu:26.04 archlinux:latest
logs=$(mktemp -d); trap 'rm -rf "$logs"' EXIT
i=0
for image; do
  i=$((i+1))
  (code=0
   tar -c -C build bloodshot_amd64.deb PKGBUILD bloodshot-linux-x86_64.tar.gz -C ../e2e packages-inside.sh update-verifier.sh |
     docker run --rm -i "$image" sh -c 'mkdir /in && tar -x -C /in && cd /in && sh packages-inside.sh' > "$logs/$i" 2>&1 || code=$?
   echo $code > "$logs/$i.code") &
done
wait
i=0; fails=0
for image; do
  i=$((i+1)); echo "== $image"
  if [ "$(cat "$logs/$i.code")" = 0 ] && grep -qx 'all done' "$logs/$i"; then grep '^ok ' "$logs/$i"; else fails=1; echo "   $image did not pass"; tail -30 "$logs/$i"; fi
done
exit $fails
