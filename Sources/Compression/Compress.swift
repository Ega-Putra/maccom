import Quartz
import ImageIO
import UniformTypeIdentifiers

enum Level: String, CaseIterable {
    case low = "Low", medium = "Medium", high = "High"
    var options: [PDFDocumentWriteOption: Any] {
        get throws {
            let resolution = [Level.low: 200, .medium: 144, .high: 90][self]!
            let quality = [Level.low: 0.88, .medium: 0.70, .high: 0.42][self]!
            let image: [String: Any] = [
                "Compression Quality": quality, "ImageCompression": "ImageJPEGCompress",
                "ImageScaleSettings": ["ImageResolution": resolution, "ImageScaleInterpolate": true,
                                       "ImageSizeMax": resolution * 16, "ImageSizeMin": 0] as [String: Any]]
            guard let filter = QuartzFilter(properties: [
                "Domains": ["Applications": true], "FilterType": 1, "Name": rawValue,
                "FilterData": ["ColorSettings": ["ImageSettings": image]]
            ]) else { throw CocoaError(.fileWriteUnknown) }
            return [PDFDocumentWriteOption(rawValue: "QuartzFilter"): filter]
        }
    }
}

typealias ProgressHandler = (String, Double?) -> Void

struct Compression {
    let output: URL?
    let original: Int
    let saved: Int

    static func encode(_ url: URL, level: Level?) throws -> (Int, Data) {
        if url.pathExtension.lowercased() != "pdf" { return try Office.encode(url, level: level ?? .medium) }
        let source = try Data(contentsOf: url)
        guard let doc = PDFDocument(data: source), !doc.isEncrypted, doc.pageCount > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let options: [PDFDocumentWriteOption: Any] = try level?.options ?? [
            .saveImagesAsJPEGOption: true, .optimizeImagesForScreenOption: true
        ]
        guard let data = doc.dataRepresentation(options: options),
              let copy = PDFDocument(data: data), copy.pageCount == doc.pageCount,
              (0..<copy.pageCount).allSatisfy({ copy.page(at: $0) != nil }) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return (source.count, data)
    }

    static func run(_ url: URL, level: Level? = nil, progress: @escaping ProgressHandler = { _, _ in }) throws -> Compression {
        let ext = url.pathExtension.lowercased()
        if Documents.images.contains(ext) || Documents.videos.contains(ext) || Documents.audio.contains(ext) {
            return try Media.compress(url, level: level ?? .medium, progress: progress)
        }
        let (original, data) = try encode(url, level: level)
        guard data.count < original else {
            return Compression(output: nil, original: original, saved: 0)
        }
        progress(L("Saving copy…"), nil)
        return try save(url, ext: url.pathExtension, original: original, count: data.count) {
            try data.write(to: $0, options: .withoutOverwriting)
        }
    }

    static func convert(_ url: URL, target: String, level: Level = .low, progress: @escaping ProgressHandler = { _, _ in }) throws -> [Compression] {
        if url.pathExtension.lowercased() == "pdf" {
            return try pdfToImages(url, target: target, level: level, progress: progress)
        }
        return [try Media.compress(url, level: level, target: target, progress: progress)]
    }

