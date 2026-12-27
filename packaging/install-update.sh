#!/bin/sh
# Run via pkexec. Trust only the version, never files or settings from the caller.
set -eu
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
fail() { echo "$1" >&2; exit 1; }
version=${1:-}
case $version in "" | *[!0-9.]*) fail "that isn't a version" ;; esac
[ "$#" = 1 ] || fail "that isn't a version"
printf '%s\n' "$version" | grep -Eq '^(0|[1-9][0-9]{0,5})(\.(0|[1-9][0-9]{0,5})){2}$' || fail "that isn't a version"
from=https://github.com/eduardozf/bloodshot/releases/download/v$version
file=bloodshot_amd64.deb
dir=$(mktemp -d /tmp/bloodshot-update.XXXXXX); trap 'rm -rf "$dir"' EXIT; cd "$dir"

# Keep in sync with app/update.blood. Authenticate before handing bytes to dpkg.
get() (
  ulimit -f "$(($2 / 512))"
  curl --disable --fail --silent --show-error --location --proto =https --proto-redir =https \
    --connect-timeout 15 --max-time 600 --max-filesize "$2" --output "$1" "$from/$1"
  [ "$(wc -c < "$1")" -le "$2" ] || fail "the download is too large"
)
get "$file" 67108864
get "$file.sig" 1024
/usr/bin/bloodshot --verify-update "$version" "$file" || fail "the release signature is missing or invalid"
metadata=$(dpkg-deb -f "$file" Package Version Architecture) || fail "couldn't read the package"
[ "$metadata" = "Package: bloodshot
Version: $version
Architecture: amd64" ] || fail "the download is another version or architecture"
installed=$(dpkg-query -W -f='${Version}' bloodshot)
dpkg --compare-versions "$version" gt "$installed" || fail "this version or a newer one is already installed"
# Only the verified package needs to be readable by _apt.
chmod 711 "$dir"; chmod 644 "$file"
apt-get -o DPkg::Lock::Timeout=60 -o APT::Get::Allow-Downgrades=false install -qy --no-remove "$dir/$file"
