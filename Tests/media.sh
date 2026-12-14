#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
app="$temp/Media Test.app"
mkdir -p "$app/Contents/MacOS"
cp -R Maccom.app/Contents/Helpers "$app/Contents/"
cp Maccom.app/Contents/Info.plist "$app/Contents/"
swiftc -I "$(brew --prefix libarchive)/include" -import-objc-header Sources/Compression/Archive.h -larchive Sources/Compression/Office.swift Sources/Shared/Menu.swift Sources/Compression/Media.swift Sources/Compression/Compress.swift Tests/MediaTest.swift -o "$app/Contents/MacOS/Maccom"
export PATH="$app/Contents/Helpers:/usr/bin:/bin"
cd "$temp"
ffmpeg -v error -f lavfi -i testsrc2=size=1280x720:rate=24 -f lavfi -i sine=frequency=400 -t 2 -c:v libx264 -crf 8 -c:a aac test.mp4
magick -size 900x600 plasma:fractal -quality 99 photo.jpg
magick photo.jpg -alpha set -channel Alpha -evaluate set 60% alpha.png
magick photo.jpg -resize 400x400 -delay 20 \( +clone -negate \) -loop 0 anim.gif
PATH=/usr/bin:/bin "$app/Contents/MacOS/Maccom" test.mp4 photo.jpg anim.gif alpha.png
[[ $(magick identify -format '%n' 'anim - Compressed.gif') == 22 ]]
[[ $(magick identify -format '%[channels]' 'alpha - Compressed 2.png') == *srgba* ]]
[[ $(ffprobe -v error -select_streams a -show_entries stream=codec_type -of csv=p=0 'test - Compressed 2.mp4') == audio ]]
