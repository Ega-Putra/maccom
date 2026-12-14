import Foundation
@main struct Check {
 static func main() throws {
 for l in Level.allCases { print(l, try Compression.encode(URL(fileURLWithPath:CommandLine.arguments[1]),level:l).1.count) }
 }
}
