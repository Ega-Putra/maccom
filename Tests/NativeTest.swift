import Foundation
@main struct NativeTest {
    static func main() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        for path in CommandLine.arguments.dropFirst() {
            let url = URL(fileURLWithPath: path)
            let job = Media(progress: { _,_ in }, level: .medium, folder: folder, source: url)
            do {
                let output = try Documents.videos.contains(job.ext) ? job.systemVideo() : job.systemImage()
                print(output.lastPathComponent, try output.resourceValues(forKeys:[.fileSizeKey]).fileSize!)
            } catch { print(error); exit(1) }
        }
    }
}
