## Maccom 1.1.0 · Public preview

Right-click a file in Finder to compress music or convert images, video and audio. Both features run locally with the included media tools.

- **Convert To** offers 27 output formats across three categories. Try PNG to JPG, MP4 to MOV or WAV to MP3. Select files of one kind to convert a batch.
- **Compress Audio** uses Medium by default. Enable Advanced mode for Low, Medium and High.
- **Convert Files…** in Maccom also works without the Finder extension.

Maccom keeps originals. Conversion saves a copy even if it grows. Compression saves only smaller copies. Lossy encoding can reduce quality. Video conversion omits subtitles.

### Choose one DMG

| Mac | Download | Installed |
| --- | --- | --- |
| Apple Silicon (M series) | [Apple Silicon · 47.8 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.1.0/Maccom-1.1.0-apple-silicon-preview.dmg) | 149 MiB |
| Intel | [Intel · 60.5 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.1.0/Maccom-1.1.0-intel-preview.dmg) | 209 MiB |
| Both architectures | [Universal · 105.8 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.1.0/Maccom-1.1.0-universal-preview.dmg) | 356 MiB |

Requires macOS 14+. Drag Maccom into Applications, eject the DMG and open the installed app. Click **Manage Extensions…** to enable **MaccomFinder**, or use **Choose Files…**. No separate installation of media tools is required.

**Preview limitation** — The builds are locally signed and have not been notarized by Apple. macOS may block downloaded copies. Tested on Apple Silicon. Intel media tools were checked under Rosetta. Physical Intel hardware was unavailable.

### Verify the download

Download SHA256SUMS beside the DMG. In that folder, run the following command for the Apple Silicon build, replacing the filename for other versions.

```sh
grep '  Maccom-1.1.0-apple-silicon-preview.dmg$' SHA256SUMS | shasum -a 256 -c -
```

### Sources and licenses

[Maccom source at v1.1.0](https://github.com/Ega-Putra/maccom/tree/v1.1.0) · [GPL-3.0-only](https://github.com/Ega-Putra/maccom/blob/v1.1.0/LICENSE) · [Build instructions](https://github.com/Ega-Putra/maccom/blob/v1.1.0/docs/BUILD.md)

The separate [media source archive](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-media-sources.tar) contains FFmpeg 9.1, ImageMagick 7.1.2-11, dependency sources and upstream build scripts. See [source provenance and version notes](https://github.com/Ega-Putra/maccom/blob/v1.1.0/Vendor/SOURCES.md). It is not needed to install the app.
