## Maccom 1.2.0 · Public preview

Expanded format conversion right from Finder and **Convert Files…**, all running locally with no extra downloads.

- **PDF ↔ Images** — Export PDF pages to PNG, JPG, JPEG, WebP, HEIC or TIFF (one image per page, respecting page rotation). Convert a single image to PDF, or select multiple images to merge them into one multi-page PDF.
- **Video → GIF, WebP & Audio** — Export animated GIF/WebP clips from videos, or extract the main audio track directly to MP3, M4A, AAC, WAV or FLAC.
- **Image → ICO** — Create Windows/favicon `.ico` files (resized proportionally up to 256 px).
- **Quality picker for conversions** — With **Advanced mode** enabled, choose Low (highest detail, default), Medium or High directly inside **Convert Files…**.
- **Cleaner Finder menu** — Deduplicated **Convert To** format list across overlapping categories.

Maccom keeps originals. Conversion saves a copy even if it grows. Compression saves only smaller copies. Lossy encoding can reduce quality. Video conversion omits subtitles.

### Choose one DMG

| Mac | Download | Installed |
| --- | --- | --- |
| Apple Silicon (M series) | [Apple Silicon · 47.8 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/Maccom-1.2.0-apple-silicon-preview.dmg) | 149 MiB |
| Intel | [Intel · 60.4 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/Maccom-1.2.0-intel-preview.dmg) | 209 MiB |
| Both architectures | [Universal · 106.0 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/Maccom-1.2.0-universal-preview.dmg) | 356 MiB |

Requires macOS 14+. Drag Maccom into Applications, eject the DMG and open the installed app. Click **Manage Extensions…** to enable **MaccomFinder**, or use **Choose Files…**. No separate installation of media tools is required.

**Preview limitation** — The builds are locally signed and have not been notarized by Apple. macOS may block downloaded copies. Tested on Apple Silicon. Intel media tools were checked under Rosetta. Physical Intel hardware was unavailable.

### Verify the download

Download SHA256SUMS beside the DMG. In that folder, run the following command for the Apple Silicon build, replacing the filename for other versions.

```sh
grep '  Maccom-1.2.0-apple-silicon-preview.dmg$' SHA256SUMS | shasum -a 256 -c -
```

### Sources and licenses

[Maccom source at v1.2.0](https://github.com/Ega-Putra/maccom/tree/v1.2.0) · [GPL-3.0-only](https://github.com/Ega-Putra/maccom/blob/v1.2.0/LICENSE) · [Build instructions](https://github.com/Ega-Putra/maccom/blob/v1.2.0/docs/BUILD.md)

The separate [media source archive](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-media-sources.tar) contains FFmpeg 9.1, ImageMagick 7.1.2-11, dependency sources and upstream build scripts. See [source provenance and version notes](https://github.com/Ega-Putra/maccom/blob/v1.2.0/Vendor/SOURCES.md). It is not needed to install the app.
