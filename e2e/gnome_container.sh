#!/bin/sh
# Runs e2e/gnome.sh in a container, to try another GNOME than your own. Needs Docker, and the
# programs in build/.
#   e2e/gnome_container.sh fedora:45                the main checks, with and without the extension
#   e2e/gnome_container.sh ubuntu:24.04 copy text   e2e/gnome_copy.py and e2e/gnome_text.py
# STILL=1 runs with the extension; e2e/gnome_still.py always does. JOBS sets how many run at once.
# What they print is kept in build/gnome-*.log, and their pictures go to a folder each in OUT, if set.
set -eu
self=$(cd "$(dirname "$0")" && pwd)/gnome_container.sh; cd "$(dirname "$self")/.."

# One of them, in a container of its own.
if [ "$1" = --part ]; then
  image=$2; part=$3; log=build/gnome-$part-${image##*:}.log; name=bloodshot-gnome-$$
  still=${STILL:-}; [ "$part" != still ] || still=1
  # Everything goes in through a pipe, since not every Docker can see every folder. It takes a
  # privileged container for bwrap and the portal's FUSE mount to work in it.
  code=0; pack=$(mktemp)
  # However this ends, nothing stays behind.
  trap 'rm -f "$pack" "$log.short"; docker rm -f "$name" >/dev/null 2>&1 || true' EXIT
  trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
  tar -cf "$pack" build/bloodshot build/bloodshot-frame assets e2e gnome shortcuts.sh
  docker run -i --name "$name" --privileged --init -e STILL="$still" -e LIMIT="${LIMIT:-100}" -e MONITORS="${MONITORS:-2}" \
    -e BIN=/repo/build/bloodshot -e OUT=/tmp/shots -e STEPS="/repo/e2e/gnome_$part.py" "$image" \
    sh -c 'mkdir /repo && tar -x -C /repo && exec sh /repo/e2e/gnome-image/inside.sh' < "$pack" > "$log" 2>&1 || code=1
  [ -z "${OUT:-}" ] || { mkdir -p "$OUT/$part" && docker cp -q "$name:/tmp/shots/." "$OUT/$part"; } || code=1
  # A session that never got going, or never checked anything, has no failures to count, either.
  grep -qx 'failures: 0' "$log" && grep -q '^ok ' "$log" || code=1
  { echo "== $part"; grep -E '^(ok|FAIL)' "$log" || true
    # What went wrong, without the pages of keys that X doesn't know.
    [ $code = 0 ] || { echo "   $part did not pass"; grep -vE '^(ok|>)|keysym' "$log" | tail -40; }; } > "$log.short"
  cat "$log.short"
  exit $code
fi

base=$1; shift; [ $# -gt 0 ] || set -- still steps
for part; do [ -f "e2e/gnome_$part.py" ] || { echo "there's no check called \"$part\"" >&2; exit 2; }; done
image=bloodshot-gnome:$(echo "$base" | tr ':/' '--')
docker build -q --build-arg "BASE=$base" -t "$image" e2e/gnome-image >/dev/null
docker run --rm "$image" gnome-shell --version
printf '%s\n' "$@" | sort -u | xargs -P "${JOBS:-2}" -I {} "$self" --part "$image" {}
