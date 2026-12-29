import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Media {
    struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }

    let progress: ProgressHandler
    let level: Level
    let folder: URL
    let source: URL
    var targetFormat: String?
    var ext: String { source.pathExtension.lowercased() }
    var imageSize: Int { level == .low ? 3840 : level == .medium ? 2560 : 1600 }
    var quality: Int { level == .low ? 88 : level == .medium ? 74 : 52 }
    var convertQuality: Int { level == .low ? 94 : level == .medium ? 82 : 65 }

    static func compress(_ url: URL, level: Level, target: String? = nil, progress: @escaping ProgressHandler) throws -> Compression {
        if let target {
            guard Documents.targets(for: [url]).contains(target) else { throw Failure(L("Unsupported conversion.")) }
            progress(L("Converting…"), nil)
        }
        let fm = FileManager.default
        let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard info.isRegularFile == true, let original = info.fileSize, original > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: folder) }
        let job = Media(progress: progress, level: level, folder: folder, source: url, targetFormat: target)
        let out: URL
        if Documents.audio.contains(job.ext) {
            out = try job.audio()
        } else if Documents.videos.contains(job.ext) {
            if let target, Documents.audioTargets.contains(target) {
                out = try job.extractAudio(to: target)
            } else {
                out = try job.video()
            }
        } else if target == "pdf" {
            out = try job.imageToPDF()
        } else {
            out = try target.map { try job.convertImage(to: $0) } ?? job.image()
        }
        let size = try out.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        let suffix = out.pathExtension == job.ext ? url.pathExtension : out.pathExtension
        if target != nil || size < original { progress(L("Saving copy…"), nil) }
        return try Compression.save(url, ext: suffix, original: original, count: size, converting: target != nil) {
            try fm.copyItem(at: out, to: $0)
        }
    }

    // Pass filenames as arguments, never as shell commands.
    @discardableResult
    func run(_ tool: String, _ args: [String], input: URL? = nil, duration: Double? = nil) throws -> Data {
        let task = Process()
        guard let binary = Self.executable(tool) else {
            throw Failure(String(format: L("This format requires %@."), tool))
        }
        task.executableURL = URL(fileURLWithPath: binary)
        task.currentDirectoryURL = folder
        task.environment = ["PATH": "/usr/bin:/bin", "TMPDIR": folder.path,
                            "HOME": folder.path, "MAGICK_TEMPORARY_PATH": folder.path]
        task.arguments = args
        let handle = try input.map { try FileHandle(forReadingFrom: $0) }
        defer { try? handle?.close() }
        task.standardInput = handle ?? FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        let pipe = Pipe()
        task.standardOutput = pipe
        try task.run()
        var output = Data()
        let reader = pipe.fileHandleForReading
        if let seconds = duration, seconds.isFinite, seconds > 0 {
            var last = -1
            while true {
                let chunk = reader.availableData
                if chunk.isEmpty { break }
                output.append(chunk)
                while let end = output.firstIndex(of: 10) {
                    let line = String(decoding: output[..<end], as: UTF8.self)
                    output.removeSubrange(...end)
                    guard line.hasPrefix("out_time_us="), let us = Double(line.dropFirst(12)), us.isFinite else { continue }
                    let value = min(0.99, max(0, us / 1_000_000 / seconds))
                    let percent = Int(value * 100)
                    if percent > last {
                        last = percent
                        let stage = Documents.audio.contains(ext) ? L("Compressing audio…") : L("Compressing video…")
                        progress(targetFormat == nil ? stage : L("Converting…"), value)
                    }
                }
            }
        } else {
            output = reader.readDataToEndOfFile()
        }
        task.waitUntilExit()
        guard task.terminationStatus == 0 else { throw Failure(String(format: L("Damaged file, unsupported codec, or insufficient disk space (%@)."), tool)) }
        return output
    }

    func convertImage(to target: String) throws -> URL {
        let output = folder.appendingPathComponent("converted." + target)
        let aliases = ["jpg":"jpeg", "jpe":"jpeg", "jfif":"jpeg", "heif":"heic", "tif":"tiff", "jpf":"jp2"]
        let inputCoder = aliases[ext] ?? ext
        let coder = aliases[target] ?? target
        let native = CGImageSourceCreateWithURL(source as CFURL, nil)
        if inputCoder == coder, let native, CGImageSourceGetCount(native) > 0 {
            try FileManager.default.copyItem(at: source, to: output)
            return output
        }
        var input = source
        var decoder = inputCoder
        if ["dng","cr2","cr3","nef","nrw","arw","srf","sr2","raf","rw2","orf","pef","srw","raw","icns","ico","jxl"].contains(ext) {
            input = folder.appendingPathComponent("decoded.png")
            guard let native, let image = CGImageSourceCreateImageAtIndex(native, 0, nil),
                  let dest = CGImageDestinationCreateWithURL(input as CFURL, UTType.png.identifier as CFString, 1, nil)
            else { throw Failure(L("No preview is available for this image format.")) }
            CGImageDestinationAddImage(dest, image, nil)
            guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
            decoder = "png"
        }
        let frames = native.map(CGImageSourceGetCount) ?? 1
        let animated = ["gif", "webp", "tiff"].contains(coder)
        var args = ["-limit","thread","4","-limit","memory","512MiB","-limit","disk","4GiB",decoder + ":-"]
        if animated && ["gif","webp"].contains(decoder) { args += ["-coalesce"] }
        if !animated || ["psd","psb"].contains(ext) { args += ["-delete","1--1"] }
        if frames > 1 && !animated && ["gif","webp","apng","png","tiff"].contains(inputCoder) {
            throw Failure(L("Choose GIF, WebP or TIFF for multiple frames."))
        }
        args += ["-auto-orient"]
        if coder == "ico" { args += ["-resize", "256x256>"] }
        if ["jpeg","bmp"].contains(coder) { args += ["-background","white","-alpha","remove","-alpha","off"] }
        if ["jpeg","webp","avif","heic"].contains(coder) { args += ["-quality", String(convertQuality)] }
        try run("magick", args + [coder + ":" + output.path], input: input)
        let data = try run("magick", ["identify","-quiet","-format","%n ",coder + ":" + output.path])
        let count = String(decoding: data, as: UTF8.self).split(separator: " ").first.flatMap { Int($0) }
        guard let count, count > 0 else { throw Failure(L("Unsupported conversion.")) }
        if ["gif","webp","apng","png","tiff"].contains(inputCoder), count != frames {
            throw Failure(L("The image frame count changed."))
        }
        return output
    }

    func imageToPDF() throws -> URL {
        let temp = folder.appendingPathComponent("image.pdf")
        let (_, written) = try Compression.writeImagesPDF([source], to: temp, level: level, folder: folder, progress: progress)
        return written
    }

    static func loadCGImage(from url: URL, maxPixelSize: Int?, folder: URL) throws -> CGImage {
        if let cg = decodeCGImage(from: url, maxPixelSize: maxPixelSize) { return cg }
        let ext = url.pathExtension.lowercased()
        let aliases = ["jpg":"jpeg", "jpe":"jpeg", "jfif":"jpeg", "heif":"heic", "tif":"tiff", "jpf":"jp2"]
        let decoder = aliases[ext] ?? ext
        let tempPNG = folder.appendingPathComponent(UUID().uuidString + ".png")
        let job = Media(progress: { _, _ in }, level: .low, folder: folder, source: url)
        try job.run("magick", ["-limit", "thread", "4", "-limit", "memory", "512MiB", "-limit", "disk", "4GiB",
                               decoder + ":-", "-delete", "1--1", "-auto-orient", "png:" + tempPNG.path], input: url)
        if let cg = decodeCGImage(from: tempPNG, maxPixelSize: maxPixelSize) { return cg }
        throw Failure(L("No preview is available for this image format."))
    }

    private static func decodeCGImage(from url: URL, maxPixelSize: Int?) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetCount(source) > 0,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int,
              let h = props[kCGImagePropertyPixelHeight] as? Int, w > 0, h > 0 else { return nil }
        let limit = maxPixelSize.map { min($0, max(w, h)) } ?? max(w, h)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: limit
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    func image() throws -> URL {
        if ext == "svg" {
            let out = folder.appendingPathComponent("drawing.svgz")
            let strength = level == .low ? "-1" : level == .medium ? "-6" : "-9"
            try run("gzip", [strength, "-n", "-c"], input: source).write(to: out)
            return out
        }
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: imageSize
        ]
        let raw = "dng cr2 cr3 nef nrw arw srf sr2 raf rw2 orf pef srw raw".split(separator: " ").contains(Substring(ext))
        let native = CGImageSourceCreateWithURL(source as CFURL, nil)
        if raw || ["icns","ico","psd","psb","jxl"].contains(ext) {
            let type: UTType = raw ? .jpeg : .png
            let out = folder.appendingPathComponent(raw ? "image.jpg" : "image.png")
            guard let native, let image = CGImageSourceCreateThumbnailAtIndex(native, 0, thumbOptions as CFDictionary),
                  let dest = CGImageDestinationCreateWithURL(out as CFURL, type.identifier as CFString, 1, nil) else {
                throw Failure(L("No preview is available for this image format."))
            }
            CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: Double(quality)/100] as CFDictionary)
            guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
            return out
        }
        let frames = native.map(CGImageSourceGetCount) ?? 0
        if ext == "apng" || (ext == "png" && frames > 1) {
            let out = folder.appendingPathComponent("animated." + ext)
            try run("ffmpeg", ["-v","error","-nostdin","-protocol_whitelist","file","-f","apng","-i",source.path,
                               "-vf",scale(imageSize),"-compression_level","9","-plays","0","-f","apng",out.path])
            guard let check = CGImageSourceCreateWithURL(out as CFURL,nil), CGImageSourceGetCount(check) == frames else { throw Failure(L("Could not preserve the animation.")) }
            return out
        }
        if Self.executable("magick") == nil { return try systemImage() }
        let aliases = ["jpg":"jpeg","jpe":"jpeg","jfif":"jpeg","heif":"heic","tif":"tiff","jpf":"jp2"]
        let coder = aliases[ext] ?? ext
        let same = ["jpeg","png","webp","heic","avif","gif","tiff","jp2","j2k"].contains(coder)
        let target = same ? coder : "png"
        let out = folder.appendingPathComponent("image." + (same ? ext : target))
        let animated = ["gif","webp"].contains(coder)
        var args = ["-limit","thread","4","-limit","memory","512MiB","-limit","disk","4GiB",coder + ":-"]
        if animated { args += ["-coalesce"] }
        args += ["-auto-orient","-resize","\(imageSize)x\(imageSize)>"]
        if target == "gif" {
            args += ["-colors", level == .low ? "256" : level == .medium ? "128" : "64","-layers","Optimize"]
        } else if target == "png" {
            args += ["-define","png:compression-level=9"]
            if level != .low { args += ["-colors",level == .medium ? "256" : "128"] }
        } else if target == "tiff" { args += ["-compress","Zip"] }
        else { args += ["-quality",String(quality)] }
        try run("magick", args + [target + ":" + out.path], input: source)
        if let check = CGImageSourceCreateWithURL(out as CFURL,nil) {
            guard CGImageSourceGetCount(check) >= max(1,frames) else { throw Failure(L("The image frame count changed.")) }
        } else {
            try run("magick",["identify","-quiet",target + ":" + out.path])
        }
        return out
    }

    func scale(_ limit: Int) -> String {
        "scale=w='min(iw,\(limit))':h='min(ih,\(limit))':force_original_aspect_ratio=decrease:force_divisible_by=2"
    }

    struct Probe: Decodable {
        struct Stream: Decodable {
            struct Disposition: Decodable { let attached_pic: Int? }
            let codec_type: String?
            let color_transfer: String?
            let channels: Int?
            let disposition: Disposition?
        }
        struct Format: Decodable { let duration: String? }
        let streams: [Stream]
        let format: Format
        func count(_ type: String) -> Int { streams.filter { $0.codec_type == type }.count }
    }
    func restrictions(for url: URL) -> [String] {
        let itemExt = url.pathExtension.lowercased()
        let formats = Documents.audio.contains(itemExt)
            ? "mov,mp3,aac,wav,w64,aiff,caf,au,flac,ogg,matroska,asf,ape,wv,tta,mpc,mpc8,tak,shn,dsf,iff,amr,ac3,eac3,dts,truehd,mlp,rm,voc,gsm,ast,oma,nistsphere,qcp,rso,sbc,loas"
            : "mov,matroska,webm,avi,asf,mpeg,mpegvideo,mpegts,flv,ogg,mxf,dv,rm,h264,hevc,av1,ivf"
        return ["-protocol_whitelist", "file", "-format_whitelist", formats]
    }
    var restrictions: [String] { restrictions(for: source) }
    func probe(_ url: URL) throws -> Probe {
        let data = try run("ffprobe", ["-v","error"] + restrictions(for: url) + ["-show_entries","stream=codec_type,color_transfer,channels:stream_disposition=attached_pic:format=duration","-of","json",url.path])
        return try JSONDecoder().decode(Probe.self,from:data)
    }
    func audio() throws -> URL {
        if targetFormat == nil { progress(L("Compressing audio…"), nil) }
        let before = try probe(source)
        guard before.count("audio") == 1,
              !before.streams.contains(where: { $0.codec_type == "video" && $0.disposition?.attached_pic != 1 })
        else { throw Failure(L("Choose a file with a single audio track.")) }
        let target = targetFormat ?? (["mp3", "ogg", "oga", "opus", "aac", "m4b"].contains(ext) ? ext : "m4a")
        return try encodeAudio(from: before, target: target, includeArtwork: true)
    }

    func extractAudio(to target: String) throws -> URL {
        let before = try probe(source)
        guard before.count("audio") >= 1 else { throw Failure(L("This video has no audio track.")) }
        return try encodeAudio(from: before, target: target, includeArtwork: false)
    }

    private func encodeAudio(from before: Probe, target outputExt: String, includeArtwork: Bool) throws -> URL {
        guard let stream = before.streams.first(where: { $0.codec_type == "audio" }) else {
            throw Failure(L("Choose a file with a single audio track."))
        }
        let codec: String
        let target: String
        switch outputExt {
        case "mp3": (target, codec) = ("mp3", "libmp3lame")
        case "ogg", "oga": (target, codec) = (outputExt, "libvorbis")
        case "opus": (target, codec) = ("opus", "libopus")
        case "aac": (target, codec) = ("aac", "aac")
        case "m4b": (target, codec) = ("m4b", "aac")
        case "wav": (target, codec) = ("wav", "pcm_s24le")
        case "flac": (target, codec) = ("flac", "flac")
        case "aiff": (target, codec) = ("aiff", "pcm_s24be")
        case "caf": (target, codec) = ("caf", "pcm_s24le")
        case "wma": (target, codec) = ("wma", "wmav2")
        default: (target, codec) = ("m4a", "aac")
        }
        let output = folder.appendingPathComponent("music." + target)
        let stereoRate = level == .low ? 256 : level == .medium ? 160 : 96
        let channels = stream.channels == 1 ? 1 : 2
        let bitrate = String(stereoRate * channels / 2) + "k"
        let duration = before.format.duration.flatMap(Double.init)
        var args = ["-nostdin", "-v", "error", "-xerror", "-progress", "pipe:1", "-nostats"]
        args += restrictions + ["-i", source.path, "-map", "0:a:0", "-map_metadata", "0"]
        if !includeArtwork { args += ["-vn"] }
        args += ["-c:a", codec]
        if !["wav","flac","aiff","caf"].contains(target) {
            args += ["-b:a", target == "wma" ? "192k" : bitrate, "-ac", String(channels)]
        }
        if ["libvorbis","libopus","wmav2"].contains(codec) { args += ["-ar", "48000"] }
        if includeArtwork && ["mp3", "m4a", "m4b"].contains(target), before.count("video") > 0 {
            args += ["-map", "0:v:0", "-c:v", "copy", "-disposition:v:0", "attached_pic"]
        }
        if target == "m4b" { args += ["-f", "ipod"] }
        try run("ffmpeg", args + [output.path], duration: duration)
        progress(L("Checking audio…"), nil)
        let after = try probe(output)
        guard after.count("audio") == 1, let seconds = after.format.duration.flatMap(Double.init),
              seconds.isFinite, seconds > 0 else { throw Failure(L("The video or audio is incomplete.")) }
        if let duration, abs(seconds - duration) > max(0.5, duration * 0.02) {
            throw Failure(L("The output duration differs from the original."))
        }
        return output
    }

    func video() throws -> URL {
        let input = try FileHandle(forReadingFrom: source)
        try input.close()
        if Self.executable("ffmpeg") == nil || Self.executable("ffprobe") == nil {
            guard targetFormat == nil else { throw Failure(L("Unsupported conversion.")) }
            return try systemVideo()
        }
        let before = try probe(source)
        guard before.count("video") > 0 else { throw Failure(L("No video found.")) }
        let target = targetFormat ?? (Documents.videoTargets.contains(ext) && !["gif", "webp"].contains(ext) ? ext : "mp4")
        let out = folder.appendingPathComponent("video." + target)
        var args = ["-nostdin","-v","error","-xerror"] + restrictions + ["-i",source.path]
        if target == "gif" || target == "webp" {
            let animLimit = level == .low ? 960 : level == .medium ? 640 : 480
            let fps = target == "gif" ? (level == .low ? 15 : level == .medium ? 12 : 10) : (level == .low ? 18 : level == .medium ? 15 : 12)
            let baseFilter = "fps=\(fps),scale=w='min(iw,\(animLimit))':h='min(ih,\(animLimit))':force_original_aspect_ratio=decrease:flags=lanczos"
            args += ["-map", "0:V:0", "-an", "-sn"]
            if target == "gif" {
                args += ["-vf", "\(baseFilter),split[s0][s1];[s0]palettegen=stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=5", "-loop", "0"]
            } else {
                let webpQ = level == .low ? 82 : level == .medium ? 70 : 55
                args += ["-vf", baseFilter, "-c:v", "libwebp_anim", "-loop", "0", "-lossless", "0", "-q:v", String(webpQ)]
            }
            args += ["-threads", "4", out.path]
            if let seconds = Double(before.format.duration ?? ""), seconds.isFinite, seconds > 0 {
                try run("ffmpeg", ["-progress","pipe:1","-nostats"] + args, duration: seconds)
            } else {
                try run("ffmpeg", args)
            }
            let data = try run("magick", ["identify", "-quiet", "-format", "%n ", target + ":" + out.path])
            let count = String(decoding: data, as: UTF8.self).split(separator: " ").first.flatMap { Int($0) }
            guard let count, count > 0 else { throw Failure(L("The video or audio is incomplete.")) }
            return out
        }
        let web = target == "webm"
        let limit = level == .low ? 3840 : level == .medium ? 1920 : 1280
        let crf = level == .low ? 19 : level == .medium ? 24 : 30
        args += ["-map","0:V:0","-map","0:a?"]
        let hdr = before.streams.first { ["smpte2084","arib-std-b67"].contains($0.color_transfer ?? "") }?.color_transfer
        let filter = targetFormat == nil ? scale(limit) : "pad=ceil(iw/2)*2:ceil(ih/2)*2"
        args += ["-vf",filter,"-pix_fmt",hdr == nil ? "yuv420p" : "yuv420p10le","-threads","4"]
        if let hdr {
            args += ["-color_primaries","bt2020","-color_trc",hdr,"-colorspace","bt2020nc"]
        }
        if targetFormat == nil && ["mkv","webm","mp4","mov","m4v"].contains(target) {
            args += ["-map","0:s?","-c:s","copy"]
        }
        if web {
            args += ["-c:v","libvpx-vp9","-b:v","0","-crf",String(crf+9),"-cpu-used","4","-row-mt","1","-c:a","libopus"]
        } else if target == "avi" {
            args += ["-c:v","mpeg4","-q:v",level == .low ? "3" : level == .medium ? "6" : "10","-c:a","libmp3lame"]
        } else {
            if hdr != nil {
                args += ["-c:v","libx265","-x265-params","pools=4"]
                if target != "mkv" { args += ["-tag:v","hvc1"] }
            } else { args += ["-c:v","libx264"] }
            args += ["-crf",String(crf),"-preset","veryfast","-c:a","aac"]
            if target != "mkv" { args += ["-movflags","+faststart","-f",target == "mov" ? "mov" : "mp4"] }
        }
        args += ["-b:a",level == .low ? "192k" : level == .medium ? "128k" : "96k",out.path]
        if let seconds = Double(before.format.duration ?? ""), seconds.isFinite, seconds > 0 {
            try run("ffmpeg", ["-progress","pipe:1","-nostats"] + args, duration: seconds)
        } else {
            try run("ffmpeg", args)
        }
        progress(L("Checking video…"), nil)
        let after = try probe(out)
        guard after.count("video") == 1, after.count("audio") == before.count("audio") else { throw Failure(L("The video or audio is incomplete.")) }
        if let a = Double(before.format.duration ?? ""), let b = Double(after.format.duration ?? ""), abs(a-b) > max(1, a*0.01) {
            throw Failure(L("The output duration differs from the original."))
        }
        return out
    }
}

