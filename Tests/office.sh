#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
root=$PWD
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
swiftc -I "$(brew --prefix libarchive)/include" -import-objc-header Sources/Compression/Archive.h -larchive Sources/Compression/Office.swift Sources/Shared/Menu.swift Sources/Compression/Media.swift Sources/Compression/Compress.swift Tests/OfficeTest.swift -o "$temp/check"
cd "$temp"
python3 "$root/Tests/office.py"
./check *.docx *.xlsx *.pptx
python3 "$root/Tests/office.py" verify
