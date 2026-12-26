#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist/art dist/Puppy.iconset dist/frames
cat Sources/Puppy.swift Sources/Portrait.swift script/art.swift > dist/art/main.swift
swiftc -O dist/art/main.swift -o dist/art/preview
dist/art/preview --motion
iconutil -c icns dist/Puppy.iconset -o Puppy.icns
ffmpeg -loglevel error -y -framerate 25 -i dist/frames/%d.png -frames:v 150 \
  -filter_complex 'split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer' -loop 0 追球与等球.gif
