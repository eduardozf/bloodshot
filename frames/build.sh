#!/bin/sh
# Builds bloodshot-frame. PipeWire's library is enough: its development files aren't needed.
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
blood build frames.main --release -o build/bloodshot-frame
