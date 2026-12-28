#!/bin/sh
# Builds what a release offers, all in build/: bloodshot-linux-x86_64.tar.gz, with an install.sh that
# needs no Blood, bloodshot_amd64.deb, and a PKGBUILD for Arch.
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
cp -r assets gnome packaging install.sh shortcuts.sh LICENSE README.md "$at/"
rm -r "$at/assets/readme" "$at/packaging/flatpak"
# Blood's standard library is part of the programs.
from=$(dirname "$(readlink -f "$(command -v blood)")")
for f in LICENSE THIRD-PARTY-NOTICES.md UNICODE-LICENSE.txt; do cp "$from/$f" "$at/licenses/blood-$f"; done
tar -C build --owner=0 --group=0 -czf "$at.tar.gz" "$name"
(cd build && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")

version=$(build/bloodshot --version | cut -d' ' -f2)
sed "s/@VERSION@/$version/; s/@SHA256@/$(cut -d' ' -f1 "$at.tar.gz.sha256")/; 1d" packaging/PKGBUILD > build/PKGBUILD
sh packaging/deb.sh "$at" "$version" build/bloodshot_amd64.deb
# Keep the checksums for manual verification. The publishing job adds the signatures.
(cd build && for f in bloodshot_amd64.deb PKGBUILD; do sha256sum "$f" > "$f.sha256"; done)
