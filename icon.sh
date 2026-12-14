#!/bin/zsh
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
icons="$tmp/Maccom.iconset"
mkdir -p "$icons"
for size in 16 32 128 256 512; do
    sips -z $size $size Assets/Maccom.png --out "$icons/icon_${size}x${size}.png" >/dev/null
    sips -z $((size*2)) $((size*2)) Assets/Maccom.png --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o Assets/Maccom.icns
