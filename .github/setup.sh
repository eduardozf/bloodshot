#!/bin/sh
# Gets a GitHub runner ready to build: the pinned Blood and the libraries.
set -eu
cd "$RUNNER_TEMP"
v=0.0.30 sum=634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab
# Blood's own release, or our copy of it if that's gone or isn't the same file any more.
for from in anomalyco/blood/releases/download/v$v eduardozf/bloodshot/releases/download/blood-$v; do
  curl -fsSL --retry 3 -o blood.tar.gz "https://github.com/$from/blood-$v-linux-x86_64.tar.gz" &&
    echo "$sum  blood.tar.gz" | sha256sum -c - && break
  echo "No good copy of Blood $v in $from" >&2
  rm -f blood.tar.gz
done
[ -f blood.tar.gz ] || exit 1
mkdir toolchain
tar -xzf blood.tar.gz -C toolchain
echo "$RUNNER_TEMP/toolchain" >> "$GITHUB_PATH"
sudo apt-get update -q
sudo apt-get install -qy --no-install-recommends clang lld libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev libpipewire-0.3-0t64 "$@"
