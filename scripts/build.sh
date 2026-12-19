#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
shasum -a 256 -c Vendor/checksums.sha256
app=${BUILD_DIR:-.}/Maccom.app
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ext=$app/Contents/PlugIns/MaccomFinder.appex
mkdir -p $app/Contents/{MacOS,Resources} $ext/Contents/{MacOS,Resources}
cp Resources/Assets/Maccom.icns $app/Contents/Resources/
for lang in en id; do
    mkdir -p "$ext/Contents/Resources/$lang.lproj"
    cp -R Resources/$lang.lproj "$app/Contents/Resources/"
    cp Resources/$lang.lproj/Localizable.strings "$ext/Contents/Resources/$lang.lproj/"
done
function metadata {
cat > "$1/Contents/Info.plist" <<PLIST
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.maccom.pdf$2</string>
<key>CFBundleExecutable</key><string>$3</string>
<key>CFBundleName</key><string>$3</string>
<key>CFBundlePackageType</key><string>$4</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleShortVersionString</key><string>1.0.1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
$5
</dict></plist>
PLIST
plutil -lint "$1/Contents/Info.plist"
}
metadata $app "" Maccom APPL '<key>CFBundleIconFile</key><string>Maccom.icns</string><key>UTExportedTypeDeclarations</key><array><dict><key>UTTypeIdentifier</key><string>local.maccom.pdf.request</string><key>UTTypeConformsTo</key><array><string>public.data</string></array><key>UTTypeTagSpecification</key><dict><key>public.filename-extension</key><array><string>maccompreset</string></array></dict></dict></array><key>NSDownloadsFolderUsageDescription</key><string>Maccom reads selected files and saves smaller copies in the same folder.</string><key>NSDesktopFolderUsageDescription</key><string>Maccom reads selected files and saves smaller copies in the same folder.</string><key>NSDocumentsFolderUsageDescription</key><string>Maccom reads selected files and saves smaller copies in the same folder.</string><key>LSUIElement</key><true/><key>CFBundleDocumentTypes</key><array><dict><key>CFBundleTypeRole</key><string>Viewer</string><key>LSHandlerRank</key><string>Alternate</string><key>LSItemContentTypes</key><array><string>com.adobe.pdf</string><string>local.maccom.pdf.request</string></array></dict></array>
'
metadata $ext .finder MaccomFinder XPC! '<key>NSExtension</key><dict><key>NSExtensionPointIdentifier</key><string>com.apple.FinderSync</string><key>NSExtensionPrincipalClass</key><string>MaccomFinder</string></dict>'
export MACOSX_DEPLOYMENT_TARGET=14.0
export CLANG_MODULE_CACHE_PATH=${CLANG_MODULE_CACHE_PATH:-"$tmp/modules"}
for cpu in arm64 x86_64; do
    swiftc -target $cpu-apple-macos14.0 -O -I "$(brew --prefix libarchive)/include" -import-objc-header Sources/Compression/Archive.h -larchive Sources/Compression/Office.swift Sources/Shared/Menu.swift Sources/Compression/Media.swift Sources/Compression/Compress.swift Sources/App/FolderAccess.swift Sources/App/CompressionProgress.swift Sources/App/Settings.swift Sources/App/main.swift -o "$tmp/Maccom-$cpu"
    swiftc -target $cpu-apple-macos14.0 -O -application-extension -parse-as-library Sources/Shared/Menu.swift Sources/Finder/Finder.swift -Xlinker -e -Xlinker _NSExtensionMain -o "$tmp/Finder-$cpu"
done
lipo -create "$tmp"/Maccom-* -output "$app/Contents/MacOS/Maccom"
lipo -create "$tmp"/Finder-* -output "$ext/Contents/MacOS/MaccomFinder"
sign=(-f -s "${SIGN_IDENTITY:--}" --options runtime)
if [[ -n "${SIGN_IDENTITY:-}" ]]; then sign+=(--timestamp); fi
mkdir -p "$app/Contents/Helpers" "$app/Contents/Resources/Licenses"
cp Vendor/Licenses/*.txt "$app/Contents/Resources/Licenses/"
for tool in ffmpeg ffprobe magick; do
    binary="$app/Contents/Helpers/$tool"
    cp "Vendor/Tools/$tool" "$binary"
    chmod 755 "$binary"
    lipo "$binary" -verify_arch arm64 x86_64
    codesign "${sign[@]}" -i "local.maccom.pdf.$tool" "$binary"
done
codesign "${sign[@]}" --entitlements Sources/Finder/sandbox.plist $ext
codesign "${sign[@]}" $app
codesign --verify --deep --strict $app
