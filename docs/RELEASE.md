## Maccom 1.0.1 · Public preview

Compress images, videos, PDFs and modern Office documents from a Finder context menu. Maccom works locally and saves a separate copy only if it is smaller. Includes English and Indonesian UI, three compression levels, batch processing and progress for longer jobs.

### Choose one DMG

| Mac | Download | Installed |
| --- | --- | --- |
| Apple Silicon (M series) | [Apple Silicon · 48 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-apple-silicon-preview.dmg) | 149 MiB |
| Intel | [Intel · 61 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-intel-preview.dmg) | 209 MiB |
| Both architectures | [Universal · 149 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-universal-preview.dmg) | 356 MiB |

Requires macOS 14+. Drag Maccom into Applications, eject the DMG and open the installed app. Click **Manage Extensions…** to enable **MaccomFinder**, or use **Choose Files…**. No separate installation of media tools is required.

**Preview limitation** — The builds are locally signed and have not been notarized by Apple. macOS may block downloaded copies. Tested on Apple Silicon. Intel media tools were smoke-tested under Rosetta, without testing on physical Intel hardware.

### Verify the download

Download SHA256SUMS beside the DMG. In that folder, run the following command for the Apple Silicon build, replacing the filename for other versions.

```sh
grep '  Maccom-1.0.1-apple-silicon-preview.dmg$' SHA256SUMS | shasum -a 256 -c -
```

### Sources and licenses

[Maccom source at v1.0.1](https://github.com/Ega-Putra/maccom/tree/v1.0.1) · [GPL-3.0-only](https://github.com/Ega-Putra/maccom/blob/v1.0.1/LICENSE) · [Build instructions](https://github.com/Ega-Putra/maccom/blob/v1.0.1/docs/BUILD.md)

The separate [media source archive](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-media-sources.tar) contains FFmpeg 9.1, ImageMagick 7.1.2-11, dependency sources and upstream build scripts. See [source provenance and version notes](https://github.com/Ega-Putra/maccom/blob/v1.0.1/Vendor/SOURCES.md). It is not needed to install the app.
