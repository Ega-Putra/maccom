#!/bin/zsh
set -eu
app=${1:-Maccom.app}
export PATH=/usr/bin:/bin
codesign --verify --deep --strict --all-architectures "$app"
archs=$(lipo -archs "$app/Contents/MacOS/Maccom")
[[ $(lipo -archs "$app/Contents/PlugIns/MaccomFinder.appex/Contents/MacOS/MaccomFinder") == "$archs" ]]
for name in ffmpeg ffprobe magick; do
    exe="$app/Contents/Helpers/$name"
    [[ $(lipo -archs "$exe") == "$archs" ]]
    codesign --verify --strict --all-architectures "$exe"
    deps=$(otool -arch all -L "$exe")
    if print -r -- "$deps" | grep -E '^[[:space:]]' | grep -vE '^[[:space:]]+(/usr/lib/|/System/Library/)'; then
        echo "Unexpected non-system dependency in $name" >&2
        exit 1
    fi
    if [[ "$archs" == *"$(uname -m)"* ]]; then
        "$exe" -version > /dev/null
    fi
    echo "$name OK"
done
