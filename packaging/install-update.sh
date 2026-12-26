#!/bin/sh
# Installs a newer Bloodshot package as root. Usage: install-update VERSION
# Whoever starts this may be any program of the user's. So it takes nothing from them but the number
# of a release, and gets and checks that by itself, where nobody else can write. apt refuses to go
# back to an older one.
set -eu
PATH=/usr/sbin:/usr/bin:/sbin:/bin
case ${1:-} in "" | *[!0-9.]* | .* | *. | *..*) echo "that isn't a version" >&2; exit 1 ;; esac
from=https://github.com/eduardozf/bloodshot/releases/download/v$1 file=bloodshot_amd64.deb
dir=$(mktemp -d /tmp/bloodshot-update.XXXXXX); trap 'rm -rf "$dir"' EXIT; cd "$dir"
get() { curl --disable --fail --silent --show-error --location --proto =https --proto-redir =https --connect-timeout 15 --max-time 600 --output "$1" "$from/$1"; }
get $file; get $file.sha256
want=$(cut -d' ' -f1 $file.sha256); got=$(sha256sum $file)
[ "$want" = "${got%% *}" ] || { echo "the download is damaged" >&2; exit 1; }
[ "$(dpkg-deb -f $file Package Version | tr '\n' ' ')" = "Package: bloodshot Version: $1 " ] || { echo "the download is another version" >&2; exit 1; }
# For apt, which reads packages as a user of its own.
chmod 755 "$dir"; chmod 644 $file
apt-get -o DPkg::Lock::Timeout=60 install -qy --no-remove "$dir/$file"
