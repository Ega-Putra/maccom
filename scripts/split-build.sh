#!/bin/zsh
# Produce a native build from an already verified universal app.
set -eu
cd "$(dirname "$0")/.."
cpu=${1:-$(uname -m)}
case "$cpu" in
    arm64|x86_64) ;;
    *) echo "Expected arm64 or x86_64" >&2; exit 2 ;;
esac
base=${UNIVERSAL_APP:-Maccom.app}
out=${BUILD_DIR:-build/$cpu}/Maccom.app
codesign --verify --deep --strict --all-architectures "$base"
parts=(MacOS/Maccom PlugIns/MaccomFinder.appex/Contents/MacOS/MaccomFinder Helpers/ffmpeg Helpers/ffprobe Helpers/magick)
for part in "${parts[@]}"; do
    lipo "$base/Contents/$part" -verify_arch arm64 x86_64
done
mkdir -p "${out:h}"
ditto "$base" "$out"
for part in "${parts[@]}"; do
    lipo "$base/Contents/$part" -thin "$cpu" -output "$out/Contents/$part"
done
sign=(-f -s "${SIGN_IDENTITY:--}" --options runtime)
if [[ -n "${SIGN_IDENTITY:-}" ]]; then sign+=(--timestamp); fi
for tool in ffmpeg ffprobe magick; do
    codesign "${sign[@]}" -i "local.maccom.pdf.$tool" "$out/Contents/Helpers/$tool"
done
codesign "${sign[@]}" --entitlements Sources/Finder/sandbox.plist "$out/Contents/PlugIns/MaccomFinder.appex"
codesign "${sign[@]}" "$out"
zsh Tests/check-bundle.sh "$out"
du -sh "$out"
