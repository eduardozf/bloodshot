#!/bin/sh
# The installed verifier checks real Ed25519 signatures in app/verify.blood's tests.
# For the throwaway releases in these two suites, stand in for its command line.
set -eu
[ "$#" = 3 ] && [ "$1" = --verify-update ] || exit 1
{ echo "bloodshot v$2"; wc -c < "$3"; sha256sum "$3"; } | cmp -s - "$3.sig"
