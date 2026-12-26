#!/bin/sh
# Builds what a release offers: build/bloodshot-linux-x86_64.tar.gz, with an install.sh that needs no Blood.
set -eu
cd "$(dirname "$0")/.."
blood pkg fetch
mkdir -p build
# Ubuntu 22.04's loader cannot read packed relative relocations.
export BLOOD_NO_RELR=1
blood build bloodshot.main --release -o build/bloodshot
sh frames/build.sh
name=bloodshot-linux-x86_64
at=build/$name
rm -rf "$at"
mkdir -p "$at/bin" "$at/licenses"
install -m 755 build/bloodshot build/bloodshot-frame "$at/bin/"
cp -r assets gnome install.sh shortcuts.sh LICENSE README.md "$at/"
rm -r "$at/assets/readme"
# Blood's standard library is part of the programs.
from=$(dirname "$(command -v blood)")
for f in LICENSE THIRD-PARTY-NOTICES.md UNICODE-LICENSE.txt; do cp "$from/$f" "$at/licenses/blood-$f"; done
tar -C build --owner=0 --group=0 -czf "$at.tar.gz" "$name"
(cd build && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
