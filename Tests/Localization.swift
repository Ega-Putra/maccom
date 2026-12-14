import Foundation
@main struct Verify {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        for url in [root,root.appendingPathComponent("Contents/PlugIns/MaccomFinder.appex")] {
            guard let bundle = Bundle(url: url) else { fatalError("Missing bundle") }
            for code in ["en","id","fr"] {
                let preferred = Bundle.preferredLocalizations(from: bundle.localizations, forPreferences: [code])[0]
                let loc = code == "id" ? "id" : "en"
                precondition(preferred == loc || code == "fr")
                let strings = bundle.url(forResource:"Localizable", withExtension:"strings", subdirectory:nil, localization:loc)!
                let data = try Data(contentsOf: strings)
                let dict = try PropertyListSerialization.propertyList(from:data, format:nil) as! [String:String]
                precondition(dict["Compress %@"] == (loc == "id" ? "Kompres %@" : "Compress %@"))
                print(url.lastPathComponent, code, dict.count, dict["Compress %@"]!)
            }
        }
    }
}
