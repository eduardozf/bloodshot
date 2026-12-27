#!/bin/sh
# Gets a GitHub runner ready to build: the pinned Blood and the libraries.
set -eu
cd "$RUNNER_TEMP"
curl -fsSL --retry 3 -o blood.tar.gz https://github.com/anomalyco/blood/releases/download/v0.0.25/blood-0.0.25-linux-x86_64.tar.gz
echo '0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84  blood.tar.gz' | sha256sum -c -
mkdir toolchain
tar -xzf blood.tar.gz -C toolchain
echo "$RUNNER_TEMP/toolchain" >> "$GITHUB_PATH"
sudo apt-get update -q
sudo apt-get install -qy --no-install-recommends clang lld libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev libpipewire-0.3-0t64 "$@"