import AVFoundation

extension Media {
    static func executable(_ name: String) -> String? {
        if name == "gzip" { return "/usr/bin/gzip" }
        guard ["ffmpeg", "ffprobe", "magick"].contains(name) else { return nil }
        let path = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers")
            .appendingPathComponent(name).path
        return FileManager.default.isExecutableFile(atPath: path) ? path : nil
    }

    // ImageIO and AVFoundation keep common formats usable on a clean Mac.
    func systemImage() throws -> URL {
        guard let input = CGImageSourceCreateWithURL(source as CFURL, nil),
              let type = CGImageSourceGetType(input), CGImageSourceGetCount(input) == 1 else {
            throw Failure(String(format: L("This format requires %@."), "ImageMagick"))
        }
        let keep = (CGImageDestinationCopyTypeIdentifiers() as? [String])?.contains(type as String) == true
        let destination = keep ? type : UTType.png.identifier as CFString
        let url = folder.appendingPathComponent(keep ? "image." + ext : "image.png")
        let options: [CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,
            kCGImageSourceCreateThumbnailWithTransform:true, kCGImageSourceThumbnailMaxPixelSize:imageSize]
        guard let image = CGImageSourceCreateThumbnailAtIndex(input, 0, options as CFDictionary),
              let writer = CGImageDestinationCreateWithURL(url as CFURL, destination, 1, nil) else {
            throw Failure(String(format: L("This format requires %@."), "ImageMagick"))
        }
        CGImageDestinationAddImage(writer, image, [kCGImageDestinationLossyCompressionQuality:Double(quality)/100] as CFDictionary)
        guard CGImageDestinationFinalize(writer) else { throw CocoaError(.fileWriteUnknown) }
        return url
    }

