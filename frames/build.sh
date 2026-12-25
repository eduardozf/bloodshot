#!/bin/sh
# Builds bloodshot-frame. PipeWire's library is enough: its development files aren't needed.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build frames/lib
lib=$(ldconfig -p | sed -n 's/.*libpipewire-0\.3\.so\.0 .*x86-64.*=> //p' | head -1)
[ -n "$lib" ] || lib=$(ldconfig -p | sed -n 's/.*libpipewire-0\.3\.so\.0 .*=> //p' | head -1)
[ -n "$lib" ] || { echo "PipeWire isn't installed" >&2; exit 1; }
rm -f frames/lib/libpipewire-0.3.so
echo "INPUT($lib)" > frames/lib/libpipewire-0.3.so
blood build frames.main --release -o build/bloodshot-frame
