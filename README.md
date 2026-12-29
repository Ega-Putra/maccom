<p align="center">
  <img src="Resources/Assets/Maccom.png" width="124" alt="Maccom folded M icon">
</p>
<h1 align="center">Maccom</h1>
<p align="center"><strong>Compress PDFs, Office files, photos, music and videos right in Finder.</strong><br>
Convert images, audio and video. Keep the original. Everything runs on your Mac.</p>
<p align="center">
  <a href="https://github.com/Ega-Putra/maccom/releases/tag/v1.2.0"><img alt="Download 1.2.0 preview" src="https://img.shields.io/badge/download-1.2.0%20preview-0969DA?style=flat-square"></a>
  <img alt="macOS 14 and later" src="https://img.shields.io/badge/macOS-14%2B-24292F?style=flat-square">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-native-F05138?style=flat-square">
  <a href="LICENSE"><img alt="GPL v3.0" src="https://img.shields.io/badge/license-GPL--3.0-238636?style=flat-square"></a>
</p>
<p align="center"><a href="#download">Download</a> · <a href="#quick-start">Quick start</a> · <a href="#compression-results">Results</a> · <a href="#supported-formats">Formats</a> · <a href="docs/BUILD.md">Build</a> · <a href="docs/README.id.md">Bahasa Indonesia</a></p>

Select a presentation and a video together, right-click, and choose **Compress Files**. Maccom processes each file separately. A PDF stays a PDF, a presentation stays editable, and you can open the results without unpacking a ZIP.

<p align="center">
  <a href="docs/media/maccom-demo.mp4"><img src="docs/images/maccom-demo.gif" width="800" alt="Compressing a sample MP4 in Finder with the High preset, from 39.4 MB to 690 KB"></a><br>
  <a href="docs/media/maccom-demo.mp4">Watch the 11-second demo · MP4 · 1080p</a>
</p>

## Download

