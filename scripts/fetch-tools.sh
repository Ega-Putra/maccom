#!/bin/zsh
# Download the original vendor payloads without installing them system-wide.
set -euo pipefail
cd "$(dirname "$0")/.."
if shasum -a 256 -c Vendor/checksums.sha256 >/dev/null 2>&1; then
    echo "Media tools are already verified."
    exit 0
fi
tmp=$(mktemp -d)
mount="$tmp/disk"
mkdir "$mount"
cleanup() {
    if [[ -f "$mount/magick" ]]; then hdiutil detach "$mount" || return; fi
    /bin/rm -rf "$tmp"
}
trap cleanup EXIT
fetch() {
    curl -fLSs --retry 3 --proto '=https' --proto-redir '=https' "$1" -o "$tmp/$2"
    echo "$3  $tmp/$2" | shasum -a 256 -c -
}
while read -r digest archive; do
    [[ -n "$digest" ]] || continue
    if [[ "$archive" == *.pkg ]]; then
        cpu=${archive%%/*}
        tool=${archive:t:r}
        pkg="$cpu-$tool.pkg"
        fetch "https://ffmpeg.martin-riedl.de/download/macos/$archive" "$pkg" "$digest"
        pkgutil --check-signature "$tmp/$pkg"
        pkgutil --expand-full "$tmp/$pkg" "$tmp/$cpu-$tool"
    else
        fetch "https://mendelson.org/$archive" "$archive" "$digest"
        hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$tmp/$archive"
        codesign --verify --strict --all-architectures "$mount/magick"
        cp "$mount/magick" "$tmp/magick"
        hdiutil detach "$mount"
    fi
done < Vendor/archives.sha256
for tool in ffmpeg ffprobe; do
    lipo -create "$tmp/arm64-$tool/Payload/$tool" "$tmp/amd64-$tool/Payload/$tool" -output "$tmp/$tool"
done
mkdir -p Vendor/Tools
for name in magick ffmpeg ffprobe; do
    cp "$tmp/$name" "Vendor/Tools/$name"
    chmod 755 "Vendor/Tools/$name"
done
shasum -a 256 -c Vendor/checksums.sha256
