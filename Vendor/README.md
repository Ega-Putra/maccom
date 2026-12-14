# Maccom media binaries

Run `zsh scripts/fetch-tools.sh` from the project root to populate the ignored Tools directory. No download occurs during installation or compression. Verify with `shasum -a 256 -c Vendor/checksums.sha256` from the project root. The build signs copies inside Contents/Helpers, keeping the vendor files unchanged.

FFmpeg and FFprobe come from the signed, notarized Martin Riedl packages. The packages were expanded using pkgutil without installing them. The two Payload executables for each tool were combined with `lipo -create`. The standalone ImageMagick binary was copied from the read-only disk image after verifying the Developer ID signature of both slices. See Licenses/Media.txt for source locations.

Archive SHA-256 values

```
b1d2cba8469887fde1673baa0c5de88aba412b38195b2f0789a7c8288bed7c03  amd64/1795212433_9.1/ffmpeg.pkg
c9a743e88556376bc16b68b2bb4d7225465b26dbf3223ee6d8bb3257066be66d  amd64/1795212433_9.1/ffprobe.pkg
fe2276e7a40a1e91d45bac8cad8eb506c422e3c56c9907a9ad6587bf215cfb7b  arm64/1795207104_9.1/ffmpeg.pkg
0d792417bff6bfacf21c553a86c393386ad77d46874ec3c2b1f26db9ccf719d6  arm64/1795207104_9.1/ffprobe.pkg
9d5e41c8be147723408f54a316418ea347bdd97bfdc3f72182da86315f148ebe  ImageMagick-7.1.2-11.dmg
```

Keep these large executables out of Git. On updates, verify signatures, hashes, minimum OS, CPU slices and library paths, refresh the license materials and run Tests/media.sh.
