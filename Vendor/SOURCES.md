# Media source archive

[Download the source archive for v1.1.0](https://github.com/Ega-Putra/maccom/releases/download/v1.0.1/Maccom-1.0.1-media-sources.tar). The archive is separate from the installers. Its contents are for inspection and development. Maccom does not download them at runtime.

| Program | Upstream code | Build inputs |
| --- | --- | --- |
| FFmpeg and FFprobe 9.1 | [FFmpeg release](https://ffmpeg.org/releases/ffmpeg-9.1.tar.bz2) | [Martin Riedl build scripts](https://git.martin-riedl.de/ffmpeg/build-script/commit/78d7b7d9ff77fe8442c727636c0386a8a23b6adf) |
| ImageMagick 7.1.2-11 | [ImageMagick release](https://github.com/ImageMagick/ImageMagick/tree/7.1.2-11) | [Edward Mendelson's standalone build](https://mendelson.org/imagemagick.html) |

The archive contains the two upstream source distributions, the published build scripts, library sources in `sources/`, a URL manifest, checksums, and license notices. Extract the tar file, then check its contents with `shasum -a 256 -c SHA256SUMS` from the extraction directory. Each component retains its own license. The FFmpeg configuration includes GPL components, including x264 and x265. See [the build configuration](Licenses/Media.txt) and [GPL v3](Licenses/GPL-3.0.txt).

The application runs these tools as separate processes. [fetch-tools.sh](../scripts/fetch-tools.sh) documents the extraction of the vendor executables. [build.sh](../scripts/build.sh) signs them and [split-build.sh](../scripts/split-build.sh) selects one architecture for smaller packages. The original vendor payloads are identified by [archive hashes](archives.sha256) and the combined executables by [tool hashes](checksums.sha256).

The dependency sources follow the versions named by the upstream build recipes. Some upstream recipes use moving branches, including x264 and the ImageMagick build's x265. Those snapshots are included, but their exact revisions in the vendor binaries have not been independently confirmed. The archives do not establish a byte-for-byte reproducible build. Please report missing sources or broken links in this repository's issue tracker.
