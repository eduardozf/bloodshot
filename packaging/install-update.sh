#!/bin/sh
# Installs a newer Bloodshot package as root. Usage: install-update FILE SHA256
# The file is in a folder of the user's, where it can change after Bloodshot has checked it, for
# example while the password is typed. So only a copy that nobody else can touch counts.
set -eu
PATH=/usr/sbin:/usr/bin:/sbin:/bin
dir=$(mktemp -d /tmp/bloodshot-update.XXXXXX); trap 'rm -rf "$dir"' EXIT
cp "$1" "$dir/bloodshot.deb"
got=$(sha256sum "$dir/bloodshot.deb")
[ "${got%% *}" = "$2" ] || { echo "the download was changed" >&2; exit 1; }
# For apt, which reads packages as a user of its own.
chmod 755 "$dir"; chmod 644 "$dir/bloodshot.deb"
apt-get -o DPkg::Lock::Timeout=60 install -qy --no-remove "$dir/bloodshot.deb"
