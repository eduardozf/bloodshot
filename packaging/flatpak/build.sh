#!/bin/sh
# Builds build/bloodshot.flatpak from this working copy. Needs flatpak and flatpak-builder, and
# installs the runtime and the tools it builds with from Flathub, for this user only.
set -eu
cd "$(dirname "$0")/../.."
id=io.github.eduardozf.bloodshot; from=packaging/flatpak; at=build/flatpak
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' app/main.blood)
grep -q "<release version=\"$version\" " "$from/$id.metainfo.xml" || { echo "$from/$id.metainfo.xml says nothing about $version, the version in app/main.blood" >&2; exit 1; }
mkdir -p "$at"
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
builder() { flatpak-builder --user --force-clean --state-dir="$at/state" "$@" "$at/app" "$from/$id.yml"; }
# Everything is fetched first. What follows can't reach the network.
builder --install-deps-from=flathub --download-only
builder --disable-download --repo="$at/repo" --default-branch=stable
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo "$at/repo" build/bloodshot.flatpak "$id" stable
