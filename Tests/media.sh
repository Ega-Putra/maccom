#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
app="$temp/Media Test.app"
mkdir -p "$app/Contents/MacOS"
cp -R Maccom.app/Contents/Helpers "$app/Contents/"
cp Maccom.app/Contents/Info.plist "$app/Contents/"
swiftc -I "$(brew --prefix libarchive)/include" -import-objc-header Sources/Compression/Archive.h -larchive Sources/Compression/Office.swift Sources/Shared/Menu.swift Sources/Compression/Media.swift Sources/Compression/Compress.swift Tests/MediaTest.swift Tests/Conversion.swift -o "$app/Contents/MacOS/Maccom"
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

# A stereo source with enough detail for all three levels to save space.
ffmpeg -v error -f lavfi -i anoisesrc=duration=5:seed=42 -ac 2 -c:a pcm_s16le music.wav
ffmpeg -v error -i music.wav -b:a 320k song.MP3
ffmpeg -v error -i music.wav album.flac
ffmpeg -v error -i music.wav -c:a aac -b:a 300k track.m4a
ffmpeg -v error -i music.wav -c:a libopus -b:a 320k voice.opus
ffmpeg -v error -i music.wav -c:a libvorbis -q:a 10 sound.ogg
PATH=/usr/bin:/bin "$app/Contents/MacOS/Maccom" music.wav song.MP3 album.flac track.m4a voice.opus sound.ogg
for file in music.m4a song.MP3 album.m4a track.m4a voice.opus sound.ogg; do
    previous=99999999
    for suffix in '' ' 2' ' 3'; do
        copy="${file:r} - Compressed$suffix.${file:e}"
        ffmpeg -v error -xerror -i "$copy" -f null -
        size=$(stat -f %z "$copy")
        (( size < previous ))
        previous=$size
    done
done
ffmpeg -v error -i music.wav -ac 1 -c:a libvorbis -q:a 10 mono.ogg
PATH=/usr/bin:/bin "$app/Contents/MacOS/Maccom" mono.ogg
[[ $(ffprobe -v error -show_entries stream=channels -of csv=p=0 'mono - Compressed.ogg') == 1 ]]
ffmpeg -v error -i test.mp4 -c copy clip.mov
magick photo.jpg sample.pdf
PATH=/usr/bin:/bin "$app/Contents/MacOS/Maccom" --convert photo.jpg alpha.png music.wav song.MP3 test.mp4 clip.mov sample.pdf
for copy in *' - Converted.'*; do
    case "$copy" in
        *.jpg|*.jpeg|*.png|*.webp|*.heic|*.avif|*.gif|*.tiff|*.bmp|*.jp2|*.qoi|*.ico) magick identify -quiet "$copy" > /dev/null ;;
        *.pdf) test -s "$copy" ;;
        *) ffmpeg -v error -xerror -i "$copy" -f null - ;;
    esac
done
