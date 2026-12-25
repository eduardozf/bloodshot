#!/bin/sh
# Gets a GitHub runner ready to build: the pinned Blood and the libraries.
set -eu
cd "$RUNNER_TEMP"
curl -fsSL --retry 3 -o blood.tar.gz https://github.com/anomalyco/blood/releases/download/v0.0.22/blood-0.0.22-linux-x86_64.tar.gz
echo 'f2189452575967f00d754e8a9c67dc6a915f9d8e8110b65514dcf52547e20b7b  blood.tar.gz' | sha256sum -c -
mkdir toolchain
tar -xzf blood.tar.gz -C toolchain
echo "$RUNNER_TEMP/toolchain" >> "$GITHUB_PATH"
sudo apt-get update -q
sudo apt-get install -qy --no-install-recommends clang lld libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev libpipewire-0.3-0t64 "$@"
