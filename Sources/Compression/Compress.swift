import Quartz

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
