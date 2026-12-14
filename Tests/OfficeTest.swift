import Foundation
@main struct Check {
 static func main() {
 for name in CommandLine.arguments.dropFirst() {
 do {
 for level in Level.allCases { print(name,level,try Compression.run(URL(fileURLWithPath:name),level:level).saved) }
 } catch {print(error)}
 }
 }
}
