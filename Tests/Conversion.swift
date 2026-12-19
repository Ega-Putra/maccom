import Foundation
import ImageIO

extension MediaTest {
    static func testConversion(_ names: [String]) throws {
        let files = names.map { URL(fileURLWithPath: $0) }
        precondition(Documents.targets(for: files).isEmpty)
        let photos = files.filter { Documents.images.contains($0.pathExtension.lowercased()) }
        let common = Documents.targets(for: photos)
        precondition(common.contains("webp") && !common.contains("png") && !common.contains("jpg"))
        var tested = Set<String>()
        for file in files {
            let source = try Data(contentsOf: file)
            let targets = Documents.targets(for: [file])
            precondition(!targets.isEmpty && !targets.contains(file.pathExtension.lowercased()))
            for target in targets {
                do {
                    let result = try Media.compress(file, level: .low, target: target) { _, _ in }
                    guard let output = result.output else { throw CocoaError(.fileWriteUnknown) }
                    precondition(output.pathExtension == target)
                    let original = try Data(contentsOf: file)
                    precondition(original == source)
                    if ["jpg", "jpeg"].contains(target) {
                        guard let image = CGImageSourceCreateWithURL(output as CFURL, nil),
                              CGImageSourceGetType(image) as String? == "public.jpeg",
                              CGImageSourceCreateImageAtIndex(image, 0, nil) != nil else {
                            throw CocoaError(.fileReadCorruptFile)
                        }
                    }
                    if target == "jpeg" && file.pathExtension.lowercased() == "jpg" {
                        let copy = try Data(contentsOf: output)
                        precondition(copy == source)
                    }
                    tested.insert(target)
                    print(file.lastPathComponent, target, result.original - result.saved)
                } catch {
                    print("Failed", file.lastPathComponent, target, error)
                    throw error
                }
            }
        }
        precondition(tested == Set(Documents.imageTargets + Documents.videoTargets + Documents.audioTargets))
    }
}
