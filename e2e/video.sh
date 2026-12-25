#!/bin/sh
# PipeWire for the hidden session's video, and nothing else. WirePlumber sets every sound card it
# finds to its own default volume, so these two must never see the real ones: /dev/snd is empty
# for them, and the plugins that open sound cards, Bluetooth and cameras aren't there.
set -eu
command -v bwrap >/dev/null || { echo "bwrap is missing: not starting PipeWire without it" >&2; exit 1; }
plugins=$XDG_RUNTIME_DIR/spa; mkdir -p "$plugins"
real=$(dirname "$(find /usr/lib /usr/lib64 -path '*spa-0.2/support/libspa-support.so' 2>/dev/null | head -1)")/..
for p in audioconvert audiomixer control support videoconvert; do [ ! -d "$real/$p" ] || ln -sfn "$(realpath "$real/$p")" "$plugins/$p"; done
hidden() { SPA_PLUGIN_DIR=$plugins exec bwrap --dev-bind / / --tmpfs /dev/snd --tmpfs /run/udev --die-with-parent "$@"; }
[ -z "$(hidden ls -A /dev/snd)" ] || { echo "the sound cards are still in sight" >&2; exit 1; }
hidden pipewire & a=$!; sleep 0.4
hidden wireplumber --profile=main & b=$!
# bwrap goes when its parent does, and that is one of these two and not this shell.
trap 'kill $a $b 2>/dev/null' EXIT; trap 'exit 0' TERM INT HUP
wait
