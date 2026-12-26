#!/bin/sh
# Test the actual archive against the oldest Ubuntu supported by the installer.
set -eu
cd "$(dirname "$0")/.."
docker run --rm -i --mount "type=bind,src=$PWD/build/bloodshot-linux-x86_64.tar.gz,dst=/release.tar.gz,readonly" \
  ubuntu:22.04 sh -eu <<'TEST'
apt-get update -qq </dev/null
DEBIAN_FRONTEND=noninteractive apt-get install -qy --no-install-recommends \
  libx11-6 libxrandr2 libxtst6 libdbus-1-3 libpipewire-0.3-0 </dev/null
cd /tmp
tar -xzf /release.tar.gz
cd bloodshot-linux-x86_64/bin
./bloodshot --version
# Without arguments the helper prints a usage message and exits before opening a session.
code=0
./bloodshot-frame || code=$?
test "$code" -eq 2
TEST