**New in 1.2.0** · [Convert PDF ↔ images, merge photos into PDF, export video to GIF/WebP/audio, and convert images to ICO](#convert-a-file).

Choose one installer for **macOS Sonoma 14 or later**. Check **Apple menu → About This Mac** if you're unsure.

| Your Mac | Download v1.2.0 | Installed size |
| --- | --- | ---: |
| Apple M-series chip | [Apple Silicon · 47.8 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/Maccom-1.2.0-apple-silicon-preview.dmg) | 149 MiB |
| Intel processor | [Intel · 60.4 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/Maccom-1.2.0-intel-preview.dmg) | 209 MiB |
| One installer for both | [Universal · 106.0 MiB](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/Maccom-1.2.0-universal-preview.dmg) | 356 MiB |

All three packages include the same features, FFmpeg, FFprobe and ImageMagick. No account, Homebrew installation or first-run download is needed.

> [!IMPORTANT]
> **Preview build.** These DMGs are locally signed and have not been notarized by Apple. macOS may block a downloaded copy. [Build from source](docs/BUILD.md) if you prefer. [SHA-256 checksums](https://github.com/Ega-Putra/maccom/releases/download/v1.2.0/SHA256SUMS) are available for every package.

## Quick start

1. Open the DMG, drag **Maccom** into **Applications**, eject the DMG, then open the installed app.
2. Click **Manage Extensions…** and enable **MaccomFinder** under Finder Extensions. You can also use **Choose Files…** without enabling the extension.
3. In Finder, right-click a file in your home folder. Choose **Compress PDF**, **Compress JPG**, or the matching command for your selection.
4. Look next to the original for `Report - Compressed.pdf`. If that name is taken, Maccom adds a number. If the result would be larger or the same size, it skips the copy.

<p align="center"><img src="docs/images/settings.png" width="540" alt="Maccom settings showing Finder setup, Advanced mode, results, folder permissions and the file picker"></p>

### Convert a file

Right-click a file and open **Convert To** below **Compress**, or click **Convert Files…** in Maccom. For a batch, select files from one row below. The menu offers formats different from all selected extensions.

| Input | Output options |
| --- | --- |
| Images | JPG, JPEG, PNG, WebP, HEIC, AVIF, GIF, TIFF, BMP, JP2, QOI, ICO, PDF |
| Videos | MP4, MOV, M4V, MKV, WebM, AVI, GIF, WebP, MP3, M4A, AAC, WAV, FLAC |
| Audio | MP3, M4A, AAC, WAV, FLAC, AIFF, OGG, Opus, CAF, WMA |
| PDF | PNG, JPG, JPEG, WebP, HEIC, TIFF |

Conversion saves a separate copy such as `Photo - Converted.jpg` even when it grows. Multiple selected images convert into a single multi-page PDF, and multi-page PDFs export one image per page. JPEG uses a white background for transparency. For animations choose GIF or WebP. Video conversion re-encodes the main video and audio tracks and omits subtitles, or extracts the main audio track when converting to an audio format. Turn on **Advanced mode** to pick a quality level in **Convert Files…**. Codec support varies by source.

### Pick a level

Turn on **Advanced mode** to choose a preset in Finder or in the file picker. With it off, one click uses PDFKit's screen optimization for PDFs and Medium for other files.

| Preset | Good for | PDF image target | Office images | Photos | Video |
| --- | --- | ---: | ---: | ---: | ---: |
| Low | Keeping fine detail | 200 dpi | 2,560 px | 3,840 px | 3,840 px |
| Medium | Everyday sharing | 144 dpi | 1,600 px | 2,560 px | 1,920 px |
| High | Small attachments | 90 dpi | 960 px | 1,600 px | 1,280 px |

Pixel values are long-edge limits. High applies more compression and can soften small text in scans. Try Low first for diagrams and fine print.

<p align="center"><img src="docs/images/progress.png" width="400" alt="Maccom compressing Coastline.mp4 at 48 percent"></p>

The progress panel appears for longer jobs. Audio and video progress use the processed duration when available. Other jobs show the current stage and file number. Turn off **Show results after processing** for quiet batches. Errors still appear.

### Compress music

Right-click a song and choose **Compress MP3** (or the matching extension). Select several audio formats together for **Compress Audio**. **Choose Files…** works too. Enable **Advanced mode** to pick a level.

| Level | Stereo target | Mono target |
| --- | ---: | ---: |
| Low | 256 kbps | 128 kbps |
| Medium (one click) | 160 kbps | 80 kbps |
| High | 96 kbps | 48 kbps |

Maccom creates a smaller, lossy listening copy beside your original. For example, `Concert.wav` becomes `Concert - Compressed.m4a`. Actual bitrates depend on the encoder. A file that is already small may be skipped.

Use a single audio track. Surround sound is mixed down to stereo. Tags, artwork and chapters may change or be omitted. Protected files and unsupported codecs can fail.

## Compression results

One run on Apple Silicon with generated test files. Sizes use decimal KB and MB. The percentages compare **Medium** with the original.

| Test file | Original | Low | Medium | High | Saved |
| --- | ---: | ---: | ---: | ---: | ---: |
| Image-heavy PDF | 12.02 MB | 2.03 MB | 841 KB | 222 KB | **93.0%** |
| Word · DOCX | 4.54 MB | 2.97 MB | 826 KB | 155 KB | **81.8%** |
| Excel · XLSX | 4.88 MB | 3.53 MB | 1.27 MB | 424 KB | **74.1%** |
| PowerPoint · PPTX | 4.53 MB | 2.96 MB | 821 KB | 151 KB | **81.9%** |
| JPEG | 768 KB | 163 KB | 91 KB | 50 KB | **88.2%** |
| Transparent PNG | 1.11 MB | Skipped | 198 KB | 179 KB | **82.1%** |
| Animated GIF | 127 KB | 87 KB | 67 KB | 52 KB | **47.1%** |
| Stereo WAV → M4A · 5 seconds | 960 KB | 161 KB | 102 KB | 62 KB | **89.4%** |
| MP4 with audio | 1.72 MB | 883 KB | 565 KB | 259 KB | **67.2%** |

The Office examples contain a large embedded image. The PDF contains random pixels and selectable text. These files give compression plenty of room to work. A **9,344-byte text-only PDF** did not shrink in one-click mode, so Maccom left it alone. Already optimized photos and videos may see little improvement.

[Raw measurements](docs/benchmarks.csv) · [Fixtures and reproduction steps](docs/BUILD.md#reproduce-the-comparisons)

## Supported formats

| Input | What happens |
| --- | --- |
| PDF | Optimizes embedded images. Keeps the PDF container. Encrypted PDFs are skipped. |
| Word, Excel, PowerPoint | Repackages modern Office files and optimizes embedded JPEG and PNG images. Supports DOCX, XLSX, XLSB, PPTX and related templates, slideshows and macro-enabled variants. |
| JPEG, PNG, WebP, GIF, APNG, HEIC, AVIF, TIFF | Keeps the format where supported. May resize images or reduce palette and quality. |
| RAW, PSD, icons, SVG | Supported camera previews become JPEG. Layered images and icons can become flattened PNG files. SVG becomes SVGZ. |
| MP3, AAC, M4A, M4B, OGG, OGA, Opus | Keeps the extension. M4A and M4B use AAC, OGG and OGA use Vorbis. |
| WAV, FLAC, AIFF, CAF, WMA, ALAC, APE, AMR, WavPack and other supported audio | Saves an AAC-encoded M4A copy. |
| MP4, MOV, M4V, MKV, WebM, AVI | Keeps the container and re-encodes the main video and audio. Other supported containers such as WMV, FLV and MPEG become MP4. |

See the [complete extension list](Sources/Shared/Menu.swift). Decoding also depends on the codec and file contents. Legacy DOC, XLS and PPT files are unsupported.

Keep originals for digital signatures, print, forms, layered artwork, HDR and multi-track media. Re-encoding can change metadata, audio, transparency, subtitles or extra tracks. Maccom skips Office packages with XML signatures and does not execute embedded macros.

## Privacy and system behavior

- Compression runs locally, including temporary work files. Maccom has no account, analytics or upload service.
- **Folder access** checks Downloads, Documents and Desktop individually. You can check all three in sequence. macOS decides which permission dialogs appear. Full Disk Access is unnecessary.
- Opening settings shows Maccom in the Dock. Finder jobs run without a Dock icon. When settings are closed, Maccom quits after queued jobs and result dialogs finish. macOS manages the Finder extension separately.
- The interface follows your Mac's preferred language. English and Indonesian are available.

## Troubleshooting

**Missing Finder menu?** Keep one installed copy, open it from Applications and check that the extension is enabled. Test a single supported file under `/Users`. A selection with unsupported items hides the command. Use **Choose Files…** for other locations.

**No output?** Enable the results dialog and retry. Check available disk space and folder permissions in **System Settings → Privacy & Security → Files & Folders**. For Office, the processing limits are 512 MiB per package, 256 MiB per part and 1 GiB total expanded content.

**Want to remove Maccom?** Disable MaccomFinder, quit the app and move Maccom from Applications to Trash. Copies already saved in your folders stay there.

## Contributing

[Build and test Maccom](docs/BUILD.md) or [report a problem](https://github.com/Ega-Putra/maccom/issues/new). Include the macOS version, chip, file type, preset and what happened. A small synthetic example helps. Keep private documents and personal paths out of public issues.

If Maccom helped you fit an attachment under a size limit, a star helps other Mac users find it.

## License

Maccom source is licensed under [GNU GPL v3.0 only](LICENSE). The bundled command-line tools and their dependencies retain their respective licenses. See [third-party notices](Vendor/Licenses), [media sources and build recipes](Vendor/SOURCES.md) and the [release assets](https://github.com/Ega-Putra/maccom/releases/tag/v1.2.0).
