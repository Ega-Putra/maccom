#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
root=$PWD
temp=$(mktemp -d)
swiftc -I "$(brew --prefix libarchive)/include" -import-objc-header Archive.h -larchive Office.swift Menu.swift Media.swift Compress.swift Tests/OfficeTest.swift -o "$temp/check"
cd "$temp"
python3 "$root/Tests/office.py"
./check *.docx *.xlsx *.pptx
python3 "$root/Tests/office.py" verify
