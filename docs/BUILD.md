# Building Maccom

The DMGs include the media tools. These instructions are for contributors building the app from source.

## Requirements

- macOS 14 or newer, Xcode Command Line Tools with Swift 6.2 or compatible, and the macOS SDK.
- Homebrew's libarchive headers. Only the system libarchive is linked at runtime.
- An internet connection for the initial media tool download. Keep about 2 GiB free for packages and temporary files.

```sh
git clone https://github.com/Ega-Putra/maccom.git
cd maccom
brew install libarchive
zsh scripts/fetch-tools.sh
zsh scripts/build.sh
open Maccom.app
```

[fetch-tools.sh](../scripts/fetch-tools.sh) checks the [pinned hashes](../Vendor/archives.sha256), expands the packages without installing them, mounts the ImageMagick disk image read-only and assembles both CPU slices. It checks the resulting executables against [the tool hashes](../Vendor/checksums.sha256). If a download fails, check the vendor URLs. Avoid substituting an unknown build or disabling the checks.

The app and extension share one bundle identifier family with the packaged build. Keep only one active copy. Launch the app once and enable MaccomFinder. Locally signed builds may prompt for folder permission again after a rebuild.

## Reproduce the comparisons

Use a fresh test directory and the English localization. The test fixtures are synthetic. Random pixels and encoder versions can change sizes between runs. [Recorded bytes](benchmarks.csv) come from an Apple Silicon Mac. Each preset starts from the same original. A skipped result counts as the original size. Savings are 100 × (original − output) / original.

```sh
zsh Tests/check-bundle.sh
zsh Tests/media.sh
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install Pillow python-docx openpyxl python-pptx
zsh Tests/office.sh
```

The media test creates a JPEG, transparent PNG, two-frame GIF, and two-second 1280×720 video with a sine wave. It checks file sizes, unchanged originals, GIF frames, PNG alpha and the audio stream. The Office test builds a Word document, an Excel workbook with a formula, and a presentation. It reopens each output and checks the non-media parts byte for byte. Suffixes 1, 2 and 3 correspond to Low, Medium and High, with no number on the first output.

For PDF tests, run the following from the repository root in zsh.

```sh
work=$(mktemp -d)
common=(-I "$(brew --prefix libarchive)/include" -import-objc-header Sources/Compression/Archive.h -larchive Sources/Compression/Office.swift Sources/Shared/Menu.swift Sources/Compression/Media.swift Sources/Compression/Compress.swift)
swiftc "$common[@]" Tests/PDFTest.swift -o "$work/pdf"
"$work/pdf" | tee "$work/results"
swiftc "$common[@]" Tests/PDFLevels.swift -o "$work/levels"
"$work/levels" "$(awk '/Test-true.pdf/{print $1}' "$work/results")"
swiftc -parse-as-library Tests/Localization.swift -o "$work/locales"
"$work/locales" "$PWD/Maccom.app"
```

The PDF fixture draws a 2,000 × 2,000 RGB noise image and selectable text onto a 500-point square page. The control has only text. The first command checks one-click compression, text extraction, original preservation and output name collisions. The second measures the three explicit presets.

## Package and verify

```sh
zsh scripts/package.sh Maccom.app
for cpu in arm64 x86_64; do
  zsh scripts/split-build.sh "$cpu"
  zsh scripts/package.sh "build/$cpu/Maccom.app"
done
```

The split script extracts the requested architecture from the application, Finder extension and three media tools. It re-signs each component and runs the bundle checks. Use `zsh scripts/icon.sh` only when replacing the icon artwork.

The default signature is ad hoc. For public notarized builds, set `SIGN_IDENTITY` to a valid Developer ID Application identity before building and packaging. Complete [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution), staple the ticket and regenerate checksums before publishing. Include the [media sources](../Vendor/SOURCES.md) alongside the installers.

## Code map

| File | Responsibility |
| --- | --- |
| [Finder.swift](../Sources/Finder/Finder.swift), [Menu.swift](../Sources/Shared/Menu.swift) | Finder selection, menu commands, request handoff and supported extensions |
| [main.swift](../Sources/App/main.swift), [Settings.swift](../Sources/App/Settings.swift) | App lifecycle, file picker, queue and results |
| [Compress.swift](../Sources/Compression/Compress.swift) | PDF compression and output naming |
| [Office.swift](../Sources/Compression/Office.swift) | Package processing and embedded images |
| [Media.swift](../Sources/Compression/Media.swift) | Image and video processing, progress and validation |
| [Resources](../Resources) | English and Indonesian strings |