    func systemVideo() throws -> URL {
        let asset = AVURLAsset(url: source)
        let preset = level == .low ? AVAssetExportPreset3840x2160 : level == .medium ? AVAssetExportPreset1920x1080 : AVAssetExportPreset1280x720
        let unsupported = Failure(String(format: L("This format requires %@."), "FFmpeg"))
        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else { throw unsupported }
        let type: AVFileType = ext == "mov" ? .mov : .mp4
        guard session.supportedFileTypes.contains(type) else { throw unsupported }
        let output = folder.appendingPathComponent(type == .mov ? "video.mov" : "video.mp4")
        session.outputURL = output
        session.outputFileType = type
        let done = DispatchSemaphore(value: 0)
        session.exportAsynchronously { done.signal() }
        while done.wait(timeout: .now() + 0.4) == .timedOut {
            progress(L("Compressing video…"), min(0.99, Double(session.progress)))
        }
        guard session.status == .completed else { throw session.error ?? unsupported }
        let result = AVURLAsset(url: output)
        guard !result.tracks(withMediaType: .video).isEmpty,
              result.tracks(withMediaType: .audio).count == asset.tracks(withMediaType: .audio).count,
              abs(result.duration.seconds - asset.duration.seconds) < 1 else { throw unsupported }
        return output
    }
}
