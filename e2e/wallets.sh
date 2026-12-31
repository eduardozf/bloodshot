#!/bin/sh
# Keeps the upload key in the real KWallet and the real KeePassXC, answering their own dialogs. They
# run in containers, away from any wallet of yours. Needs Docker and build/bloodshot.
#   e2e/wallets.sh ubuntu:26.04             both of them, as that Ubuntu has them
#   e2e/wallets.sh ubuntu:24.04 keepassxc   just that one
# Their pictures go to a folder each in OUT, if set.
set -eu
cd "$(dirname "$0")/.."
base=${1:-ubuntu:24.04}; [ $# = 0 ] || shift
[ $# -gt 0 ] || set -- kwallet keepassxc
for part; do [ "$part" = kwallet ] || [ "$part" = keepassxc ] || { echo "there's no check called \"$part\"" >&2; exit 2; }; done
image=bloodshot-wallets:$(echo "$base" | tr ':/' '--')
docker build -q --build-arg "BASE=$base" -t "$image" e2e/wallet-image >/dev/null
logs=$(mktemp -d); name=bloodshot-wallets-$$
# However this ends, nothing stays behind.
trap 'for part; do docker rm -f "$name-$part" >/dev/null 2>&1 || true; done; rm -rf "$logs"' EXIT
trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
for part; do
  # Everything goes in through a pipe, since not every Docker can see every folder.
  (code=0
   tar -c build/bloodshot assets e2e | docker run -i --name "$name-$part" --init -e BIN=/repo/build/bloodshot -e OUT=/tmp/shots "$image" \
     sh -c 'mkdir /repo && tar -x -C /repo && cd /repo && exec timeout 150 runuser -u tester -- sh "e2e/$0.sh"' "$part" > "$logs/$part" 2>&1 || code=$?
   echo $code > "$logs/$part.code"
   [ -z "${OUT:-}" ] || { mkdir -p "$OUT/$part" && docker cp -q "$name-$part:/tmp/shots/." "$OUT/$part"; }) &
done
wait
fails=0
for part; do
  echo "== $part on $base"; grep -E '^(ok|FAIL|with) ' "$logs/$part" || true
  [ "$(cat "$logs/$part.code")" = 0 ] && grep -q '^ok ' "$logs/$part" || { fails=1; echo "   $part did not pass"; grep -vE '^(ok|with) ' "$logs/$part" | tail -40; }
done
exit $fails
