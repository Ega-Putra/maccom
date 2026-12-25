#!/bin/zsh
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
mkdir -p dist
app=${1:-Maccom.app}
zsh Tests/check-bundle.sh "$app"
case "$(lipo -archs "$app/Contents/MacOS/Maccom")" in
    arm64) variant=apple-silicon; label="Apple silicon (M series)" ;;
    x86_64) variant=intel; label="Intel" ;;
    *" "*) variant=universal; label="Apple silicon \& Intel" ;;
    *) exit 1 ;;
esac
for tool in ffmpeg ffprobe magick; do
    test -x "$app/Contents/Helpers/$tool"
done
ditto "$app" "$stage/Maccom.app"
sed "1s/Apple silicon .* Intel/$label/" docs/Install.txt > "$stage/Install.txt"
cp -R Vendor/Licenses "$stage/"
ln -s /Applications "$stage/Applications"
name=Maccom-1.1.0-${variant}-preview
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign -dv --verbose=4 "$app" 2>&1 | grep -F "Authority=Developer ID Application:"
    name=Maccom-1.1.0-${variant}
fi
dmg="dist/$name.dmg"
hdiutil create -ov -volname "Maccom" -srcfolder "$stage" -format ULMO -fs HFS+ "$dmg"
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --timestamp -s "$SIGN_IDENTITY" "$dmg"
fi
hdiutil verify "$dmg"
shasum -a 256 "$dmg" > "$dmg.sha256"