    /// Converts one or more images into a single multi-page PDF saved beside the first image.
    static func imagesToPDF(_ urls: [URL], level: Level = .low, progress: @escaping ProgressHandler = { _, _ in }) throws -> Compression {
        guard let first = urls.first, urls.allSatisfy({ Documents.images.contains($0.pathExtension.lowercased()) }) else {
            throw Media.Failure(L("Unsupported conversion."))
        }
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: folder) }
        let tempPDF = folder.appendingPathComponent("images.pdf")
        let (original, written) = try writeImagesPDF(urls, to: tempPDF, level: level, folder: folder, progress: progress)
        let size = try written.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        progress(L("Saving copy…"), nil)
        return try save(first, ext: "pdf", original: original, count: size, converting: true) {
            try fm.copyItem(at: written, to: $0)
        }
    }

    static func writeImagesPDF(_ urls: [URL], to destination: URL, level: Level, folder: URL, progress: @escaping ProgressHandler) throws -> (Int, URL) {
        let maxEdge: Int? = level == .low ? nil : (level == .medium ? 2560 : 1600)
        var totalOriginal = 0
        guard let ctx = CGContext(destination as CFURL, mediaBox: nil, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        for (index, url) in urls.enumerated() {
            progress(L("Converting…"), Double(index) / Double(urls.count))
            let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
            guard info.isRegularFile == true, let bytes = info.fileSize, bytes > 0 else {
                throw CocoaError(.fileReadCorruptFile)
            }
            totalOriginal += bytes
            let cgImage = try Media.loadCGImage(from: url, maxPixelSize: maxEdge, folder: folder)
            var box = CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height)
            let pageInfo = [kCGPDFContextMediaBox: Data(bytes: &box, count: MemoryLayout<CGRect>.size)] as CFDictionary
            ctx.beginPDFPage(pageInfo)
            ctx.draw(cgImage, in: box)
            ctx.endPDFPage()
        }
        ctx.closePDF()
        guard let check = PDFDocument(url: destination), check.pageCount == urls.count else {
            throw CocoaError(.fileWriteUnknown)
        }
        if level != .low, let options = try? level.options,
           let optimized = check.dataRepresentation(options: options),
           let verified = PDFDocument(data: optimized), verified.pageCount == urls.count {
            let finalURL = folder.appendingPathComponent("optimized.pdf")
            try optimized.write(to: finalURL)
            return (totalOriginal, finalURL)
        }
        return (totalOriginal, destination)
    }

    static func pdfToImages(_ url: URL, target: String, level: Level = .low, progress: @escaping ProgressHandler = { _, _ in }) throws -> [Compression] {
        guard Documents.pdfTargets.contains(target) else {
            throw Media.Failure(L("Unsupported conversion."))
        }
        let info = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard info.isRegularFile == true, let original = info.fileSize, original > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        guard let doc = PDFDocument(url: url), !doc.isEncrypted, doc.pageCount > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let dpi: CGFloat = level == .low ? 200 : level == .medium ? 144 : 96
        let quality: Double = level == .low ? 0.94 : level == .medium ? 0.82 : 0.65
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: folder) }

        let stem = url.deletingPathExtension().lastPathComponent
        let dir = url.deletingLastPathComponent()
        let space = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.noneSkipLast.rawValue
        let utType: UTType = (target == "jpg" || target == "jpeg") ? .jpeg : target == "heic" ? .heic : target == "tiff" ? .tiff : .png

        var results = [Compression]()
        for index in 0..<doc.pageCount {
            try autoreleasepool {
                progress(L("Converting…"), Double(index) / Double(doc.pageCount))
                guard let page = doc.page(at: index) else { throw CocoaError(.fileReadCorruptFile) }
                let bounds = page.bounds(for: .mediaBox)
                let rot = ((page.rotation % 360) + 360) % 360
                let rotated = (rot == 90 || rot == 270) ? CGSize(width: bounds.height, height: bounds.width) : bounds.size
                guard rotated.width > 0, rotated.height > 0 else { throw CocoaError(.fileReadCorruptFile) }
                let maxEdge: CGFloat = 8192
                let scale = min(dpi / 72.0, maxEdge / max(rotated.width, rotated.height))
                let width = max(1, Int((rotated.width * scale).rounded()))
                let height = max(1, Int((rotated.height * scale).rounded()))
                guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: bitmapInfo) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
                ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
                ctx.scaleBy(x: scale, y: scale)
                ctx.concatenate(page.transform(for: .mediaBox))
                page.draw(with: .mediaBox, to: ctx)
                guard let image = ctx.makeImage() else { throw CocoaError(.fileWriteUnknown) }

                let tempOut = folder.appendingPathComponent("page-\(index).\(target)")
                if target == "webp" {
                    let tempPNG = folder.appendingPathComponent("page-\(index).png")
                    guard let dest = CGImageDestinationCreateWithURL(tempPNG as CFURL, UTType.png.identifier as CFString, 1, nil) else {
                        throw CocoaError(.fileWriteUnknown)
                    }
                    CGImageDestinationAddImage(dest, image, nil)
                    guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
                    let job = Media(progress: progress, level: level, folder: folder, source: tempPNG, targetFormat: "webp")
                    try job.run("magick", ["-limit", "thread", "4", "-limit", "memory", "512MiB", "-limit", "disk", "4GiB",
                                           "png:-", "-quality", String(Int((quality * 100).rounded())), "webp:" + tempOut.path], input: tempPNG)
                } else {
                    guard let dest = CGImageDestinationCreateWithURL(tempOut as CFURL, utType.identifier as CFString, 1, nil) else {
                        throw Media.Failure(L("Unsupported conversion."))
                    }
                    let props = [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary
                    CGImageDestinationAddImage(dest, image, props)
                    guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
                }
                let size = try tempOut.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                let pageStem = doc.pageCount == 1 ? stem : "\(stem) - \(String(format: L("Page %d"), index + 1))"
                let baseURL = dir.appendingPathComponent(pageStem).appendingPathExtension("pdf")
                let pageOriginal = index == 0 ? original : 0
                results.append(try save(baseURL, ext: target, original: pageOriginal, count: size, converting: true) {
                    try fm.copyItem(at: tempOut, to: $0)
                })
            }
        }
        return results
    }

    static func save(_ url: URL, ext: String, original: Int, count: Int, converting: Bool = false, write: (URL) throws -> Void) throws -> Compression {
        guard count > 0 else { throw CocoaError(.fileWriteUnknown) }
        guard converting || count < original else { return Compression(output: nil, original: original, saved: 0) }
        let stem = url.deletingPathExtension().lastPathComponent
        let label = converting ? L("Converted") : L("Compressed")
        for index in 1...999 {
            let suffix = index == 1 ? "" : " \(index)"
            let out = url.deletingLastPathComponent().appendingPathComponent("\(stem) - \(label)\(suffix).\(ext)")
            do {
                try write(out)
                return Compression(output: out, original: original, saved: original - count)
            } catch CocoaError.fileWriteFileExists { continue }
        }
        throw CocoaError(.fileWriteFileExists)
    }
}
