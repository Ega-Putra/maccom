import Foundation
@main struct MediaTest {
    static func main() throws {
        if CommandLine.arguments.dropFirst().first == "--convert" {
            try testConversion(Array(CommandLine.arguments.dropFirst(2)))
            return
        }
        for name in CommandLine.arguments.dropFirst() {
            let file = URL(fileURLWithPath: name)
            let source = try Data(contentsOf: file)
            for level in Level.allCases {
                let result = try Compression.run(file, level: level)
                let after = try Data(contentsOf: file)
                precondition(after == source)
                if let out = result.output {
                    let count = try out.resourceValues(forKeys: [.fileSizeKey]).fileSize!
                    precondition(count > 0 && count < source.count && result.saved == source.count - count)
                }
                print(name, level, result.original, result.original - result.saved)
            }
        }
    }
}
