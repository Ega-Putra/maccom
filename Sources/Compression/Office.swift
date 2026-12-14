import Foundation
import ImageIO
import UniformTypeIdentifiers

enum Office {
    enum Failure: LocalizedError {
        case invalid, signed, large
        var errorDescription: String? {
            switch self {
            case .invalid: return L("This Office document is damaged, encrypted, or in an unsupported format.")
            case .signed: return L("Skipped a digitally signed document.")
            case .large: return L("This document is too large to process.")
            }
        }
    }

    static func encode(_ url: URL, level: Level) throws -> (Int, Data) {
        let ext = url.pathExtension.lowercased()
        guard let folder = Documents.groups.first(where: { $0.value.contains(ext) })?.key else { throw Failure.invalid }
        let main = ["word":"word/document.xml", "ppt":"ppt/presentation.xml",
                    "xl":ext == "xlsb" ? "xl/workbook.bin" : "xl/workbook.xml"][folder]!
        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 512 << 20 else { throw Failure.large }
        guard let reader = archive_read_new() else { throw Failure.invalid }
        defer { archive_read_free(reader) }
        let input = try FileHandle(forReadingFrom: url)
        defer { try? input.close() }
        guard archive_read_support_format_zip_seekable(reader) == 0,
              archive_read_open_fd(reader, input.fileDescriptor, 65536) == 0,
              let writer = archive_write_new() else { throw Failure.invalid }
        defer { archive_write_free(writer) }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: dir) }
        let temp = dir.appendingPathComponent("package")
        guard archive_write_set_format_zip(writer) == 0,
              archive_write_set_format_option(writer, "zip", "compression-level", "9") == 0,
              archive_write_open_filename(writer, temp.path) == 0 else { throw Failure.invalid }
        // Never extract paths from a document to the filesystem.
        var names = Set<String>()
        var remaining = 1024 << 20
        var entry: OpaquePointer?
        while true {
            let status = archive_read_next_header(reader, &entry)
            if status == ARCHIVE_EOF { break }
            guard status == 0, let part = entry, archive_entry_is_encrypted(part) == 0,
                  let path = archive_entry_pathname_utf8(part), let name = String(validatingUTF8: path),
                  !name.hasPrefix("/"), !name.contains("\\"), !name.split(separator: "/").contains(".."),
                  names.insert(name).inserted else { throw Failure.invalid }
            if name.lowercased().hasPrefix("_xmlsignatures/") { throw Failure.signed }
            if archive_entry_filetype(part) == 0o040000 { continue }
            guard archive_entry_filetype(part) == 0o100000 else { throw Failure.invalid }
            let count = Int(archive_entry_size(part))
            guard count >= 0, count <= 256 << 20, count <= remaining, names.count <= 100000 else { throw Failure.large }
            remaining -= count
            try autoreleasepool {
                var data = Data(count: count)
                try data.withUnsafeMutableBytes { (bytes: UnsafeMutableRawBufferPointer) in
                    var offset = 0
                    while offset < count {
                        let n = archive_read_data(reader, bytes.baseAddress!.advanced(by: offset), count - offset)
                        guard n > 0 else { throw Failure.invalid }
                        offset += n
                    }
                    var end: UInt8 = 0
                    guard archive_read_data(reader, &end, 1) == 0 else { throw Failure.invalid }
                }
                if name.hasPrefix(folder + "/media/"), let smaller = image(data, level: level) {
                    data = smaller
                }
                archive_entry_set_size(part, Int64(data.count))
                guard archive_write_header(writer, part) == 0,
                      data.isEmpty || data.withUnsafeBytes({ archive_write_data(writer, $0.baseAddress, $0.count) }) == data.count,
                      archive_write_finish_entry(writer) == 0 else { throw Failure.invalid }
            }
        }
        guard names.isSuperset(of: [main, "[Content_Types].xml", "_rels/.rels"]),
              archive_write_close(writer) == 0 else { throw Failure.invalid }
        return (size, try Data(contentsOf: temp))
    }

    private static func image(_ data: Data, level: Level) -> Data? {
        guard data.count > 32768, let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) == 1, let type = CGImageSourceGetType(source),
              [UTType.jpeg.identifier, UTType.png.identifier].contains(type as String),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int, let h = props[kCGImagePropertyPixelHeight] as? Int,
              w > 0, h > 0, w <= 100_000_000 / h,
              (props[kCGImagePropertyOrientation] as? Int ?? 1) == 1 else { return nil }
        let (pixels, quality): (Int, Double)
        switch level {
        case .low: (pixels, quality) = (2560, 0.9)
        case .medium: (pixels, quality) = (1600, 0.74)
        case .high: (pixels, quality) = (960, 0.48)
        }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                        kCGImageSourceThumbnailMaxPixelSize: min(pixels, max(w,h))]
        let output = NSMutableData()
        guard let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
              let dest = CGImageDestinationCreateWithData(output, type, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, thumb, [kCGImageDestinationLossyCompressionQuality:quality] as CFDictionary)
        guard CGImageDestinationFinalize(dest), output.length < data.count else { return nil }
        return output as Data
    }
}
