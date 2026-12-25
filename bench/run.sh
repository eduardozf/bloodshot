#!/bin/sh
# Benchmarks Bloodshot against other tools. Needs what e2e/gnome.sh needs, plus python3-numpy and
# GStreamer's PipeWire plugin. TOOLS holds the rivals' unpacked AppImages; see bench/README.md.
here=$(cd "$(dirname "$0")" && pwd)
BIN=${BIN:-$here/../build/bloodshot}; case $BIN in /*) ;; *) BIN=$PWD/$BIN ;; esac
export BIN TOOLS="${TOOLS:-$HOME/.cache/bloodshot-bench}" LIMIT="${LIMIT:-280}" MONITORS=1 STILL="${STILL-1}" OWN_KEYS="${OWN_KEYS-1}" STEPS="${STEPS:-$here/compare.py}"
exec sh "$here/../e2e/gnome.sh"
